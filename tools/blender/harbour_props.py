# Purpose: developer-time script (polish pass, director 2026-12-02 "Brinemouth port", "harbour quarter"). Models the
# harbour quarter on Brinemouth's north bay:
#   quay_wall, quay_stairs: 8 m of stone quay (coursed face, coping, paving, bollards; stairs down to the water).
#   quay_pier: 8 m of timber pier on piles, its deck level with the quay's top.
#   harbour_crane: a treadwheel crane whose jib reaches over the water, a crate on its hook.
#   warehouse_<scheme>: a two-storey storehouse, gable to the quay, loading door and hoist beam (each region's look).
#   cargo_pile: crates, barrels and sacks waiting on the quay.
#   sloop: the free captains' two-masted ship, sails furled (the cog is fantasy_life.py's cog_ship).
# Model axes: x right, y up, f forward = toward the water once laid out (core/fantasy_layout.gd _harbour_extras).
# The quay's and pier's foot is their origin; the game stands them so their top is the quay's level.
# Footprints go to data/fantasy/props.json; laid out by data/fantasy/layouts.json kind "harbour" and _harbour_extras.
# Dependencies: kit.py, fantasy_kit.py (materials, schemes, Maker), fantasy_house.py (tone, flat_roof),
# fantasy_buildings.py (beam, ybox, sack, crate), fantasy_life.py (barrel_at, crate_at).
# Run: python3 tools/blender/harbour_props.py   (ONLY=a,b builds just those; needs pip packages bpy, numpy, pillow)
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import fantasy_kit as fk
from fantasy_kit import K, S, SCHEMES, WOOD, DARK, IRON, ROPE, CLOTH, blob
from fantasy_house import tone, flat_roof
from fantasy_buildings import beam, ybox, sack
from fantasy_life import barrel_at, crate_at

QUAY_TOP = 4.0  # the quay's top above its foot (the game sets the foot ~2.4 m under the sea)
QUAY_SEA = 2.4  # where the sea meets the quay's face, above its foot
PIER_TOP = 3.0  # the pier's deck above its foot
QSTONE = (0.5, 0.48, 0.44)
MORTAR = (0.3, 0.29, 0.27)
WEED = (0.2, 0.24, 0.16)
WET = (0.24, 0.2, 0.16)


def stone_tone(rnd):
    k = rnd.uniform(0.86, 1.08)
    return K("stone", (QSTONE[0] * k, QSTONE[1] * k, QSTONE[2] * k * rnd.uniform(0.97, 1.03)))


def quay_body(m, rnd, front=2.0, back=-8.0):
    """The quay's mass: mortar-dark core, a face of coursed blocks, coping on the edge, paving behind, the weed line.
    It runs 8 m back from its edge, over the dip of the shore, onto the harbour's level ground."""
    m.box(K("stone", MORTAR), (8.0, QUAY_TOP - 0.3, front - back), (0, (QUAY_TOP - 0.3) / 2, (front + back) / 2), bevel=0.0)
    rows = 6
    rh = (QUAY_TOP - 0.3) / rows
    for r in range(rows):
        x = -4.0 + (0.6 if r % 2 else 0.0)
        widths = []
        while x < 4.0:
            w = rnd.uniform(1.1, 1.6)
            widths.append((max(x, -4.0), min(x + w, 4.0)))
            x += w
        if r % 2:
            widths.insert(0, (-4.0, -3.4))
        for a, b in widths:
            if b - a < 0.15:
                continue
            m.box(stone_tone(rnd), (b - a - 0.06, rh - 0.07, 0.16), ((a + b) / 2, r * rh + rh / 2, front), bevel=0.0)
    for k in range(6):  # coping stones along the edge, a little proud of the face
        m.box(stone_tone(rnd), (8.0 / 6 - 0.04, 0.3, 1.1), (-4.0 + (k + 0.5) * 8.0 / 6, QUAY_TOP - 0.15, front - 0.45), bevel=0.02)
    depth = (front - 1.0) - back
    m.box(K("stone", (0.44, 0.42, 0.39)), (8.0, 0.26, depth), (0, QUAY_TOP - 0.17, back + depth / 2), bevel=0.0)  # paving
    for k in range(1, 4):
        m.box(K("stone", MORTAR), (8.02, 0.02, 0.04), (0, QUAY_TOP - 0.035, back + depth * k / 4), bevel=0.0)  # paving joints
    m.box(K("stone", WEED), (8.02, 0.55, 0.06), (0, QUAY_SEA - 0.15, front + 0.07), bevel=0.0)  # weed and wet below the tide line
    m.box(K("stone", tuple(v * 0.7 for v in MORTAR)), (8.02, QUAY_SEA - 0.45, 0.04), (0, (QUAY_SEA - 0.45) / 2, front + 0.08), bevel=0.0)


def bollard(m, x, f):
    m.lathe(K("metal", IRON), [(0.2, 0.0), (0.17, 0.35), (0.14, 0.5), (0.24, 0.62), (0.22, 0.7), (0.0, 0.72)], (x, QUAY_TOP, f), segs=10)


def quay_wall(m):
    rnd = random.Random(11)
    quay_body(m, rnd)
    for x in (-2.6, 2.6):
        bollard(m, x, 1.15)
    m.lathe(K("metal", IRON), [(0.2, -0.03), (0.2, 0.03), (0.15, 0.03), (0.15, -0.03)], (0.0, QUAY_TOP - 1.0, 2.12), segs=10, axis="f")  # a mooring ring in the face
    m.lathe(K("cloth", ROPE), [(0.32, 0.0), (0.32, 0.14), (0.14, 0.14)], (-1.2, QUAY_TOP - 0.04, 0.4), segs=10)  # a coil of rope


def quay_stairs(m):
    """Like quay_wall, with stone steps running down the face to the water and an iron rail."""
    rnd = random.Random(12)
    quay_body(m, rnd)
    steps = 8
    for k in range(steps):  # top step at the left, flush with the quay; the lowest just over the sea
        x = -3.3 + k * 0.72
        top = QUAY_TOP - 0.25 - k * (QUAY_TOP - QUAY_SEA - 0.1) / steps
        m.box(stone_tone(rnd), (0.74, top, 1.1), (x, top / 2, 2.6), bevel=0.0)
    for k in range(5):
        x = -3.0 + k * 1.3
        top = QUAY_TOP - 0.25 - (x + 3.3) / 0.72 * (QUAY_TOP - QUAY_SEA - 0.1) / steps
        m.rod(K("metal", IRON), 0.03, (x, top, 3.1), (x, top + 1.0, 3.1), segs=5)
    m.rod(K("metal", IRON), 0.035, (-3.0, QUAY_TOP + 0.75, 3.1), (2.2, QUAY_TOP - 1.55 + 0.75 - 0.4, 3.1), segs=5)
    bollard(m, 3.0, 1.15)


def quay_pier(m):
    """8 m of pier: plank deck on three stringers, capped piles in pairs, cross braces, the outer piles standing up as posts."""
    plank = K("wood", (0.5, 0.39, 0.27))
    for k in range(16):
        m.box(tone(plank, 0.88 + 0.12 * ((k * 5) % 3) / 2), (3.6, 0.1, 0.47), (0, PIER_TOP - 0.05, -4.0 + 0.25 + k * 0.5), bevel=0.0)
    for x in (-1.4, 0.0, 1.4):
        m.box(K("wood", DARK), (0.22, 0.26, 8.0), (x, PIER_TOP - 0.23, 0), bevel=0.0)
    pile = K("bark", (0.26, 0.21, 0.16))
    for f in (-3.4, 0.4):
        m.box(K("wood", DARK), (4.0, 0.28, 0.28), (0, PIER_TOP - 0.5, f), bevel=0.0)  # cap beam over a pair of piles
        for sx in (-1, 1):
            m.rod(pile, 0.17, (sx * 1.85, -0.6, f), (sx * 1.85, PIER_TOP + 0.55, f), segs=7)
            m.lathe(K("stone", WEED), [(0.185, QUAY_SEA - 1.0 - 0.35), (0.19, QUAY_SEA - 1.0 + 0.2)], (sx * 1.85, 0, f), segs=7)  # the weed line
        m.rod(K("wood", DARK), 0.07, (-1.85, 0.6, f), (1.85, PIER_TOP - 0.7, f), segs=5)  # a brace across
    m.lathe(K("cloth", ROPE), [(0.28, 0.0), (0.28, 0.12), (0.12, 0.12)], (1.1, PIER_TOP, 2.2), segs=10)


def harbour_crane(m):
    """A treadwheel crane: stone footing, a braced frame round a wheel turned by walking in it, a jib out over the water."""
    m.box(K("stone", QSTONE), (3.2, 0.5, 3.2), (0, 0.25, -0.4), bevel=0.02)
    timber = K("timber", (0.36, 0.27, 0.18))
    for sx in (-1, 1):
        for f in (-1.7, 0.9):
            beam(m, timber, (sx * 1.4, 0.5, f), (sx * 1.4, 4.2, f), 0.24, 0.24)
        beam(m, timber, (sx * 1.4, 4.2, -1.8), (sx * 1.4, 4.2, 1.0), 0.24, 0.24)
        beam(m, timber, (sx * 1.4, 0.6, -1.7), (sx * 1.4, 3.4, 0.9), 0.14, 0.14)  # brace
    for f in (-1.7, 0.9):
        beam(m, timber, (-1.5, 4.2, f), (1.5, 4.2, f), 0.22, 0.22)
    # the wheel (axle across x at 2.5 m): two rims of short beams, spokes, treads between the rims
    cy, cf, rr = 2.45, -0.4, 1.85
    n = 14
    for sx in (-0.75, 0.75):
        pts = [(cy + math.sin(2 * math.pi * k / n) * rr, cf + math.cos(2 * math.pi * k / n) * rr) for k in range(n)]
        for k in range(n):
            a, b = pts[k], pts[(k + 1) % n]
            beam(m, K("wood", WOOD), (sx, a[0], a[1]), (sx, b[0], b[1]), 0.1, 0.16)
        for k in range(0, n, 2):
            m.rod(K("wood", DARK), 0.05, (sx, cy, cf), (sx, pts[k][0], pts[k][1]), segs=5)
    for k in range(n):
        a = 2 * math.pi * (k + 0.5) / n
        m.box(tone(K("wood", WOOD), 0.92), (1.6, 0.05, 0.42), (0, cy + math.sin(a) * (rr - 0.06), cf + math.cos(a) * (rr - 0.06)), tilt=-math.degrees(a), bevel=0.0)
    m.cylx(K("wood", DARK), 0.12, -1.6, 1.6, cf, cy, segs=8)  # the axle
    # mast and jib
    beam(m, timber, (0, 4.2, 0.9), (0, 7.2, 0.9), 0.3, 0.3)
    beam(m, timber, (0, 6.9, 0.6), (0, 7.6, 4.6), 0.24, 0.26)
    beam(m, timber, (0, 4.3, 0.9), (0, 7.0, 3.2), 0.16, 0.16)  # the strut under the jib
    m.lathe(K("metal", IRON), [(0.2, -0.06), (0.2, 0.06)], (0, 7.45, 4.45), segs=10, axis="x")  # pulley
    m.rod(K("cloth", ROPE), 0.03, (0, cy, cf), (0, 7.4, 1.0), segs=4)
    m.rod(K("cloth", ROPE), 0.03, (0, 7.6, 1.0), (0, 7.5, 4.4), segs=4)
    m.rod(K("cloth", ROPE), 0.03, (0, 7.3, 4.5), (0, 4.0, 4.5), segs=4)
    m.rod(K("metal", IRON), 0.03, (0, 4.0, 4.5), (0, 3.7, 4.5), segs=4)  # the hook
    for sx in (-1, 1):
        m.rod(K("cloth", ROPE), 0.02, (0, 3.75, 4.5), (sx * 0.35, 3.2, 4.5), segs=3)  # sling
    crate_at(m, 0, 4.5, y=2.5, s=0.7)
    m.walls = [[0.0, 0.4, 3.2, 3.2]]  # only the footing stops people (game axes: z = -f)


def warehouse(m, s):
    """A storehouse, gable to the quay: stone ground floor with a cart door, the region's wall above, a loading door and
    a hoist beam in the gable; flat-roofed with a parapet in the desert."""
    w, d, h0, h1 = 8.0, 12.0, 3.2, 6.2
    flat = bool(s.get("flat"))
    plaster = s.get("kinds", {}).get("wall", "plaster") == "plaster"
    m.box(S(s, "stone"), (w, h0, d), (0, h0 / 2, 0), bevel=0.02)
    m.box(S(s, "wall"), (w - 0.1, h1 - h0, d - 0.1), (0, h0 + (h1 - h0) / 2, 0), bevel=0.02)
    m.box(tone(S(s, "stone"), 0.85), (w + 0.12, 0.25, d + 0.12), (0, 0.12, 0), bevel=0.0)  # plinth
    timber = S(s, "timber")
    m.box(timber, (w + 0.14, 0.24, d + 0.14), (0, h0 + 0.05, 0), bevel=0.0)  # floor beam
    if plaster and not flat:
        for sx in (-1, 1):  # corner posts and studs on the long walls
            for f in (-d / 2, -d / 6, d / 6, d / 2):
                m.box(timber, (0.2, h1 - h0, 0.2), (sx * (w / 2 + 0.02), h0 + (h1 - h0) / 2, f), bevel=0.0)
            for f in (-d / 3, d / 3):
                beam(m, timber, (sx * (w / 2 + 0.03), h0 + 0.2, f - d / 6 + 0.2), (sx * (w / 2 + 0.03), h1 - 0.2, f + d / 6 - 0.2), 0.12, 0.12)
    door = K("wood", (0.34, 0.24, 0.16))
    m.box(door, (2.8, 2.6, 0.12), (0, 1.3, d / 2 + 0.02), bevel=0.0)  # the cart door, two leaves
    m.box(K("wood", DARK), (0.06, 2.6, 0.14), (0, 1.3, d / 2 + 0.03), bevel=0.0)
    for y in (0.6, 2.0):
        m.box(K("metal", IRON), (2.7, 0.08, 0.15), (0, y, d / 2 + 0.04), bevel=0.0)
    m.box(tone(S(s, "stone"), 1.12), (3.4, 0.4, 0.2), (0, 2.8, d / 2 + 0.05), bevel=0.02)  # lintel
    m.box(door, (1.4, 1.9, 0.12), (0, h0 + 1.25, d / 2 + 0.02), bevel=0.0)  # loading door upstairs
    m.box(timber, (1.7, 0.16, 0.6), (0, h0 + 0.24, d / 2 + 0.25), bevel=0.0)  # its sill
    for sx in (-1, 1):  # small barred windows below, shuttered ones above
        for f in (-3.5, 0.0, 3.5):
            m.box(K("paint", (0.1, 0.09, 0.08)), (0.1, 0.5, 0.8), (sx * (w / 2 + 0.01), 2.2, f), bevel=0.0)
            for k in (-0.2, 0.0, 0.2):
                m.box(K("metal", IRON), (0.12, 0.5, 0.03), (sx * (w / 2 + 0.03), 2.2, f + k), bevel=0.0)
            m.box(K("paint", (0.1, 0.09, 0.08)), (0.1, 1.0, 0.8), (sx * (w / 2 + 0.01), h0 + 1.5, f), bevel=0.0)
            m.box(S(s, "trim"), (0.08, 1.0, 0.36), (sx * (w / 2 + 0.06), h0 + 1.5, f - 0.62), bevel=0.0)
            m.box(S(s, "trim"), (0.08, 1.0, 0.36), (sx * (w / 2 + 0.06), h0 + 1.5, f + 0.62), bevel=0.0)
    if flat:
        flat_roof(m, s, w / 2, d / 2, h1)
        top = h1 + 0.6
    else:
        rise = 2.8
        roof = S(s, "roof")
        for side in (-1, 1):
            m.prof(roof, d + 0.8, [(0.0, h1 + rise), (side * (w / 2 + 0.5), h1 - 0.3), (side * (w / 2 + 0.5), h1 - 0.12), (0.0, h1 + rise + 0.2)], across="y")
        for f in (-d / 2 + 0.05, d / 2 - 0.05):  # the gables
            m.prof(S(s, "wall"), 0.2, [(-w / 2 + 0.05, h1), (w / 2 - 0.05, h1), (0.0, h1 + rise - 0.05)], x=f, across="y")
        m.box(timber, (0.22, 0.22, d + 0.9), (0, h1 + rise + 0.12, 0), bevel=0.0)  # ridge
        top = h1 + rise - 0.7
    # the hoist beam out of the gable over the loading door, a pulley, a rope and a sack on it
    m.box(timber, (0.26, 0.3, 2.0), (0, top, d / 2 + 0.8), bevel=0.0)
    m.lathe(K("metal", IRON), [(0.16, -0.05), (0.16, 0.05)], (0, top - 0.3, d / 2 + 1.6), segs=10, axis="x")
    m.rod(K("cloth", ROPE), 0.025, (0, top - 0.3, d / 2 + 1.75), (0, h0 + 0.6, d / 2 + 1.75), segs=4)
    sack(m, 0, d / 2 + 1.75, y=h0 + 0.1, seed=3, s=1.1)
    m.box(K("wood", WOOD), (2.2, 0.6, 0.06), (0, 3.25, d / 2 + 0.1), bevel=0.01)  # the sign
    m.box(S(s, "trim"), (1.9, 0.38, 0.03), (0, 3.25, d / 2 + 0.14), bevel=0.0)
    for k in range(3):  # goods by the door
        crate_at(m, 2.0 + k * 0.1, d / 2 + 0.9 - k * 0.75, s=0.75)
    barrel_at(m, -2.0, d / 2 + 0.8)
    barrel_at(m, -2.6, d / 2 + 0.6, s=0.9)
    m.walls = [[0.0, 0.0, w + 0.1, d + 0.1]]  # the building stops people, not the goods and hoist in front (game axes)


def cargo_pile(m):
    """Goods on the quay: crates two high, barrels on end, sacks, a tarp over the top crates, a rope round them."""
    for x, f in ((-0.8, -0.4), (0.0, -0.4), (0.8, -0.35), (-0.45, 0.45), (0.4, 0.5)):
        crate_at(m, x, f, s=0.78)
    crate_at(m, -0.4, -0.4, y=0.78, s=0.78)
    crate_at(m, 0.4, -0.38, y=0.78, s=0.78)
    blob(m, K("cloth", (0.45, 0.42, 0.32)), (0.95, 0.12, 0.5), (0.0, 1.6, -0.4), seed=5, rough=0.1, cuts=1)  # tarp
    for x, f in ((1.5, 0.3), (1.6, -0.5), (2.2, -0.1)):
        barrel_at(m, x, f, s=0.95)
    for k, (x, f) in enumerate(((-1.6, 0.4), (-1.7, -0.35), (-1.5, 0.95))):
        sack(m, x, f, seed=k + 7)
    m.rod(K("cloth", ROPE), 0.025, (-1.2, 1.55, -0.85), (1.2, 1.55, -0.85), segs=4)


def sloop(m):
    """The free captains' ship: a long low dark hull, two masts with their gaff sails furled on the booms, a bowsprit,
    a little deckhouse aft, a lantern on the stern."""
    hull = K("wood", (0.22, 0.18, 0.15))
    m.loft(hull, [(0, 1.25, -7.0, 0.9, 1.0), (0, 1.05, -5.0, 1.8, 1.15), (0, 1.0, 0.0, 2.05, 1.15), (0, 1.05, 4.5, 1.7, 1.15), (0, 1.45, 7.2, 0.35, 0.9)], segs=12, steps=3)
    m.box(K("wood", WOOD), (3.4, 0.1, 10.5), (0, 2.0, 0.0), bevel=0.0)  # deck
    for sx in (-1, 1):
        m.box(K("paint", (0.2, 0.3, 0.45)), (0.06, 0.22, 10.0), (sx * 2.0, 1.75, 0.2), bevel=0.0)  # a blue strake
        m.box(K("wood", DARK), (0.08, 0.35, 9.5), (sx * 1.85, 2.2, 0.2), bevel=0.0)  # bulwark
    m.box(K("wood", (0.3, 0.24, 0.18)), (2.2, 1.1, 2.4), (0, 2.6, -4.6), bevel=0.02)  # deckhouse aft
    m.box(K("wood", DARK), (2.4, 0.1, 2.6), (0, 3.2, -4.6), bevel=0.0)
    mast = K("wood", DARK)
    sail = K("cloth", (0.82, 0.78, 0.66))
    for f, h, boom in ((2.2, 11.5, 4.2), (-1.8, 12.5, 5.0)):
        m.rod(mast, 0.15, (0, 2.0, f), (0, h, f), r2=0.09, segs=8)
        m.rod(mast, 0.08, (0, 3.6, f), (0, 3.6, f - boom), segs=6)  # boom with the sail rolled on it
        m.loft(sail, [(0, 3.85, f - 0.3, 0.2, 0.22), (0, 3.85, f - boom * 0.5, 0.26, 0.28), (0, 3.85, f - boom + 0.3, 0.16, 0.18)], segs=7, steps=2)
        m.rod(mast, 0.06, (0, 4.3, f), (0, 4.6, f - boom * 0.8), segs=5)  # the gaff lowered on top
        for k in range(3):
            m.lathe(K("cloth", ROPE), [(0.29, -0.02), (0.29, 0.02)], (0, 3.85, f - 0.8 - k * boom * 0.3), segs=8, axis="f")  # ties
        for sx in (-1, 1):
            m.rod(K("cloth", ROPE), 0.02, (sx * 1.8, 2.2, f - 0.5), (0, h - 0.4, f), segs=3)  # shrouds
    m.rod(K("cloth", ROPE), 0.02, (0, 11.2, 2.2), (0, 12.2, -1.8), segs=3)  # stay between the mastheads
    m.rod(mast, 0.08, (0, 2.6, 6.8), (0, 3.4, 10.0), segs=6)  # bowsprit
    m.rod(K("cloth", ROPE), 0.02, (0, 3.35, 9.9), (0, 11.2, 2.3), segs=3)
    m.loft(sail, [(0, 3.4, 9.6, 0.12, 0.12), (0, 3.15, 8.2, 0.16, 0.16), (0, 2.75, 6.9, 0.12, 0.12)], segs=6, steps=2)  # jib furled on the bowsprit
    m.box(K("wood", DARK), (0.12, 1.6, 1.0), (0, 1.0, -7.2), bevel=0.0)  # rudder
    m.rod(mast, 0.05, (0, 2.6, -6.9), (0, 2.45, -5.9), segs=5)  # tiller
    m.rod(K("wood", DARK), 0.05, (0.7, 3.25, -6.0), (0.7, 4.3, -6.0), segs=5)
    m.box(K("metal", IRON), (0.24, 0.32, 0.24), (0.7, 4.45, -6.0), bevel=0.0)
    m.box(fk.GLOW, (0.14, 0.2, 0.14), (0.7, 4.45, -6.0), bevel=0.0)  # the stern lantern
    m.box(K("cloth", (0.2, 0.3, 0.45)), (0.04, 0.5, 0.9), (0, 12.2, -2.2), bevel=0.0)  # a blue pennant
    barrel_at(m, 0.9, 1.2, y=2.05, s=0.75)
    crate_at(m, -0.9, 0.4, y=2.05, s=0.7)
    crate_at(m, -0.8, -1.0, y=2.05, s=0.6)
    m.lathe(K("cloth", ROPE), [(0.3, 0.0), (0.3, 0.12), (0.12, 0.12)], (0.8, 2.05, 4.6), segs=10)


def build_all():
    fk.init()
    mk = fk.Maker()
    mk.model("quay_wall", quay_wall, solid=True, uv=0.5)
    mk.model("quay_stairs", quay_stairs, solid=True, uv=0.5)
    mk.model("quay_pier", quay_pier, solid=True, uv=0.5)
    mk.model("harbour_crane", harbour_crane, solid=True, uv=0.5)
    mk.model("cargo_pile", cargo_pile, solid=True, uv=0.5)
    mk.model("sloop", sloop, solid=True, uv=0.5)
    for scheme, look in SCHEMES.items():
        mk.model("warehouse_" + scheme, lambda m, look=look: warehouse(m, look), solid=True, uv=0.5)
    mk.save()


if __name__ == "__main__":
    build_all()

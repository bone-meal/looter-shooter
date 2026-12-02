# Purpose: (polish pass, director 2026-12-02: "Aurelind buildings") the village and camp buildings at the level of
# detail of the houses (fantasy_house.py): the round granary, the open shed (smithy / stable / market cover), the
# watchtower, the tower windmill, the well, the market stall, the palisade, the log cabin, the tribes' tents and the
# court's ruins. Each builder takes a kit.Model and draws in model space (x right, y up, f forward = the front); the
# old models' sizes and the windmill's "Sails" node (it turns in game/fantasy_places.gd) are kept, so placements and
# footprints still fit. fantasy_house.PLAIN (the low graphics tiers' second model) leaves out the small parts.
# Dependencies: fantasy_kit.py (materials, schemes, blob), fantasy_house.py (Face, window, door, PLAIN), kit.py.
import math
import random

import bmesh
from mathutils import Matrix

import fantasy_house as fh
from fantasy_kit import K, S, c, SCHEMES, blob, WOOD, DARK, IRON, GREY, CLOTH, STRAW, ROPE

AMBER = SCHEMES["amber"]


def plain():
    return fh.PLAIN


def ybox(m, mat, size, at, yaw=0.0, tilt=0.0, node="Body"):
    """A block of size (sx, sy, sf) at (x, y, f), turned `yaw` degrees about the up axis, then tilted about its own x."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Translation((at[0], at[2], at[1])) @ Matrix.Rotation(math.radians(yaw), 4, "Z")
        @ Matrix.Rotation(math.radians(tilt), 4, "X") @ Matrix.Diagonal((size[0], size[2], size[1], 1.0)))
    m._add(bm, mat, node, 0)


def beam(m, mat, a, b, w, h, node="Body"):
    """A squared timber from a to b ((x, y, f) each), w wide and h deep, its faces square to the ground."""
    dx, dy, df = b[0] - a[0], b[1] - a[1], b[2] - a[2]
    length = math.sqrt(dx * dx + dy * dy + df * df)
    yaw = math.degrees(math.atan2(dx, df))
    pitch = math.degrees(math.atan2(dy, math.hypot(dx, df)))
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Translation(((a[0] + b[0]) / 2, (a[2] + b[2]) / 2, (a[1] + b[1]) / 2))
        @ Matrix.Rotation(math.radians(-yaw), 4, "Z") @ Matrix.Rotation(math.radians(pitch), 4, "X") @ Matrix.Diagonal((w, length, h, 1.0)))
    m._add(bm, mat, node, 0)


def ring(n, r, start=0.0):
    return [(math.cos(start + k * 2 * math.pi / n) * r, math.sin(start + k * 2 * math.pi / n) * r) for k in range(n)]


def shingles(m, mat, cone_lo, cone_hi, y_lo, y_hi, rows, segs):
    """A cone roof laid in overlapping rows: each row a short cone whose foot stands proud of the row above."""
    for k in range(rows):
        t0, t1 = k / rows, (k + 1) / rows
        r0, r1 = cone_lo + (cone_hi - cone_lo) * t0, cone_lo + (cone_hi - cone_lo) * t1
        y0, y1 = y_lo + (y_hi - y_lo) * t0, y_lo + (y_hi - y_lo) * t1
        m.lathe(fh.tone(mat, 0.86 + 0.14 * ((k * 7) % 3) / 2.0), [(r0 + 0.08, y0 - 0.12), (r0 + 0.1, y0), (r1, y1 + 0.06), (r1 * 0.5, y1 + 0.06)], (0, 0, 0), segs=segs)


def sack(m, x, f, y=0.0, col=CLOTH, seed=0, s=1.0):
    blob(m, K("cloth", col), (0.3 * s, 0.24 * s, 0.38 * s), (x, y + 0.22 * s, f), seed=seed, rough=0.12, cuts=1 if plain() else 2)


def crate(m, x, f, y=0.0, s=0.65):
    m.box(K("wood", WOOD), (s, s, s), (x, y + s / 2, f), bevel=0.0)
    if plain():
        return
    for side in (-1, 1):
        m.box(K("wood", DARK), (0.06, s + 0.02, s + 0.02), (x + side * (s / 2 - 0.05), y + s / 2, f), bevel=0.0)
        m.box(K("wood", DARK), (s + 0.02, s + 0.02, 0.06), (x, y + s / 2, f + side * (s / 2 - 0.05)), bevel=0.0)


# ---------------------------------------------------------------- the round granary
def granary(m, s=AMBER):
    """Grain store of the farms: a stone drum with courses, a plastered barrel of a body tied by two timber ring beams
    and studs, a framed door up a stone stair, a hoist beam with a pulley under the eaves, and a thatch cone laid in
    three tiers with a bound ridge and a finial. (polish pass) In another region's scheme `s`: its stone, walls and
    timber; its roof covering where that is not thatch, and a mud dome in the desert."""
    segs = 10 if plain() else 16
    m.lathe(S(s, "stone"), [(2.32, 0.0), (2.3, 0.95), (2.22, 1.05)], (0, 0, 0), segs=segs)
    if not plain():
        for k, y in enumerate((0.25, 0.55, 0.85)):  # stone courses
            m.lathe(fh.tone(S(s, "stone"), 0.82 + 0.06 * k), [(2.35, y - 0.03), (2.35, y + 0.03)], (0, 0, 0), segs=segs)
    m.lathe(S(s, "wall"), [(2.12, 1.0), (2.18, 2.8), (2.12, 4.55)], (0, 0, 0), segs=segs)
    for y in () if s.get("flat") else (1.08, 2.8, 4.45):  # ring beams (none on the desert's mud walls)
        m.lathe(S(s, "timber"), [(2.22, y - 0.09), (2.24, y), (2.22, y + 0.09)], (0, 0, 0), segs=segs)
    n = 0 if s.get("flat") else 8 if plain() else 16
    for k in range(n):  # studs between the ring beams
        a = math.pi / n + k * 2 * math.pi / n
        x, f = math.cos(a) * 2.2, math.sin(a) * 2.2
        if f > 1.6 and abs(x) < 0.8:
            continue  # the door
        ybox(m, S(s, "timber"), (0.13, 3.3, 0.1), (x, 2.75, f), yaw=math.degrees(a) + 90.0)
    # the door, its frame and lintel, set into the drum
    m.box(S(s, "timber"), (1.24, 2.1, 0.3), (0, 2.1, 2.13), bevel=0.0)
    m.box(S(s, "trim"), (0.92, 1.8, 0.3), (0, 2.0, 2.18), bevel=0.0)
    m.box(S(s, "timber"), (1.5, 0.22, 0.36), (0, 3.18, 2.15), bevel=0.0)
    if not plain():
        for k in (-1, 0, 1):
            m.box(fh.tone(S(s, "trim"), 0.6), (0.025, 1.72, 0.32), (k * 0.23, 2.0, 2.19), bevel=0.0)
        for y in (1.45, 2.55):
            m.box(K("metal", IRON), (0.72, 0.06, 0.34), (-0.06, y, 2.2), bevel=0.0)
        m.ball(K("metal", IRON), 0.055, (0.33, 2.0, 2.36), u=6, v=4)
    # the stair: stone steps with a low side wall
    for k in range(5):
        m.box(fh.tone(S(s, "stone"), 1.0 - 0.04 * (k % 2)), (1.2, 0.2 * (5 - k), 0.42), (0, 0.1 * (5 - k), 2.45 + k * 0.4), bevel=fh.soft(0.02))
    m.prof(S(s, "stone"), 0.24, [(2.2, 0.0), (4.45, 0.0), (4.45, 0.35), (2.2, 1.15)], x=0.72, bevel=0.0)
    # the roof: thatch in three tiers, a bound ridge, a finial
    if s.get("flat"):  # the desert: a mud dome
        m.lathe(S(s, "roof"), [(2.4, 4.4), (2.1, 5.4), (1.4, 6.2), (0.0, 6.55)], (0, 0, 0), segs=segs)
        if not plain():
            m.lathe(fh.tone(S(s, "roof"), 0.85), [(2.42, 4.35), (2.42, 4.55)], (0, 0, 0), segs=segs)
            m.lathe(S(s, "timber"), [(0.18, 6.5), (0.12, 6.85), (0.0, 6.9)], (0, 0, 0), segs=6)
    elif plain():
        m.lathe(S(s, "roof"), [(2.85, 4.25), (1.5, 5.85), (0.1, 7.2)], (0, 0, 0), segs=segs)
    else:
        thatch = K("thatch", STRAW) if s is AMBER or s.get("kinds", {}).get("roof") == "thatch" else S(s, "roof")
        shingles(m, thatch, 2.9, 0.35, 4.3, 7.0, 3, segs)
        m.lathe(fh.tone(thatch, 0.75), [(0.42, 6.75), (0.44, 6.95), (0.3, 7.15), (0.0, 7.2)], (0, 0, 0), segs=8)
        m.rod(S(s, "timber"), 0.06, (0, 7.1, 0), (0, 7.75, 0), r2=0.02, segs=6)
        m.ball(K("metal", IRON), 0.09, (0, 7.75, 0), u=6, v=4)
        # hoist beam and pulley under the eaves, over the door
        m.box(S(s, "timber"), (0.2, 0.22, 1.3), (0, 4.2, 2.55), bevel=0.0)
        m.cylx(K("wood", DARK), 0.12, -0.05, 0.05, 3.1, 4.02, segs=10)
        m.rod(K("cloth", ROPE), 0.018, (0, 4.0, 3.18), (0, 2.6, 3.18), segs=4)
        for k, (x, f) in enumerate(((1.3, 2.4), (1.75, 1.95), (-1.5, 2.2))):
            sack(m, x, f, col=(0.78, 0.7, 0.52), seed=k + 3)
    m.walls = [[0.0, 0.0, 4.7, 4.7]]


# ---------------------------------------------------------------- the open shed
def shed(m):
    """Open-sided timber shed (a smithy's, a stable's, a market's cover): posts on stone pads with knee braces to the
    plates, a lean-to roof of slate in courses on rafters, a plank back wall on its own sill, half walls at the ends,
    a feed rack and a tool board."""
    s = AMBER
    timber = S(s, "timber")
    xs, fs = (-2.6, 0.0, 2.6), (-1.9, 1.9)
    for x in xs:
        for f in fs:
            h = 3.2 if f < 0 else 2.6
            m.box(S(s, "stone"), (0.42, 0.22, 0.42), (x, 0.11, f), bevel=fh.soft(0.02))
            m.box(timber, (0.22, h - 0.2, 0.22), (x, 0.2 + (h - 0.2) / 2, f), bevel=0.0)
            if not plain():
                for way in (-1, 1):  # knee braces to the plate
                    if -2.6 <= x + way * 0.6 <= 2.6:
                        beam(m, timber, (x + way * 0.08, h - 0.85, f), (x + way * 0.62, h - 0.14, f), 0.1, 0.1)
                beam(m, timber, (x, h - 0.85, f + (0.08 if f < 0 else -0.08)), (x, h - 0.14, f + (0.55 if f < 0 else -0.55)), 0.1, 0.1)
    for f in fs:
        h = 3.2 if f < 0 else 2.6
        m.box(timber, (5.7, 0.24, 0.26), (0, h + 0.02, f), bevel=0.0)  # wall plates
    # the roof: rafters, then the slate sheet laid in courses
    rafters = 7 if plain() else 12
    for k in range(rafters):
        x = -2.75 + 5.5 * k / (rafters - 1)
        beam(m, timber, (x, 3.32, -2.25), (x, 2.72, 2.35), 0.1, 0.16)
    slate = K("slate", (0.42, 0.4, 0.43))
    m.prof(slate, 6.3, [(-2.45, 3.48), (2.5, 2.86), (2.5, 2.76), (-2.45, 3.38)], x=0, bevel=0.0)
    if not plain():
        for k in range(1, 7):
            f = -2.45 + 4.95 * k / 7
            y = 3.48 + (2.86 - 3.48) * k / 7
            m.box(fh.tone(slate, 0.78), (6.3, 0.05, 0.12), (0, y + 0.02, f), tilt=7, bevel=0.0)
        m.box(fh.tone(slate, 0.7), (6.36, 0.1, 0.16), (0, 3.5, -2.48), bevel=0.0)
    # the plank back wall and the half walls at the ends
    m.box(timber, (5.6, 0.18, 0.16), (0, 0.32, -1.98), bevel=0.0)
    boards = 8 if plain() else 18
    for k in range(boards):
        x = -2.7 + 5.4 * (k + 0.5) / boards
        m.box(fh.tone(K("wood", WOOD), 0.85 + 0.15 * ((k * 5) % 3) / 2.0), (5.4 / boards - 0.02, 2.75, 0.06), (x, 1.78, -1.96), bevel=0.0)
    for side in (-1, 1):
        m.box(K("wood", WOOD), (0.06, 1.1, 3.6), (side * 2.6, 0.75, 0.0), bevel=0.0)
        m.box(timber, (0.12, 0.12, 3.7), (side * 2.6, 1.33, 0.0), bevel=0.0)
    if not plain():
        for k in range(4):  # battens on the back wall
            m.box(timber, (0.1, 2.75, 0.05), (-2.0 + k * 1.33, 1.78, -1.91), bevel=0.0)
        # feed rack along the back and a tool board
        m.box(timber, (2.4, 0.1, 0.1), (1.3, 1.6, -1.6), bevel=0.0)
        for k in range(9):
            beam(m, K("wood", WOOD), (0.2 + k * 0.27, 1.6, -1.6), (0.2 + k * 0.27, 0.95, -1.85), 0.03, 0.03)
        m.box(K("thatch", STRAW), (2.2, 0.18, 0.3), (1.3, 1.5, -1.75), bevel=0.0)
        m.box(K("wood", DARK), (1.2, 0.9, 0.04), (-1.5, 1.9, -1.88), bevel=0.0)
        for k, (dx, ln) in enumerate(((-0.4, 0.6), (-0.1, 0.75), (0.2, 0.5), (0.45, 0.65))):
            m.rod(K("wood", WOOD), 0.022, (-1.5 + dx, 2.25, -1.83), (-1.5 + dx, 2.25 - ln, -1.83), segs=4)
            m.box(K("metal", IRON), (0.14, 0.12, 0.03), (-1.5 + dx, 2.25 - ln, -1.82), bevel=0.0)
        m.box(K("wood", WOOD), (1.6, 0.6, 0.5), (-1.4, 0.3, -1.6), bevel=0.0)  # a workbench / trough
    m.walls = [[0.0, 1.95, 5.6, 0.3]]  # (game axes: z = -f)


# ---------------------------------------------------------------- the watchtower
def watchtower(m):
    """A four-legged timber lookout: splayed legs on stone pads, crossed braces and girts at two heights, a joisted
    plank deck with a trap, a railing of rails and balusters, corner posts, a shingled hip roof with a finial, a
    ladder of rails and rungs, a signal horn and a pennant."""
    s = AMBER
    timber = S(s, "timber")
    legs = [(x, f) for x, f in ring(4, 2.0, math.pi / 4)]
    tops = [(x * 0.78, f * 0.78) for x, f in legs]
    for (x, f), (tx, tf) in zip(legs, tops):
        m.box(S(s, "stone"), (0.5, 0.3, 0.5), (x, 0.15, f), bevel=fh.soft(0.03))
        m.rod(timber, 0.15, (x, 0.25, f), (tx, 7.0, tf), r2=0.13, segs=6 if plain() else 8)
    for level, y in enumerate((2.4, 4.9)):  # girts all round and an X in each side between them
        t = y / 7.0
        pts = [(x + (tx - x) * t, f + (tf - f) * t) for (x, f), (tx, tf) in zip(legs, tops)]
        for i in range(4):
            a, b = pts[i], pts[(i + 1) % 4]
            beam(m, timber, (a[0], y, a[1]), (b[0], y, b[1]), 0.12, 0.14)
            if not plain() or level == 0:
                lo_t, hi_t = (0.6 / 7.0, y / 7.0) if level == 0 else (2.4 / 7.0, y / 7.0)
                la = ((legs[i][0] + (tops[i][0] - legs[i][0]) * lo_t), (legs[i][1] + (tops[i][1] - legs[i][1]) * lo_t))
                lb = ((legs[(i + 1) % 4][0] + (tops[(i + 1) % 4][0] - legs[(i + 1) % 4][0]) * lo_t), (legs[(i + 1) % 4][1] + (tops[(i + 1) % 4][1] - legs[(i + 1) % 4][1]) * lo_t))
                y0 = 0.6 if level == 0 else 2.4
                beam(m, timber, (la[0], y0, la[1]), (b[0], y, b[1]), 0.08, 0.1)
                beam(m, timber, (lb[0], y0, lb[1]), (a[0], y, a[1]), 0.08, 0.1)
    # the deck: joists, planks, a trap
    if not plain():
        for k in range(5):
            m.box(timber, (3.6, 0.14, 0.12), (0, 6.95, -1.5 + k * 0.75), bevel=0.0)
    for k in range(6 if plain() else 12):
        x = -1.75 + 3.5 * (k + 0.5) / (6 if plain() else 12)
        m.box(fh.tone(K("wood", WOOD), 0.85 + 0.15 * ((k * 3) % 4) / 3.0), (3.5 / (6 if plain() else 12) - 0.02, 0.08, 3.6), (x, 7.1, 0), bevel=0.0)
    m.box(K("wood", DARK), (0.8, 0.09, 0.8), (0, 7.12, 1.1), bevel=0.0)
    # corner posts, rails and balusters
    for x, f in ring(4, 2.4, math.pi / 4):
        m.box(timber, (0.16, 3.0, 0.16), (x * 0.71, 8.6, f * 0.71), bevel=0.0)
    for i, (dx, df) in enumerate(((1, 0), (0, 1), (-1, 0), (0, -1))):
        for y in (7.55, 8.15):
            m.box(timber, (3.5 if df else 0.1, 0.1, 0.1 if df else 3.5), (dx * 1.7, y, df * 1.7), bevel=0.0)
        if not plain():
            for k in range(7):
                u = -1.5 + k * 0.5
                if i == 1 and abs(u) < 0.4:
                    continue  # the ladder comes up here
                m.box(K("wood", WOOD), (0.05 if df else 0.06, 0.6, 0.06 if df else 0.05), (dx * 1.7 + (u if df else 0), 7.85, df * 1.7 + (0 if df else u)), bevel=0.0)
    # the roof: four sheets on the posts, shingled, a finial
    roof = K("wood", (0.5, 0.38, 0.26))
    m.lathe(roof, [(2.9, 9.95), (2.9, 10.05), (0.12, 11.6)], (0, 0, 0), segs=4)
    if not plain():
        m.lathe(fh.tone(roof, 0.8), [(2.95, 9.95), (2.95, 10.08), (2.0, 10.6), (1.95, 10.55)], (0, 0, 0), segs=4)
        m.lathe(fh.tone(roof, 0.85), [(1.4, 10.85), (1.4, 10.95), (0.6, 11.35), (0.55, 11.3)], (0, 0, 0), segs=4)
        m.rod(timber, 0.05, (0, 11.55, 0), (0, 12.3, 0), segs=6)
        m.prof(K("cloth", (0.7, 0.18, 0.12)), 0.02, [(0.04, 12.25), (0.75, 12.1), (0.04, 11.92)], x=0, bevel=0, across="f")
        m.lathe(K("bone", (0.85, 0.8, 0.68)), [(0.02, 0.0), (0.07, 0.25), (0.11, 0.55), (0.0, 0.56)], (1.35, 8.3, -1.25), segs=8, axis="f")  # signal horn
    # the ladder: two rails and rungs, from the ground to the trap's side
    for side in (-1, 1):
        beam(m, K("wood", WOOD), (side * 0.3, 0.0, 2.55), (side * 0.3, 7.6, 1.75), 0.07, 0.09)
    for k in range(9 if plain() else 17):
        t = (k + 0.5) / (9 if plain() else 17)
        m.box(K("wood", WOOD), (0.62, 0.045, 0.06), (0, 0.1 + 7.4 * t, 2.55 - 0.8 * t), bevel=0.0)
    m.walls = [[0.0, 0.0, 4.2, 4.2]]


# ---------------------------------------------------------------- the windmill
def windmill(m, s=AMBER):
    """A tower mill: a stone foot in courses, a tapering plastered tower with framed windows, a heavy door with a
    hood, a stage round the waist on brackets, a boat-shaped cap on a curb with a tail pole, and four sails of lattice
    frames (stocks, whips and bars) with cloth on two of them, all turning on the "Sails" node. (polish pass) In another
    region's scheme `s`: its stone, walls and timber."""
    segs = 12 if plain() else 18
    m.lathe(S(s, "stone"), [(2.65, 0.0), (2.6, 1.2), (2.48, 1.3)], (0, 0, 0), segs=segs)
    if not plain():
        for k, y in enumerate((0.3, 0.65, 1.0)):
            m.lathe(fh.tone(S(s, "stone"), 0.8 + 0.07 * k), [(2.68, y - 0.03), (2.67, y + 0.03)], (0, 0, 0), segs=segs)
    m.lathe(S(s, "wall"), [(2.42, 1.2), (2.1, 4.5), (1.72, 7.9)], (0, 0, 0), segs=segs)
    m.lathe(S(s, "timber"), [(1.85, 7.8), (1.9, 7.95), (1.85, 8.1)], (0, 0, 0), segs=segs)  # the curb under the cap
    # windows up the front and the back, each framed with a sill
    for f_sign, ys in ((1, (3.6, 5.9)), (-1, (4.6,))):
        for y in ys:
            r = 2.42 + (1.72 - 2.42) * (y - 1.2) / 6.7
            m.box(S(s, "timber"), (0.78, 0.98, 0.16), (0, y, f_sign * (r - 0.02)), bevel=0.0)
            m.box(c(fh.GLASS), (0.56, 0.76, 0.16), (0, y, f_sign * (r + 0.02)), bevel=0.0)
            if not plain():
                m.box(S(s, "timber"), (0.05, 0.76, 0.17), (0, y, f_sign * (r + 0.03)), bevel=0.0)
                m.box(S(s, "stone"), (0.9, 0.08, 0.26), (0, y - 0.52, f_sign * (r + 0.04)), bevel=0.0)
    # the door with its hood
    m.box(S(s, "timber"), (1.2, 2.15, 0.3), (0, 1.38, 2.42), bevel=0.0)
    m.box(S(s, "trim"), (0.92, 1.92, 0.3), (0, 1.28, 2.47), bevel=0.0)
    m.box(S(s, "stone"), (1.6, 0.14, 0.7), (0, 0.07, 2.75), bevel=0.0)
    if not plain():
        for k in (-1, 0, 1):
            m.box(fh.tone(S(s, "trim"), 0.6), (0.025, 1.84, 0.32), (k * 0.24, 1.28, 2.48), bevel=0.0)
        for y in (0.75, 1.9):
            m.box(K("metal", IRON), (0.72, 0.06, 0.33), (-0.05, y, 2.49), bevel=0.0)
        m.prof(S(s, "roof"), 1.5, [(2.4, 2.55), (3.05, 2.42), (3.05, 2.5), (2.4, 2.72)], x=0, bevel=0.0)
        for side in (-1, 1):
            beam(m, S(s, "timber"), (side * 0.62, 2.0, 2.5), (side * 0.62, 2.48, 2.98), 0.07, 0.07)
    # the stage round the waist: a ring of boards on brackets with a rail
    if not plain():
        m.lathe(K("wood", WOOD), [(2.15, 3.05), (3.2, 3.05), (3.2, 3.15), (2.15, 3.15)], (0, 0, 0), segs=segs)
        for x, f in ring(10, 2.2):
            beam(m, S(s, "timber"), (x, 2.2, f), (x * 1.42, 3.04, f * 1.42), 0.09, 0.09)
            m.rod(S(s, "timber"), 0.04, (x * 1.44, 3.1, f * 1.44), (x * 1.44, 4.05, f * 1.44), segs=5)
        m.lathe(S(s, "timber"), [(3.13, 3.98), (3.19, 4.02), (3.13, 4.06)], (0, 0, 0), segs=segs)
    # the cap: a boat-shaped hood of boards over the curb, a tail pole down to the stage
    cap = S(s, "roof")
    m.prof(cap, 2.9, [(-2.0, 8.05), (2.3, 8.05), (2.1, 8.9), (1.0, 9.75), (-0.6, 9.95), (-1.8, 9.2)], x=0, bevel=fh.soft(0.05))
    if not plain():
        for k in range(1, 6):
            x = -1.45 + 2.9 * k / 6
            m.prof(fh.tone(cap, 0.8), 0.05, [(-2.04, 8.03), (2.34, 8.03), (2.14, 8.92), (1.02, 9.79), (-0.6, 9.99), (-1.84, 9.22)], x=x, bevel=0.0)
        beam(m, S(s, "timber"), (0, 8.4, -1.9), (0, 3.2, -4.0), 0.18, 0.18)
        beam(m, S(s, "timber"), (0, 8.2, -1.5), (0, 5.2, -3.3), 0.1, 0.1)
    m.cyl(S(s, "timber"), 0.24, 1.2, 2.55, y=8.3, x=0, segs=10)  # the windshaft
    # the sails: stock across, four whips, bars across each whip, cloth on two of them
    m.node("Sails", (0, 8.3, 2.5))
    m.cyl(S(s, "timber"), 0.38, 2.35, 2.75, y=8.3, x=0, segs=10, node="Sails")
    sail_wood = K("wood", (0.62, 0.5, 0.36))
    for k in range(4):
        a = k * math.pi / 2
        dx, dy = math.cos(a), math.sin(a)
        px, py = -dy, dx  # across the whip
        beam(m, sail_wood, (dx * 0.3, 8.3 + dy * 0.3, 2.62), (dx * 6.6, 8.3 + dy * 6.6, 2.62), 0.14, 0.12, node="Sails")
        bars = 6 if plain() else 11
        for j in range(bars):
            t = 1.3 + 5.1 * j / (bars - 1)
            a0 = (dx * t, 8.3 + dy * t, 2.66)
            beam(m, sail_wood, (a0[0] - px * 0.15, a0[1] - py * 0.15, 2.66), (a0[0] + px * 1.35, a0[1] + py * 1.35, 2.66), 0.06, 0.05, node="Sails")
        for side_u in (-0.15, 1.35) if not plain() else (1.35,):  # the sail's two long edges
            beam(m, sail_wood, (dx * 1.3 + px * side_u, 8.3 + dy * 1.3 + py * side_u, 2.67), (dx * 6.4 + px * side_u, 8.3 + dy * 6.4 + py * side_u, 2.67), 0.05, 0.05, node="Sails")
        if k % 2 == 0:  # cloth spread on two sails, the other two bare lattice
            pts = [(dx * 1.35 + px * 0.0, dy * 1.35 + py * 0.0), (dx * 6.35, dy * 6.35), (dx * 6.35 + px * 1.3, dy * 6.35 + py * 1.3), (dx * 1.35 + px * 1.3, dy * 1.35 + py * 1.3)]
            m.prof(K("cloth", (0.9, 0.86, 0.76)), 0.02, [(x, 8.3 + y) for x, y in pts], x=2.71, bevel=0, across="f", node="Sails")
    m.walls = [[0.0, 0.0, 5.0, 5.0]]


# ---------------------------------------------------------------- the well
def well(m, s=AMBER):
    """A village well: a drum of dressed stones laid in staggered courses under a coping, water below, two posts on
    the coping braced to a cross beam, a winch roller with a crank, a rope down to a hooped bucket, and a small
    shingled gable roof. (polish pass) In another region's scheme `s`: its stone and timber, its roof covering, and
    in the desert a flat cloth shade instead of the roof."""
    stone = S(s, "stone")
    segs = 10 if plain() else 14
    if plain():
        m.lathe(stone, [(1.0, 0.0), (1.0, 0.85), (0.78, 0.85), (0.78, 0.1)], (0, 0, 0), segs=segs)
    else:
        rnd = random.Random(7)
        for row in range(4):
            y = 0.1 + row * 0.2
            for k in range(12):
                a = (k + 0.5 * (row % 2)) * 2 * math.pi / 12
                ybox(m, fh.tone(stone, 0.84 + 0.2 * rnd.random()), (0.5, 0.19, 0.24), (math.cos(a) * 0.9, y, math.sin(a) * 0.9), yaw=math.degrees(a) + 90.0)
        m.lathe(fh.tone(stone, 0.7), [(0.78, 0.0), (0.78, 0.85), (0.86, 0.85), (0.86, 0.0)], (0, 0, 0), segs=segs)  # the joints behind
    m.lathe(fh.tone(stone, 1.08), [(1.06, 0.84), (1.06, 0.96), (0.72, 0.96), (0.72, 0.84)], (0, 0, 0), segs=segs)  # coping
    m.lathe(c((0.14, 0.26, 0.34)), [(0.76, 0.45), (0.0, 0.45)], (0, 0, 0), segs=segs)  # the water, deep down
    timber = S(s, "timber")
    for side in (-1, 1):
        m.box(timber, (0.16, 2.2, 0.16), (side * 0.92, 2.0, 0), bevel=0.0)
        if not plain():
            beam(m, timber, (side * 0.92, 2.55, 0.08), (side * 0.6, 2.95, 0.08), 0.07, 0.07)
    m.box(timber, (2.2, 0.16, 0.16), (0, 3.05, 0), bevel=0.0)
    m.cylx(K("wood", WOOD), 0.11, -0.84, 0.84, 0, 1.85, segs=10)  # the roller
    if not plain():
        for k in range(5):  # rope wound on it
            m.cylx(K("cloth", ROPE), 0.125, -0.3 + k * 0.12, -0.24 + k * 0.12, 0, 1.85, segs=10)
        m.cylx(K("metal", IRON), 0.03, 0.84, 1.08, 0, 1.85, segs=6)  # crank
        beam(m, K("metal", IRON), (1.06, 1.85, 0), (1.06, 1.55, 0.18), 0.04, 0.04)
        m.cylx(K("wood", WOOD), 0.04, 1.06, 1.22, 0.18, 1.55, segs=6)
        m.rod(K("cloth", ROPE), 0.016, (0.0, 1.74, 0.0), (0.0, 1.25, 0.0), segs=4)
        m.lathe(K("wood", WOOD), [(0.15, 0.0), (0.18, 0.3), (0.0, 0.3)], (0.0, 1.0, 0.0), segs=10)  # the bucket
        for h in (0.06, 0.24):
            m.lathe(K("metal", IRON), [(0.155 + 0.03 * h / 0.3 + 0.01, 1.0 + h - 0.02), (0.16 + 0.03 * h / 0.3 + 0.01, 1.0 + h + 0.02)], (0, 0, 0), segs=10)
    if s.get("flat"):  # the desert: a cloth shade on the cross beam
        m.box(K("cloth", s["trim"]), (2.5, 0.05, 2.1), (0, 3.2, 0), bevel=0.0)
        m.walls = [[0.0, 0.0, 2.1, 2.1]]
        return
    roof = K("wood", (0.52, 0.4, 0.28)) if s is AMBER else S(s, "roof")
    m.prof(roof, 2.6, [(-1.05, 2.95), (0, 3.65), (1.05, 2.95), (1.05, 2.87), (0, 3.55), (-1.05, 2.87)], x=0, bevel=0.0)
    if not plain():
        for k in range(1, 4):
            for way in (-1, 1):
                f = way * 1.05 * k / 4
                m.box(fh.tone(roof, 0.8), (2.6, 0.04, 0.08), (0, 3.65 - 0.7 * k / 4 + 0.03, f), bevel=0.0)
        m.box(fh.tone(roof, 0.72), (2.66, 0.1, 0.16), (0, 3.67, 0), bevel=0.0)
        for side in (-1, 1):  # the gable ends' boards
            m.prof(K("wood", DARK), 0.04, [(-0.85, 3.0), (0, 3.55), (0.85, 3.0)], x=side * 1.25, bevel=0.0)
    m.walls = [[0.0, 0.0, 2.1, 2.1]]


# ---------------------------------------------------------------- the market stall
def stall(m, s=AMBER):
    """A market stall: corner posts with knee braces, a plank counter on trestles with a front of boards, a striped
    awning on rafters with a scalloped valance, a back shelf, crates and baskets of produce, strings of onions and a
    painted board. (polish pass) In another region's scheme `s`: its timber, and the awning striped in its trim
    colour."""
    timber = S(s, "timber")
    for sx in (-1, 1):
        for sf in (-1, 1):
            h = 2.55 if sf > 0 else 2.85
            m.box(timber, (0.12, h, 0.12), (sx * 1.35, h / 2, sf * 0.85), bevel=0.0)
            if not plain():
                beam(m, timber, (sx * 1.35, h - 0.55, sf * 0.85), (sx * 0.95, h - 0.08, sf * 0.85), 0.06, 0.06)
    # the counter: boards on two trestles, a front of upright boards
    m.box(K("wood", WOOD), (2.8, 0.08, 1.0), (0, 0.98, 0.35), bevel=0.0)
    boards = 5 if plain() else 11
    for k in range(boards):
        x = -1.35 + 2.7 * (k + 0.5) / boards
        m.box(fh.tone(K("wood", WOOD), 0.82 + 0.18 * ((k * 3) % 4) / 3.0), (2.7 / boards - 0.02, 0.9, 0.05), (x, 0.5, 0.86), bevel=0.0)
    if not plain():
        m.box(timber, (2.8, 0.08, 0.06), (0, 0.85, 0.9), bevel=0.0)
        for sx in (-0.9, 0.9):
            beam(m, timber, (sx - 0.3, 0.0, 0.35), (sx, 0.94, 0.35), 0.06, 0.06)
            beam(m, timber, (sx + 0.3, 0.0, 0.35), (sx, 0.94, 0.35), 0.06, 0.06)
        m.box(K("wood", WOOD), (2.6, 0.06, 0.4), (0, 1.55, -0.75), bevel=0.0)  # back shelf
    # the awning: rafters, the striped cloth falling to the front, a scalloped valance
    if not plain():
        for x in (-1.35, -0.45, 0.45, 1.35):
            beam(m, timber, (x, 2.85, -0.85), (x, 2.48, 1.05), 0.05, 0.07)
    stripes = 6
    for k in range(stripes):
        col = ((0.82, 0.24, 0.2) if s is AMBER else s["trim"]) if k % 2 else (0.95, 0.9, 0.8)
        x = -1.45 + 2.9 * (k + 0.5) / stripes
        m.prof(K("cloth", col), 2.9 / stripes, [(-0.95, 2.95), (1.15, 2.55), (1.15, 2.51), (-0.95, 2.91)], x=x, bevel=0.0)
        if not plain():
            m.prof(K("cloth", col), 0.02, [(x - 2.9 / stripes / 2, 2.53), (x + 2.9 / stripes / 2, 2.53), (x, 2.28)], x=1.16, bevel=0, across="f")
    # goods: crates and baskets of produce on the counter, onions hanging, a board
    for k, col in enumerate(((0.9, 0.3, 0.2), (0.95, 0.75, 0.2), (0.4, 0.7, 0.3), (0.85, 0.5, 0.2))):
        x = -1.0 + k * 0.66
        if k % 2:
            m.lathe(K("wood", (0.62, 0.48, 0.3)), [(0.2, 0.0), (0.26, 0.2), (0.0, 0.2)], (x, 1.02, 0.35), segs=8)  # a basket
        else:
            m.box(K("wood", WOOD), (0.55, 0.22, 0.45), (x, 1.13, 0.35), bevel=0.0)
        for j in range(3 if plain() else 7):
            m.ball(c(col), 0.085, (x - 0.15 + 0.15 * (j % 3), 1.27 + 0.05 * (j // 3), 0.25 + 0.12 * ((j // 3) % 2)), u=6, v=4)
    if not plain():
        for k in range(5):  # a string of onions under the front beam
            m.ball(c((0.78, 0.6, 0.35)), 0.07, (-1.1 + k * 0.08, 2.2 - k * 0.12, 0.9), u=6, v=4)
        m.rod(K("cloth", ROPE), 0.01, (-1.1, 2.46, 0.9), (-0.78, 1.72, 0.9), segs=3)
        crate(m, 1.75, 0.6, s=0.55)
        crate(m, 1.7, -0.2, s=0.55)
        sack(m, -1.85, 0.4, col=(0.75, 0.66, 0.5), seed=9)
        m.box(K("wood", DARK), (0.9, 0.4, 0.04), (0, 2.75, -0.88), bevel=0.0)
        m.box(K("paint", (0.85, 0.7, 0.35)), (0.7, 0.24, 0.02), (0, 2.75, -0.91), bevel=0.0)
    m.walls = [[0.0, -0.35, 2.8, 1.1]]  # (game axes: z = -f)


# ---------------------------------------------------------------- the palisade
def palisade(m):
    """One stretch of a stockade: sharpened logs of uneven height and lean, two rails behind them pegged to each log,
    rope lashings and stones packed round the feet."""
    rnd = random.Random(3)
    bark = K("bark", (0.42, 0.32, 0.22))
    for k in range(7):
        x = -1.5 + k * 0.5
        h = 2.25 + 0.3 * ((k * 3) % 4) / 3.0 + rnd.uniform(-0.08, 0.08)
        lean = rnd.uniform(-0.05, 0.05)
        r = 0.15 + rnd.uniform(-0.02, 0.02)
        m.rod(bark, r, (x, -0.2, 0.0), (x + lean, h, 0.0), r2=r * 0.85, segs=6 if plain() else 9)
        m.rod(K("wood", (0.75, 0.62, 0.42)), r * 0.85, (x + lean, h, 0.0), (x + lean * 1.1, h + 0.45, 0.0), r2=0.01, segs=6 if plain() else 9)
        if not plain():
            for y in (0.7, 1.75):
                m.lathe(K("cloth", ROPE), [(r + 0.012, y - 0.04), (r + 0.016, y), (r + 0.012, y + 0.04)], (x + lean * y / h, 0, 0), segs=7)
            blob(m, K("rock", (0.5, 0.48, 0.45)), (0.18, 0.1, 0.15), (x + 0.2, 0.06, 0.18 * (1 if k % 2 else -1)), seed=k + 20, rough=0.25, cuts=1)
    for y in (0.7, 1.75):
        m.rod(K("bark", (0.38, 0.29, 0.2)), 0.08, (-1.75, y, -0.2), (1.75, y, -0.2), segs=6)
    m.walls = [[0.0, 0.0, 3.5, 0.5]]


# ---------------------------------------------------------------- the log cabin
def log_cabin(m):
    """A northern cabin: round logs laid in courses with saddle-notched corners whose ends stand out, chinking
    between them, a stone footing, a framed door and shuttered windows (one lit), a deep snow-laden roof on purlins, a
    stone chimney with a cap, a porch on two posts and a stack of split wood."""
    log = K("pinebark", (0.45, 0.33, 0.22))
    rows = 6 if plain() else 9
    m.box(K("stone", GREY), (7.2, 0.3, 5.2), (0, 0.15, 0), bevel=fh.soft(0.03))
    for k in range(rows):
        y = 0.45 + k * (3.0 / rows)
        rr = 0.17 if not plain() else 0.2
        for sf in (-1, 1):
            m.cylx(log, rr, -3.5, 3.5, sf * 2.4, y, segs=7 if plain() else 9)
        for sx in (-1, 1):
            m.cyl(log, rr, -2.75, 2.75, y=y + 1.5 / rows, x=sx * 3.1, segs=7 if plain() else 9)
        if not plain():
            for sf in (-1, 1):
                for sx in (-1, 1):  # sawn log ends, pale
                    m.lathe(K("wood", (0.78, 0.62, 0.42)), [(0.0, 0.0), (rr * 0.9, 0.0), (rr * 0.9, 0.02), (0.0, 0.02)], (sx * 3.5, y, sf * 2.4), segs=7, axis="x")
            m.box(K("plaster", (0.7, 0.66, 0.58)), (6.9, 0.07, 4.7), (0, y + 1.5 / rows + 0.17, 0), bevel=0.0)  # chinking (seen between the logs)
    top = 0.45 + 3.0
    # gables filled with boards, the roof sheets with snow on them, purlin ends
    m.prof(K("wood", DARK), 6.1, [(-2.5, top - 0.1), (0, top + 1.6), (2.5, top - 0.1)], x=0, bevel=0.0)
    m.prof(K("slate", (0.9, 0.93, 0.97)), 7.8, [(-3.3, top - 0.25), (0, top + 1.95), (3.3, top - 0.25), (3.3, top - 0.45), (0, top + 1.72), (-3.3, top - 0.45)], x=0, bevel=fh.soft(0.05))
    if not plain():
        for f in (-1.6, 0.0, 1.6):
            y = top + 1.95 - abs(f) * (2.2 / 3.3) - 0.35
            m.cylx(log, 0.13, -3.85, 3.85, f, y, segs=7)
        for side in (-1, 1):  # bargeboards and a snow cornice hanging over the eaves
            m.rod(K("wood", DARK), 0.07, (side * 3.9, top - 0.38, -3.35), (side * 3.9, top + 1.8, 0), segs=4)
            m.rod(K("wood", DARK), 0.07, (side * 3.9, top - 0.38, 3.35), (side * 3.9, top + 1.8, 0), segs=4)
            m.cylx(K("slate", (0.94, 0.96, 0.99)), 0.12, -3.9, 3.9, side * 3.32, top - 0.32, segs=6)
    # door, windows
    m.box(K("wood", DARK), (1.25, 2.2, 0.25), (-1.0, 1.4, 2.5), bevel=0.0)
    m.box(K("wood", (0.4, 0.3, 0.2)), (0.95, 1.95, 0.25), (-1.0, 1.3, 2.56), bevel=0.0)
    m.box(fantasy_glow(), (0.75, 0.62, 0.1), (1.5, 1.9, 2.55), bevel=0.0)
    m.box(K("wood", DARK), (0.95, 0.82, 0.12), (1.5, 1.9, 2.5), bevel=0.0)
    if not plain():
        for side in (-1, 1):
            m.box(K("wood", (0.5, 0.36, 0.24)), (0.4, 0.8, 0.05), (1.5 + side * 0.68, 1.9, 2.62), bevel=0.0)
        m.box(K("wood", DARK), (0.95, 0.82, 0.12), (-3.12, 1.9, 0.5), bevel=0.0)
        m.box(c(fh.GLASS), (0.1, 0.62, 0.75), (-3.2, 1.9, 0.5), bevel=0.0)
        for y in (0.75, 1.9):
            m.box(K("metal", IRON), (0.7, 0.05, 0.27), (-1.05, y, 2.6), bevel=0.0)
    # chimney
    m.box(K("stone", GREY), (1.0, 5.9, 1.0), (2.3, 2.95, -1.5), bevel=fh.soft(0.04))
    if not plain():
        m.box(fh.tone(K("stone", GREY), 0.8), (1.15, 0.16, 1.15), (2.3, 5.95, -1.5), bevel=0.0)
        for k in range(10):
            m.box(fh.tone(K("stone", GREY), 0.8 + 0.08 * (k % 3)), (1.02, 0.05, 1.02), (2.3, 0.4 + k * 0.55, -1.5), bevel=0.0)
    # porch over the door: two posts and a small roof, a wood stack at its side
    if not plain():
        for x in (-2.0, 0.0):
            m.rod(log, 0.1, (x, 0.3, 3.6), (x, 2.55, 3.6), segs=7)
        m.cylx(log, 0.1, -2.2, 0.2, 3.6, 2.6, segs=7)
        m.prof(K("slate", (0.92, 0.94, 0.98)), 2.6, [(2.5, 3.2), (3.95, 2.55), (3.95, 2.45), (2.5, 3.08)], x=-1.0, bevel=0.0)
        m.box(K("wood", (0.5, 0.38, 0.26)), (2.6, 0.08, 1.2), (-1.0, 0.34, 3.1), bevel=0.0)
        for row in range(4):
            for k in range(5 - row % 2):
                m.cyl(K("wood", (0.66, 0.5, 0.32)), 0.12, 3.0, 3.9, y=0.42 + row * 0.22, x=1.4 + k * 0.25 + 0.12 * (row % 2), segs=5)
    m.walls = [[0.0, 0.0, 7.2, 5.2]]


def fantasy_glow():
    import fantasy_kit
    return fantasy_kit.GLOW


# ---------------------------------------------------------------- the tribes' tents
def tent(m, band):
    """A desert tribe's tent: a hide cone on ribs that show as seams, a painted band with a row of diamonds, poles
    crossed out of the smoke hole, the door flap thrown back on a pole, guy ropes to stakes, a rug at the door."""
    hide = K("leather", (0.62, 0.48, 0.32))
    segs = 9 if plain() else 18
    m.lathe(hide, [(2.4, 0.0), (1.6, 1.1), (0.28, 3.2)], (0, 0, 0), segs=segs)
    m.lathe(K("cloth", band), [(1.85, 0.82), (1.4, 1.42)], (0, 0, 0), segs=segs)
    if not plain():
        for x, f in ring(9, 1.0):  # the ribs under the hide, as seams
            beam(m, fh.tone(hide, 0.75), (x * 2.42, 0.0, f * 2.42), (x * 0.3, 3.2, f * 0.3), 0.06, 0.04)
        for k in range(12):  # diamonds round the band
            a = k * 2 * math.pi / 12
            r = 1.66
            ybox(m, K("paint", (0.92, 0.85, 0.6)), (0.16, 0.16, 0.03), (math.cos(a) * r, 1.12, math.sin(a) * r), yaw=math.degrees(a) + 90.0, tilt=45.0)
        for k in range(2):
            m.lathe(fh.tone(hide, 0.82), [(2.0 - k * 0.9, 0.35 + k * 1.25), (1.98 - k * 0.9, 0.42 + k * 1.25)], (0, 0, 0), segs=segs)
    for x, f in ring(5 if not plain() else 3, 0.2):
        m.rod(K("wood", DARK), 0.035, (x * 3, 2.85, f * 3), (-x * 2.4, 4.0, -f * 2.4), segs=4)
    # the door: a dark opening, the flap thrown back on a pole
    beam(m, K("paint", (0.05, 0.04, 0.03)), (0.0, 0.0, 2.43), (0.0, 1.3, 1.49), 0.8, 0.03)  # the doorway, lying on the slope
    if not plain():
        beam(m, fh.tone(hide, 0.9), (0.75, 0.0, 2.5), (0.6, 1.25, 1.62), 0.5, 0.03)  # the flap, thrown back beside it
        m.rod(K("wood", DARK), 0.03, (1.0, 0.0, 2.6), (0.7, 1.35, 1.75), segs=4)
        for x, f in ring(4, 1.0, math.pi / 4):  # guy ropes to stakes
            m.rod(K("cloth", ROPE), 0.012, (x * 1.6, 1.15, f * 1.6), (x * 3.1, 0.05, f * 3.1), segs=3)
            m.rod(K("wood", WOOD), 0.03, (x * 3.12, -0.1, f * 3.12), (x * 3.16, 0.3, f * 3.16), segs=4)
        m.box(K("cloth", band), (1.2, 0.02, 0.9), (0, 0.01, 2.85), bevel=0.0)
        m.box(K("cloth", (0.9, 0.78, 0.45)), (0.9, 0.025, 0.6), (0, 0.012, 2.85), bevel=0.0)
    m.walls = [[0.0, 0.0, 4.2, 4.2]]


# ---------------------------------------------------------------- the court's ruins
def _blocks_wall(m, stone, top, rows, length, thick, rnd):
    """A dry-stone wall laid block by block, each course offset; `top(x)` = how high the wall still stands at x."""
    for row in range(rows):
        y = 0.18 + row * 0.36
        x = -length / 2 + (0.35 if row % 2 else 0.0)
        while x < length / 2 - 0.05:
            w = rnd.uniform(0.55, 0.85)
            mid = min(x + w / 2, length / 2 - 0.1)
            if y < top(mid):
                ybox(m, fh.tone(stone, 0.88 + 0.16 * rnd.random()), (min(w - 0.03, length / 2 - x), 0.33, thick), (mid, y, rnd.uniform(-0.03, 0.03)), yaw=rnd.uniform(-1.5, 1.5))
            x += w


def ruin_wall(m):
    """A broken wall of the colourless court: blocks laid course by course, its top broken down unevenly, a slit
    window, the fallen blocks lying at its foot."""
    stone = K("stone", (0.8, 0.8, 0.82))
    rnd = random.Random(61)
    pts = [(-3.0, 1.4), (-2.0, 2.6), (-0.8, 2.2), (0.2, 3.3), (1.2, 2.9), (1.8, 1.5), (3.0, 1.2)]

    def top(x):
        for (a, ya), (b, yb) in zip(pts, pts[1:]):
            if a <= x <= b:
                return ya + (yb - ya) * (x - a) / (b - a)
        return 0.0
    if plain():
        m.prof(stone, 0.9, [(-3.0, 0.0), (3.0, 0.0)] + list(reversed(pts)), x=0, bevel=0.0, across="f")
    else:
        m.prof(fh.tone(stone, 0.7), 0.7, [(-3.0, 0.0), (3.0, 0.0)] + list(reversed([(x, y - 0.15) for x, y in pts])), x=0, bevel=0.0, across="f")  # core
        _blocks_wall(m, stone, top, 9, 6.0, 0.9, rnd)
        m.box(c((0.25, 0.25, 0.27)), (0.25, 0.9, 0.95), (0.3, 1.9, 0.0), bevel=0.0)  # a slit window
    for k in range(4 if plain() else 7):
        ybox(m, fh.tone(stone, 0.9 + 0.1 * rnd.random()), (rnd.uniform(0.45, 0.7), 0.32, rnd.uniform(0.35, 0.5)), (-2.4 + k * 0.8, 0.16, 0.9 + 0.35 * (k % 2)), yaw=rnd.uniform(-35, 35), tilt=rnd.uniform(-12, 12))
    m.walls = [[0.0, 0.0, 6.0, 1.0]]


def ruin_arch(m):
    """A lone arch of the court: two piers of drums on square bases with capitals, the arch's stones (voussoirs) laid
    round, one side broken off, its stones fallen at the foot."""
    stone = K("stone", (0.82, 0.82, 0.84))
    rnd = random.Random(71)
    for sx in (-1.6, 1.6):
        m.box(fh.tone(stone, 0.92), (1.0, 0.4, 1.0), (sx, 0.2, 0), bevel=fh.soft(0.03))
        drums = 3 if plain() else 6
        for k in range(drums):
            r = 0.42 - 0.01 * k
            m.lathe(fh.tone(stone, 0.9 + 0.12 * rnd.random()), [(r, 0.4 + k * 3.2 / drums), (r, 0.4 + (k + 1) * 3.2 / drums - 0.03)], (sx, 0, 0), segs=8 if plain() else 12)
        m.box(fh.tone(stone, 1.05), (0.95, 0.3, 0.95), (sx, 3.75, 0), bevel=fh.soft(0.03))
    # the voussoirs: wedges round a half circle; the right side stops short (broken)
    n = 7 if plain() else 11
    for k in range(n):
        if k >= n - 3:
            break  # the broken end
        a0, a1 = math.pi - k * math.pi / n, math.pi - (k + 1) * math.pi / n
        ri, ro = 1.15, 1.85
        pts = [(math.cos(a0) * ri, 3.9 + math.sin(a0) * ri), (math.cos(a0) * ro, 3.9 + math.sin(a0) * ro), (math.cos(a1) * ro, 3.9 + math.sin(a1) * ro), (math.cos(a1) * ri, 3.9 + math.sin(a1) * ri)]
        pts = [(x * 0.98 + (x * 0.02 if j in (1, 2) else 0), y) for j, (x, y) in enumerate(pts)]
        m.prof(fh.tone(stone, 0.86 + 0.16 * rnd.random()), 0.85, list(reversed(pts)), x=0, bevel=0.0, across="f")
    for k in range(3):
        ybox(m, fh.tone(stone, 0.9), (0.6, 0.4, 0.5), (1.8 + k * 0.5, 0.2, 0.9 - k * 0.4), yaw=rnd.uniform(-40, 40), tilt=rnd.uniform(-20, 20))
    m.walls = [[-1.6, 0.0, 1.0, 1.0], [1.6, 0.0, 1.0, 1.0]]

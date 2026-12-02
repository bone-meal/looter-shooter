# Purpose: developer-time script (polish pass, director 2026-12-02 "boss arenas"). Models the themed dressing of the
# seven boss arenas that still had the plain arena (the Harvest King's threshing ground is tools/blender/threshing_props.py):
#   Rootmother Hollow (Greenwald): arching roots, root knots, moss, shelf fungus round a floor of roots.
#   Tidal Flats (Brinemouth): a wreck's ribs, barnacled mooring stakes, a net on poles, kelp and tide pools.
#   Glassmaw Pit (Sunscar): fused glass floor, glass spires, a giant ribcage, half-buried columns, shards.
#   Colossus Steps (Frostmere): giant steps, a fallen colossus's hand and head, ice spikes, a rime floor.
#   Caldera (Cinderreach): basalt columns, obsidian spires, steam vents, charred stumps, a crust floor with glowing seams.
#   Roc's Aerie (Stormcrown): the nest rim of woven branches, giant feathers, a prey skull, eggshell, wind cairns.
#   Pale Throne (the Hollow Crown): the throne on its dais, broken pale columns, empty frames, blank canvas banners, ivory floor.
# The fight happens in the middle, so only flat floors lie there (walked over: data/fantasy/layouts.json walk_over);
# everything else rings the yard. Arcs that frame the yard (root arches) name only their feet as walls, so people
# walk under them. Footprints go to data/fantasy/props.json; laid out by layouts.json kinds arena_<theme>.
# Dependencies: kit.py, fantasy_kit.py (materials, Maker), fantasy_buildings.py (beam, ybox).
# Run: python3 tools/blender/arena_props.py   (ONLY=a,b builds just those; needs pip packages bpy, numpy, pillow)
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import fantasy_kit as fk
from fantasy_kit import K, blob
from fantasy_buildings import beam, ybox

BARK = (0.36, 0.27, 0.19)
MOSS = (0.32, 0.44, 0.2)
SAND = (0.78, 0.68, 0.5)
WET = (0.36, 0.33, 0.28)
GLASS = (0.55, 0.7, 0.58)
FROST = (0.82, 0.88, 0.95)
BASALT = (0.18, 0.17, 0.18)
PALE = (0.9, 0.89, 0.86)


def glow(rgb):
    return (fk.GLOW, rgb)


# ---------------------------------------------------------------- Rootmother Hollow (Greenwald)
def root(m, pts, r0, r1, seed, segs=8):
    """A root along points [(x, y, f)], thick r0 at the first point thinning to r1, a little uneven."""
    rnd = random.Random(seed)
    n = len(pts)
    rings = []
    for i, p in enumerate(pts):
        r = r0 + (r1 - r0) * i / (n - 1)
        rings.append((p[0], p[1], p[2], r * rnd.uniform(0.9, 1.1), r * rnd.uniform(0.75, 0.95)))
    m.loft(K("bark", BARK), rings, segs=segs, steps=3)


def root_floor(m):
    """The floor of the hollow: roots lying flat in the ground and running out from the middle like spokes."""
    rnd = random.Random(4)
    m.lathe(K("bark", (0.3, 0.24, 0.17)), [(1.4, -0.1), (1.4, 0.12), (0.0, 0.2)], (0, 0, 0), segs=12)  # the old taproot's cut stump
    for k in range(9):
        a = 2 * math.pi * k / 9 + rnd.uniform(-0.15, 0.15)
        pts = []
        for j in range(5):
            d = 1.2 + j * 2.0
            wob = math.sin(j * 1.3 + k) * 0.35
            pts.append((math.cos(a) * d - math.sin(a) * wob, 0.02 if j else 0.08, math.sin(a) * d + math.cos(a) * wob))
        root(m, pts, 0.32, 0.07, seed=k, segs=6)


def root_arch(m):
    """A great root bowing out of the ground and back in, high enough to walk under, with side roots at its feet."""
    span, top = 6.4, 3.6
    pts = []
    for j in range(7):
        t = j / 6
        x = -span / 2 + span * t
        y = math.sin(math.pi * t) * top - 0.3
        pts.append((x, y, math.sin(t * 5.0) * 0.4))
    rings = [(p[0], p[1], p[2], 0.55 - 0.15 * math.sin(math.pi * j / 6), 0.45) for j, p in enumerate(pts)]
    m.loft(K("bark", BARK), rings, segs=10, steps=3)
    rnd = random.Random(8)
    for side in (-1, 1):  # side roots spreading at the feet
        for k in range(3):
            a = rnd.uniform(-1.2, 1.2)
            x0 = side * span / 2
            root(m, [(x0, 0.3, 0), (x0 + side * 0.7 + math.sin(a) * 0.4, 0.32, math.cos(a) * 0.9), (x0 + side * 1.4 + math.sin(a), 0.12, math.cos(a) * 1.7), (x0 + side * 1.9 + math.sin(a) * 1.2, -0.1, math.cos(a) * 2.2)], 0.24, 0.08, seed=k + side * 5, segs=6)
    for k in range(5):  # moss hanging along the top and a few shelf fungi on its flank
        t = 0.25 + 0.5 * k / 4
        x = -span / 2 + span * t
        y = math.sin(math.pi * t) * top - 0.3
        m.rod(K("leaf", MOSS), 0.06, (x, y - 0.3, 0.1), (x + 0.05, y - 1.2 - (k % 2) * 0.5, 0.15), r2=0.02, segs=5)
    for k in range(3):
        x = -span / 2 + 0.6 + k * 0.4
        m.lathe(K("leaf", (0.72, 0.58, 0.4)), [(0.4, 0.0), (0.38, 0.06), (0.0, 0.1)], (x, 0.8 + k * 0.5, -0.45), segs=8, squash=0.55)
    m.walls = [[-span / 2, 0.0, 1.4, 1.4], [span / 2, 0.0, 1.4, 1.4]]


def root_knot(m):
    """A knot of roots heaving out of the ground: three thick coils over a mossy hump."""
    blob(m, K("leaf", MOSS), (1.4, 0.55, 1.2), (0, 0.1, 0), seed=2, rough=0.15, cuts=2)
    for k in range(3):
        a = k * 2.1
        c, s = math.cos(a), math.sin(a)
        pts = [(c * 1.6, -0.1, s * 1.6), (c * 0.6, 0.9, s * 0.6), (-s * 0.5, 1.3, c * 0.5), (-c * 0.9 - s * 0.3, 0.6, -s * 0.9 + c * 0.3), (-c * 1.7, -0.1, -s * 1.7)]
        root(m, pts, 0.38, 0.18, seed=k + 20, segs=8)


def moss_mound(m):
    blob(m, K("leaf", MOSS), (1.3, 0.4, 1.0), (0, 0.0, 0), seed=31, rough=0.2, cuts=2)
    blob(m, K("leaf", (0.4, 0.5, 0.24)), (0.7, 0.3, 0.6), (0.8, 0.0, 0.4), seed=32, rough=0.2, cuts=1)


def shelf_fungus(m):
    """A rotten stump crowded with shelf fungus and a ring of pale toadstools at its foot."""
    m.lathe(K("bark", (0.3, 0.24, 0.17)), [(0.62, 0.0), (0.5, 0.25), (0.45, 1.1), (0.0, 1.15)], (0, 0, 0), segs=9)
    for k in range(5):
        a = k * 1.25
        m.lathe(K("leaf", (0.74, 0.55, 0.32)), [(0.32, 0.0), (0.3, 0.05), (0.0, 0.09)], (math.cos(a) * 0.48, 0.35 + k * 0.15, math.sin(a) * 0.48), segs=8, squash=0.6)
    for k in range(7):
        a = k * 0.9 + 0.3
        x, f = math.cos(a) * 1.0, math.sin(a) * 1.0
        m.rod(K("bone", (0.85, 0.82, 0.74)), 0.03, (x, 0.0, f), (x, 0.16 + (k % 3) * 0.05, f), segs=5)
        m.lathe(K("leaf", (0.86, 0.8, 0.7)), [(0.1, 0.0), (0.08, 0.04), (0.0, 0.06)], (x, 0.16 + (k % 3) * 0.05, f), segs=7)


# ---------------------------------------------------------------- Tidal Flats (Brinemouth)
def tide_pools(m):
    """Wet hollows in the sand with a few shells and weed: flat, walked over."""
    rnd = random.Random(5)
    for k in range(4):
        x, f = rnd.uniform(-2.5, 2.5), rnd.uniform(-2.5, 2.5)
        rx, rf = rnd.uniform(0.9, 1.6), rnd.uniform(0.7, 1.3)
        m.lathe(K("ice", (0.3, 0.42, 0.44)), [(rx, 0.0), (rx, 0.035), (0.0, 0.035)], (x, 0, f), segs=14, squash=rf / rx)
        m.lathe(K("rock", WET), [(rx + 0.3, 0.0), (rx + 0.3, 0.02), (rx, 0.03)], (x, 0, f), segs=14, squash=rf / rx)
        for j in range(3):
            a = rnd.random() * 6.28
            m.lathe(K("bone", (0.9, 0.84, 0.76)), [(0.07, 0.0), (0.05, 0.03), (0.0, 0.035)], (x + math.cos(a) * (rx + 0.15), 0.01, f + math.sin(a) * (rf + 0.15)), segs=6)


def wreck_ribs(m):
    """A ship's bones half sunk in the sand: the keel, a stem post and ribs curving up out of the flats, barnacled."""
    wood = K("wood", (0.4, 0.34, 0.27))
    beam(m, wood, (0, 0.05, -5.0), (0, 0.2, 5.0), 0.35, 0.35)  # the keel, just showing
    beam(m, wood, (0, 0.2, 5.0), (0, 3.6, 6.2), 0.32, 0.3)  # the stem post
    for k in range(8):
        f = -4.2 + k * 1.15
        h = 2.6 - abs(k - 4.5) * 0.22 - (0.9 if k % 3 == 2 else 0.0)  # some ribs broken short
        for side in (-1, 1):
            if (k + side) % 5 == 0:
                continue  # a gap where ribs have gone
            pts = [(side * 0.2, 0.1, f), (side * 1.3, 0.25, f), (side * 1.9, 0.9, f), (side * 2.05, 0.4 + h * 0.6, f), (side * 1.9, 0.1 + h, f)]
            m.loft(wood, [(p[0], p[1], p[2], 0.13, 0.1) for p in pts], segs=6, steps=2)
            for j in range(3):  # barnacle crust low on the rib
                m.ball(K("rock", (0.7, 0.7, 0.66)), 0.07, (side * (0.25 + 0.5 * j), 0.25 + 0.2 * j, f + 0.08), u=6, v=4)
    blob(m, K("rock", SAND), (2.4, 0.35, 5.5), (0, -0.15, 0.3), seed=9, rough=0.1, cuts=2)  # sand drifted inside the hull
    m.walls = [[-1.6, 0.0, 1.0, 10.0], [1.6, 0.0, 1.0, 10.0]]


def mooring_stakes(m):
    """A crooked row of old mooring stakes, barnacled to the tide line, a rope sagging between two of them."""
    wood = K("wood", (0.38, 0.32, 0.26))
    rnd = random.Random(12)
    tops = []
    for k in range(4):
        x = -1.8 + k * 1.2
        lean = rnd.uniform(-8, 8)
        h = rnd.uniform(1.6, 2.6)
        top = (x + math.sin(math.radians(lean)) * h, h, rnd.uniform(-0.2, 0.2))
        m.rod(wood, 0.16, (x, -0.2, 0), top, r2=0.13, segs=8)
        tops.append(top)
        for j in range(6):
            a = j * 1.05
            m.ball(K("rock", (0.72, 0.72, 0.68)), 0.06, (x + math.cos(a) * 0.15, 0.2 + j * 0.12, math.sin(a) * 0.15), u=6, v=4)
        m.lathe(K("leaf", (0.24, 0.32, 0.18)), [(0.2, 0.0), (0.17, 0.18), (0.0, 0.2)], (x, 0, 0), segs=8)  # weed at the foot
    a, b = tops[1], tops[2]
    for j in range(6):
        t0, t1 = j / 6, (j + 1) / 6
        sag0, sag1 = math.sin(math.pi * t0) * 0.5, math.sin(math.pi * t1) * 0.5
        m.rod(K("cloth", fk.ROPE), 0.03, (a[0] + (b[0] - a[0]) * t0, a[1] - 0.25 - sag0, a[2]), (a[0] + (b[0] - a[0]) * t1, a[1] - 0.25 - sag1, a[2]), segs=5)


def net_poles(m):
    """Fishing net hung to dry between two poles, its floats strung along the top, a heap of net below."""
    wood = K("wood", (0.45, 0.38, 0.3))
    for x in (-1.6, 1.6):
        m.rod(wood, 0.08, (x, 0, 0), (x, 2.4, 0), segs=7)
    m.rod(wood, 0.05, (-1.7, 2.3, 0), (1.7, 2.3, 0), segs=6)
    net = K("cloth", (0.5, 0.46, 0.36))
    for k in range(9):  # the mesh: verticals and sagging rows
        x = -1.45 + k * 0.36
        m.rod(net, 0.012, (x, 2.28, 0), (x, 0.7 + 0.15 * math.sin(k), 0.02), segs=3)
    for j in range(5):
        y = 2.1 - j * 0.32
        m.rod(net, 0.012, (-1.5, y, 0.01), (1.5, y - 0.12, 0.01), segs=3)
    for k in range(7):
        m.ball(K("paint", (0.85, 0.6, 0.2)), (0.09, 0.07, 0.07), (-1.35 + k * 0.45, 2.3, 0.05), u=6, v=4)
    blob(m, net, (1.0, 0.25, 0.6), (0.3, 0.05, 0.7), seed=4, rough=0.25, cuts=1)


def kelp_heap(m):
    """Weed left by the tide: dark wet lumps with ribbons of kelp."""
    blob(m, K("leaf", (0.22, 0.28, 0.14)), (1.0, 0.25, 0.7), (0, 0.0, 0), seed=41, rough=0.3, cuts=2)
    for k in range(5):
        a = k * 1.3
        m.rod(K("leaf", (0.3, 0.32, 0.15)), 0.05, (math.cos(a) * 0.5, 0.1, math.sin(a) * 0.4), (math.cos(a) * 1.4, 0.02, math.sin(a) * 1.1), r2=0.02, segs=4)


# ---------------------------------------------------------------- Glassmaw Pit (Sunscar)
def glass_floor(m):
    """Sand fused to glass where the beast came up: a cracked green-glass pan, a raised lip of slag round it."""
    rnd = random.Random(6)
    m.lathe(K("ice", GLASS), [(8.0, -0.1), (8.0, 0.06), (0.0, 0.06)], (0, 0, 0), segs=24)
    for k in range(22):  # slag lumps round the lip
        a = 2 * math.pi * k / 22
        blob(m, K("rock", (0.36, 0.36, 0.3)), (0.5, 0.14, 0.35), (math.cos(a) * 8.1, 0.05, math.sin(a) * 8.1), seed=k, rough=0.3, cuts=1)
    for k in range(16):  # cracks: dark seams across the glass
        a = rnd.random() * 6.28
        d0 = rnd.uniform(0.5, 4.0)
        d1 = d0 + rnd.uniform(1.5, 3.5)
        m.rod(K("rock", (0.16, 0.2, 0.17)), 0.03, (math.cos(a) * d0, 0.065, math.sin(a) * d0), (math.cos(a + 0.2) * d1, 0.065, math.sin(a + 0.2) * d1), segs=3)


def spike(m, mat, at, h, r, lean, yaw, segs=5):
    """A tapered spike from `at`, `h` long, leaning `lean` degrees toward `yaw`."""
    ly = math.radians(lean)
    top = (at[0] + math.cos(yaw) * math.sin(ly) * h, at[1] + math.cos(ly) * h, at[2] + math.sin(yaw) * math.sin(ly) * h)
    m.rod(mat, r, at, top, r2=0.01, segs=segs)


def glass_spires(m):
    """A burst of glass spires out of the sand, the tallest about four metres."""
    rnd = random.Random(14)
    blob(m, K("rock", SAND), (1.5, 0.35, 1.3), (0, -0.05, 0), seed=3, rough=0.15, cuts=1)
    for k in range(9):
        a = rnd.random() * 6.28
        d = rnd.uniform(0.0, 1.0)
        tone = rnd.uniform(0.85, 1.1)
        spike(m, K("ice", tuple(min(v * tone, 1) for v in GLASS)), (math.cos(a) * d, 0.0, math.sin(a) * d), rnd.uniform(1.4, 4.2), rnd.uniform(0.18, 0.4), rnd.uniform(5, 30), a, segs=5)


def giant_ribs(m):
    """The bleached ribcage of something huge, half under the sand: a spine and ribs arching over head height."""
    bone = K("bone", (0.9, 0.86, 0.76))
    for k in range(7):
        f = -3.6 + k * 1.2
        m.ball(bone, (0.34, 0.3, 0.38), (0, 0.15, f), u=8, v=6)  # vertebrae
        if k in (0, 6):
            continue
        h = 3.6 - abs(k - 3) * 0.35
        for side in (-1, 1):
            if k == 5 and side == 1:
                continue  # one rib snapped off
            pts = [(side * 0.35, 0.2, f), (side * 1.8, 0.7, f), (side * 2.5, 1.8, f), (side * 2.3, h * 0.8, f), (side * 1.2, h, f)]
            m.loft(bone, [(p[0], p[1], p[2], 0.14, 0.11) for p in pts], segs=6, steps=2)
    blob(m, K("rock", SAND), (3.2, 0.4, 4.6), (0, -0.1, 0), seed=12, rough=0.12, cuts=2)
    m.walls = [[-2.4, 0.0, 0.8, 7.0], [2.4, 0.0, 0.8, 7.0]]


def sunk_column(m):
    """A sandstone column of the old pit's builders, leaning, half buried, its capital lying beside it."""
    stone = K("sandstone", (0.8, 0.66, 0.46))
    m.lathe(stone, [(0.62, -0.6), (0.55, 0.0), (0.5, 2.4), (0.0, 2.4)], (0, 0, 0), segs=12)
    for k in range(12):  # flutes
        a = 2 * math.pi * k / 12
        m.rod(K("sandstone", (0.7, 0.57, 0.4)), 0.05, (math.cos(a) * 0.53, 0.0, math.sin(a) * 0.53), (math.cos(a) * 0.49, 2.3, math.sin(a) * 0.49), segs=4)
    ybox(m, stone, (1.5, 0.45, 1.5), (1.5, 0.2, 0.6), yaw=25, tilt=12)  # the fallen capital
    blob(m, K("rock", SAND), (1.4, 0.4, 1.2), (0.2, -0.1, 0.1), seed=7, rough=0.15, cuts=1)


def glass_shards(m):
    """Small glass shards scattered in the sand (walked over)."""
    rnd = random.Random(21)
    for k in range(10):
        a, d = rnd.random() * 6.28, rnd.uniform(0.0, 1.6)
        spike(m, K("ice", GLASS), (math.cos(a) * d, -0.02, math.sin(a) * d), rnd.uniform(0.15, 0.35), rnd.uniform(0.04, 0.08), rnd.uniform(20, 60), rnd.random() * 6.28, segs=4)


# ---------------------------------------------------------------- Colossus Steps (Frostmere)
def colossus_stair(m):
    """Three giant steps cut for something far bigger than a man, frost on every tread, one corner broken away. They
    climb away from +f (the yard's middle)."""
    stone = K("stone", (0.6, 0.63, 0.7))
    for k in range(3):
        w, d, h = 7.0 - k * 1.2, 4.2 - k * 1.3, 1.1
        ybox(m, stone, (w, h, d), (0, h * (k + 0.5) - 0.1, -0.6 * k))
        ybox(m, K("ice", FROST), (w + 0.05, 0.12, d + 0.05), (0, h * (k + 1) - 0.06, -0.6 * k))
    rnd = random.Random(2)
    for k in range(6):  # the broken corner's blocks lying at the foot
        blob(m, stone, (rnd.uniform(0.4, 0.7), rnd.uniform(0.3, 0.5), rnd.uniform(0.4, 0.6)), (3.3 + rnd.uniform(-0.4, 0.8), 0.2, -1.6 + rnd.uniform(-0.6, 0.6)), seed=k, rough=0.12, cuts=1)


def colossus_hand(m):
    """A stone giant's hand broken off at the wrist, lying palm up, fingers curled, rimed with frost."""
    stone = K("stone", (0.58, 0.6, 0.66))
    blob(m, stone, (1.5, 0.6, 1.3), (0, 0.45, 0), seed=5, rough=0.06, cuts=2)  # the palm
    m.lathe(stone, [(1.1, 0.0), (1.05, 1.0), (0.0, 1.0)], (0, 0.6, -1.4), segs=10, axis="f")  # the wrist stump
    m.lathe(K("ice", FROST), [(1.12, 0.0), (1.12, 0.06), (0.0, 0.06)], (0, 0.6, -0.45), segs=10, axis="f")  # rime on the break
    for k in range(4):  # fingers: three joints each, curling up
        x = -1.0 + k * 0.66
        pts = [(x, 0.55, 1.1), (x, 0.9, 2.0), (x, 1.6, 2.4), (x * 0.95, 2.1, 2.1)]
        m.loft(stone, [(p[0], p[1], p[2], 0.3, 0.28) for p in pts], segs=8, steps=2)
    m.loft(stone, [(-1.4, 0.5, -0.2, 0.32, 0.3), (-2.0, 0.8, 0.5, 0.3, 0.28), (-2.1, 1.3, 1.1, 0.28, 0.26)], segs=8, steps=2)  # the thumb
    blob(m, K("ice", FROST), (1.0, 0.15, 0.8), (0.2, 0.95, 0.1), seed=6, rough=0.2, cuts=1)  # snow in the palm


def colossus_head(m):
    """The fallen colossus's head, tipped on its side, a crack across the brow, snow drifted against it."""
    stone = K("stone", (0.6, 0.62, 0.68))
    blob(m, stone, (2.0, 1.9, 2.2), (0, 1.6, 0), seed=11, rough=0.04, cuts=2)  # skull
    ybox(m, stone, (1.3, 1.0, 0.9), (0, 1.2, 1.95), tilt=-8)  # nose and brow ridge
    ybox(m, stone, (2.4, 0.6, 1.0), (0, 0.35, 1.5))  # jaw
    for side in (-1, 1):
        m.lathe(K("stone", (0.32, 0.34, 0.4)), [(0.36, 0.0), (0.3, 0.12), (0.0, 0.15)], (side * 0.75, 1.75, 2.05), segs=10, axis="f")  # deep eye sockets
    m.rod(K("stone", (0.25, 0.26, 0.3)), 0.06, (-1.4, 2.9, 1.2), (0.8, 2.5, 1.9), segs=4)  # the crack
    blob(m, K("ice", FROST), (2.2, 0.6, 1.4), (-0.6, 0.2, -1.6), seed=12, rough=0.2, cuts=2)  # snow drift behind


def ice_spikes(m):
    rnd = random.Random(30)
    blob(m, K("ice", FROST), (1.3, 0.3, 1.1), (0, -0.05, 0), seed=1, rough=0.2, cuts=1)
    for k in range(7):
        a, d = rnd.random() * 6.28, rnd.uniform(0.0, 0.9)
        spike(m, K("ice", (0.7, 0.84, 0.95)), (math.cos(a) * d, 0.0, math.sin(a) * d), rnd.uniform(1.0, 3.0), rnd.uniform(0.15, 0.3), rnd.uniform(5, 25), a, segs=5)


def rime_floor(m):
    """Old flagstones under a skin of rime in the middle of the steps' yard (walked over)."""
    rnd = random.Random(9)
    m.lathe(K("ice", FROST), [(8.5, -0.1), (8.5, 0.05), (0.0, 0.05)], (0, 0, 0), segs=24)
    for ring_n, r in ((8, 2.2), (14, 4.6), (20, 7.0)):
        for k in range(ring_n):
            a = 2 * math.pi * (k + 0.5 * (ring_n % 2)) / ring_n
            ybox(m, K("stone", (0.55 + rnd.uniform(-0.04, 0.04), 0.58, 0.64)), (1.5, 0.06, 1.1), (math.cos(a) * r, 0.06, math.sin(a) * r), yaw=-math.degrees(a))


# ---------------------------------------------------------------- Caldera (Cinderreach)
def crust_floor(m):
    """Cooled lava crust in the caldera's middle, split by seams that still glow (walked over)."""
    rnd = random.Random(17)
    m.lathe(K("rock", (0.14, 0.13, 0.13)), [(8.5, -0.1), (8.5, 0.05), (0.0, 0.08)], (0, 0, 0), segs=24)
    for k in range(18):
        a = rnd.random() * 6.28
        d0 = rnd.uniform(0.3, 3.5)
        d1 = d0 + rnd.uniform(1.5, 4.0)
        m.rod(glow((1.0, 0.42, 0.08)), 0.045, (math.cos(a) * d0, 0.07, math.sin(a) * d0), (math.cos(a + 0.25) * d1, 0.07, math.sin(a + 0.25) * d1), segs=3)
    for k in range(10):  # crust plates tipped up
        a, d = rnd.random() * 6.28, rnd.uniform(2.0, 7.5)
        ybox(m, K("rock", (0.18, 0.16, 0.16)), (rnd.uniform(0.8, 1.6), 0.12, rnd.uniform(0.6, 1.2)), (math.cos(a) * d, 0.08, math.sin(a) * d), yaw=rnd.uniform(0, 180), tilt=rnd.uniform(6, 14))


def basalt_columns(m):
    """A cluster of hexagonal basalt columns of different heights."""
    rnd = random.Random(23)
    for k in range(9):
        a = k * 2.4
        d = 0.0 if k == 0 else (0.75 if k < 7 else 1.45)
        h = rnd.uniform(1.2, 4.6)
        x, f = math.cos(a) * d, math.sin(a) * d
        tone = rnd.uniform(0.85, 1.15)
        m.lathe(K("rock", tuple(v * tone for v in BASALT)), [(0.44, -0.2), (0.44, h), (0.38, h + 0.06), (0.0, h + 0.06)], (x, 0, f), segs=6)


def obsidian_spire(m):
    """A tall split blade of obsidian, glassy black, with smaller blades round it."""
    rnd = random.Random(27)
    blob(m, K("rock", BASALT), (1.0, 0.3, 0.9), (0, -0.05, 0), seed=2, rough=0.25, cuts=1)
    spike(m, K("ice", (0.1, 0.08, 0.12)), (0, 0, 0), 4.6, 0.5, 6, 0.4, segs=4)
    for k in range(5):
        a = rnd.random() * 6.28
        spike(m, K("ice", (0.12, 0.1, 0.14)), (math.cos(a) * 0.6, 0, math.sin(a) * 0.6), rnd.uniform(1.0, 2.6), rnd.uniform(0.15, 0.3), rnd.uniform(15, 35), a, segs=4)


def steam_vent(m):
    """A crusted cone round a vent, its throat glowing; ash and sulphur yellow on the rim."""
    m.lathe(K("rock", (0.22, 0.2, 0.19)), [(1.4, 0.0), (1.0, 0.45), (0.45, 0.7), (0.3, 0.55), (0.0, 0.3)], (0, 0, 0), segs=12)
    m.lathe(glow((1.0, 0.5, 0.12)), [(0.3, 0.5), (0.0, 0.52)], (0, 0, 0), segs=10)
    for k in range(8):
        a = 2 * math.pi * k / 8
        blob(m, K("rock", (0.8, 0.72, 0.25)), (0.14, 0.05, 0.1), (math.cos(a) * 0.5, 0.66, math.sin(a) * 0.5), seed=k, rough=0.3, cuts=1)


def charred_stump(m):
    """A tree killed by the heat: a burnt stump with two broken limbs, ember-glow in a split."""
    char = K("bark", (0.12, 0.1, 0.09))
    m.lathe(char, [(0.55, 0.0), (0.42, 0.3), (0.36, 2.2), (0.3, 2.5), (0.0, 2.6)], (0, 0, 0), segs=8)
    m.rod(char, 0.15, (0.1, 1.8, 0), (1.1, 2.7, 0.2), r2=0.05, segs=6)
    m.rod(char, 0.12, (-0.1, 2.2, 0.1), (-0.8, 3.1, -0.3), r2=0.04, segs=6)
    m.rod(glow((0.9, 0.3, 0.05)), 0.04, (0.37, 0.4, 0.0), (0.33, 1.3, 0.05), segs=3)


# ---------------------------------------------------------------- Roc's Aerie (Stormcrown)
def nest_rim(m):
    """One stretch of the roc's nest rim: whole branches woven into a curving bank about two metres high. Built as an
    arc of the ring round the yard: its middle stands at the origin and it curves toward +f (the yard's middle)."""
    R, half = 28.0, 0.18  # ring radius and half the arc's angle (radians): about 10 m of rim
    rnd = random.Random(19)
    wood = [K("wood", (0.42, 0.33, 0.24)), K("wood", (0.5, 0.42, 0.32)), K("wood", (0.34, 0.28, 0.22))]

    def onarc(t, out, y):
        a = t * half
        return (math.sin(a) * (R + out), y, R - math.cos(a) * (R + out))

    for k in range(5):  # the packed core: heaps of twigs and moulted down along the arc
        p = onarc(-0.85 + k * 0.42, rnd.uniform(-0.3, 0.3), 0.3)
        blob(m, K("wood", (0.3, 0.25, 0.2)), (rnd.uniform(1.0, 1.4), rnd.uniform(0.9, 1.5), rnd.uniform(1.0, 1.4)), p, seed=k + 5, rough=0.3, cuts=2)
    for k in range(26):  # branches laid along the rim, crossing each other
        t0 = rnd.uniform(-1.1, 0.6)
        t1 = t0 + rnd.uniform(0.4, 0.8)
        y0, y1 = rnd.uniform(0.3, 2.0), rnd.uniform(0.3, 2.0)
        o0, o1 = rnd.uniform(-1.2, 1.2), rnd.uniform(-1.2, 1.2)
        p0, p1 = onarc(t0, o0, y0), onarc(t1, o1, y1)
        m.rod(wood[k % 3], rnd.uniform(0.09, 0.18), p0, p1, r2=0.05, segs=6)
        if k % 2 == 0:  # a twig fork
            mid = tuple((a + b) / 2 for a, b in zip(p0, p1))
            m.rod(wood[(k + 1) % 3], 0.06, mid, (mid[0] + rnd.uniform(-1.2, 1.2), mid[1] + rnd.uniform(0.4, 1.4), mid[2] + rnd.uniform(-1.2, 1.2)), r2=0.015, segs=4)
    for k in range(3):  # down feathers caught in it
        p = onarc(rnd.uniform(-0.8, 0.8), 0.9, 1.6)
        m.ball(K("feather", (0.75, 0.73, 0.7)), (0.25, 0.08, 0.18), p, u=8, v=5)


def roc_feather(m):
    """A fallen flight feather taller than a man, lying in a gentle curve (walked over)."""
    shaft = K("bone", (0.82, 0.8, 0.74))
    pts = [(0, 0.08, -2.6), (0.15, 0.12, -1.0), (0.3, 0.14, 0.8), (0.3, 0.12, 2.6)]
    m.loft(shaft, [(p[0], p[1], p[2], 0.06, 0.05) for p in pts], segs=6, steps=3)
    vane = K("feather", (0.36, 0.38, 0.44))
    for k in range(14):  # barbs on both sides, longer at the middle
        t = k / 13
        f = -1.8 + 4.2 * t
        x = 0.15 + 0.15 * t
        w = 0.25 + 0.55 * math.sin(math.pi * (0.15 + 0.8 * t))
        ybox(m, vane, (w, 0.03, 0.36), (x - w / 2 - 0.04, 0.1, f), yaw=-12)
        ybox(m, K("feather", (0.3, 0.32, 0.38)), (w * 0.7, 0.03, 0.36), (x + w * 0.35 + 0.04, 0.1, f), yaw=12)


def prey_skull(m):
    """The skull of something the roc carried up: long horned head, jaw dropped, bleached."""
    bone = K("bone", (0.88, 0.85, 0.76))
    blob(m, bone, (0.9, 0.75, 1.1), (0, 0.75, 0), seed=3, rough=0.05, cuts=2)  # braincase
    m.loft(bone, [(0, 0.7, 0.8, 0.55, 0.45), (0, 0.55, 1.8, 0.4, 0.3), (0, 0.42, 2.6, 0.26, 0.2)], segs=8, steps=2)  # snout
    m.loft(bone, [(0, 0.15, 0.4, 0.45, 0.15), (0, 0.06, 1.6, 0.32, 0.1), (0, 0.04, 2.4, 0.2, 0.08)], segs=8, steps=2)  # dropped jaw
    for side in (-1, 1):
        m.lathe(K("bone", (0.3, 0.28, 0.25)), [(0.22, 0.0), (0.18, 0.1), (0.0, 0.12)], (side * 0.55, 0.85, 0.9), segs=8, axis="f")  # eye sockets
        m.loft(K("bone", (0.72, 0.66, 0.55)), [(side * 0.6, 1.2, -0.2, 0.26, 0.26), (side * 1.6, 1.5, -0.7, 0.2, 0.2), (side * 2.4, 2.2, -0.5, 0.12, 0.12), (side * 2.5, 3.0, 0.1, 0.05, 0.05)], segs=7, steps=3)  # horns


def eggshell(m):
    """A giant egg hatched and broken: the bottom half standing as a cup with a jagged rim, curved shards round it,
    speckled."""
    rnd = random.Random(33)
    shell = K("bone", (0.86, 0.84, 0.76))
    m.lathe(shell, [(0.15, 0.0), (0.75, 0.15), (1.05, 0.55), (1.12, 0.95), (1.02, 0.95), (0.95, 0.56), (0.68, 0.22), (0.0, 0.12)], (0, 0, 0), segs=14)
    for k in range(9):  # the broken rim: points of shell standing up
        a = 2 * math.pi * k / 9 + rnd.uniform(-0.1, 0.1)
        h = rnd.uniform(0.15, 0.55)
        ybox(m, shell, (0.42, h, 0.07), (math.cos(a) * 1.07, 0.95 + h / 2 - 0.05, math.sin(a) * 1.07), yaw=-math.degrees(a) + 90, tilt=rnd.uniform(-8, 8))
    for k in range(4):  # curved shards lying round it
        a = rnd.random() * 6.28
        d = rnd.uniform(1.6, 2.2)
        m.ball(shell, (0.6, 0.08, 0.45), (math.cos(a) * d, 0.12, math.sin(a) * d), yaw=rnd.uniform(0, 180), pitch=rnd.uniform(-20, 20), u=8, v=5)
    for k in range(10):
        a, y = rnd.random() * 6.28, rnd.uniform(0.3, 0.85)
        m.ball(K("paint", (0.45, 0.38, 0.3)), (0.07, 0.05, 0.03), (math.cos(a) * 1.08, y, math.sin(a) * 1.08), yaw=-math.degrees(a) + 90, u=6, v=4)


def wind_cairn(m):
    """A cairn of flat stones on the summit, a pole on top flying tattered strips of cloth that the wind has shredded."""
    rnd = random.Random(44)
    y = 0.0
    for k in range(7):
        r = 0.9 - k * 0.1
        h = rnd.uniform(0.2, 0.32)
        ybox(m, K("stone", (0.5 + rnd.uniform(-0.05, 0.05), 0.5, 0.55)), (r * 2, h, r * 1.7), (rnd.uniform(-0.08, 0.08), y + h / 2, rnd.uniform(-0.08, 0.08)), yaw=rnd.uniform(0, 90))
        y += h
    m.rod(K("wood", (0.4, 0.34, 0.28)), 0.05, (0, y, 0), (0.1, y + 2.2, 0), segs=6)
    for k in range(4):
        col = [(0.55, 0.5, 0.7), (0.8, 0.78, 0.7), (0.45, 0.42, 0.6), (0.7, 0.66, 0.6)][k]
        ybox(m, K("cloth", col), (0.05, 0.22, 0.7 + k * 0.15), (0.1, y + 2.05 - k * 0.3, 0.4 + k * 0.07), yaw=0, tilt=-15 + k * 6)


# ---------------------------------------------------------------- Pale Throne (the Hollow Crown)
def ivory_floor(m):
    """A floor of pale tiles laid in rings round a round middle stone (walked over)."""
    m.lathe(K("stone", (0.82, 0.81, 0.78)), [(9.0, -0.1), (9.0, 0.05), (0.0, 0.05)], (0, 0, 0), segs=28)
    m.lathe(K("stone", PALE), [(1.6, 0.0), (1.6, 0.08), (0.0, 0.08)], (0, 0, 0), segs=16)
    for ring_n, r in ((10, 2.6), (18, 4.6), (26, 6.6), (32, 8.4)):
        for k in range(ring_n):
            a = 2 * math.pi * (k + 0.5 * (ring_n // 2 % 2)) / ring_n
            tone = 0.94 if k % 2 else 1.0
            ybox(m, K("stone", tuple(v * tone for v in PALE)), (2 * math.pi * r / ring_n - 0.08, 0.04, 1.8), (math.cos(a) * r, 0.07, math.sin(a) * r), yaw=-math.degrees(a) + 90)


def pale_throne(m):
    """The Pallid King's throne on a stepped dais: a tall pale back with a hollow crown carved at its top, arms like
    folded wings, a blank canvas hung behind it. Faces +f (the yard's middle)."""
    pale = K("stone", PALE)
    for k in range(3):  # the dais steps
        ybox(m, K("stone", (0.84, 0.83, 0.8)), (6.0 - k * 1.2, 0.35, 4.6 - k * 1.1), (0, 0.175 + k * 0.35, -k * 0.35))
    y0 = 1.05
    ybox(m, pale, (1.8, 0.5, 1.5), (0, y0 + 0.25, -0.7))  # seat
    ybox(m, pale, (1.9, 3.6, 0.45), (0, y0 + 2.0, -1.55))  # back
    for side in (-1, 1):
        ybox(m, pale, (0.35, 1.0, 1.6), (side * 1.0, y0 + 0.7, -0.6))  # arms
        m.lathe(pale, [(0.22, 0.0), (0.18, 0.4), (0.0, 0.45)], (side * 1.0, y0 + 1.2, 0.15), segs=8)
        ybox(m, pale, (0.25, 1.4, 0.25), (side * 0.85, y0 + 4.3, -1.55))  # the crown's points
    ybox(m, pale, (0.25, 1.8, 0.25), (0, y0 + 4.5, -1.55))
    m.lathe(K("stone", (0.78, 0.77, 0.74)), [(1.1, 0.0), (1.1, 0.25), (0.9, 0.25), (0.9, 0.05), (0.0, 0.05)], (0, y0 + 3.8, -1.55), segs=14, squash=0.3)  # the hollow ring
    for x in (-2.2, 2.2):  # posts holding the blank canvas behind
        m.rod(K("wood", (0.7, 0.68, 0.64)), 0.08, (x, 1.05, -2.2), (x, 6.0, -2.2), segs=6)
    ybox(m, K("cloth", (0.95, 0.94, 0.9)), (4.2, 4.2, 0.04), (0, 3.7, -2.25))
    m.walls = [[0.0, 0.0, 6.0, 4.6]]


def pale_column(m):
    """A broken column of the pale court: fluted drums, the top ones fallen and lying beside it."""
    pale = K("stone", PALE)
    m.lathe(pale, [(0.8, 0.0), (0.8, 0.3), (0.62, 0.36), (0.58, 0.4), (0.0, 0.4)], (0, 0, 0), segs=12)  # base
    rnd = random.Random(52)
    h = rnd.uniform(2.6, 4.2)
    m.lathe(pale, [(0.55, 0.4), (0.52, h), (0.0, h - 0.2)], (0, 0, 0), segs=12)
    for k in range(10):
        a = 2 * math.pi * k / 10
        m.rod(K("stone", (0.8, 0.79, 0.76)), 0.04, (math.cos(a) * 0.53, 0.45, math.sin(a) * 0.53), (math.cos(a) * 0.5, h - 0.2, math.sin(a) * 0.5), segs=4)
    m.lathe(pale, [(0.5, 0.0), (0.5, 0.8), (0.0, 0.8)], (1.0, 0.5, 0.8), segs=12, axis="x")  # a fallen drum
    blob(m, pale, (0.3, 0.2, 0.25), (-0.9, 0.1, 0.6), seed=4, rough=0.2, cuts=1)


def empty_frame(m):
    """A great picture frame on an easel with nothing in it but bare canvas: what the Pale Court hangs."""
    wood = K("wood", (0.82, 0.8, 0.74))
    m.rod(wood, 0.07, (-0.9, 0.0, 0.5), (-0.4, 3.2, 0.0), segs=6)
    m.rod(wood, 0.07, (0.9, 0.0, 0.5), (0.4, 3.2, 0.0), segs=6)
    m.rod(wood, 0.06, (0.0, 0.0, -1.1), (0.0, 3.0, 0.05), segs=6)
    beam(m, wood, (-1.2, 0.95, 0.35), (1.2, 0.95, 0.35), 0.12, 0.12)  # the ledge
    fw, fh, y = 2.2, 1.8, 2.0  # the frame: four bevelled sides round the canvas
    trim = K("paint", (0.9, 0.88, 0.8))
    for x in (-fw / 2, fw / 2):
        ybox(m, trim, (0.18, fh + 0.18, 0.12), (x, y, 0.42), tilt=-8)
    for dy in (-fh / 2, fh / 2):
        ybox(m, trim, (fw + 0.18, 0.18, 0.12), (0, y + dy, 0.42 + dy * 0.14), tilt=-8)
    ybox(m, K("cloth", (0.96, 0.95, 0.92)), (fw - 0.05, fh - 0.05, 0.03), (0, y, 0.4), tilt=-8)


def canvas_banner(m):
    """A tall pole with a blank canvas banner on a cross bar, its bottom edge ragged."""
    wood = K("wood", (0.74, 0.72, 0.68))
    m.rod(wood, 0.07, (0, 0, 0), (0, 5.2, 0), segs=6)
    m.rod(wood, 0.05, (-0.8, 4.9, 0.05), (0.8, 4.9, 0.05), segs=6)
    m.lathe(K("stone", PALE), [(0.4, 0.0), (0.35, 0.3), (0.0, 0.32)], (0, 0, 0), segs=8)
    cloth = K("cloth", (0.94, 0.93, 0.89))
    for k in range(5):  # strips of unequal length = a ragged bottom
        x = -0.64 + k * 0.32
        drop = 2.2 + ((k * 7) % 3) * 0.35
        ybox(m, cloth, (0.32, drop, 0.03), (x, 4.85 - drop / 2, 0.1))


MODELS = (
    ("root_floor", root_floor, False), ("root_arch", root_arch, True), ("root_knot", root_knot, True), ("moss_mound", moss_mound, False), ("shelf_fungus", shelf_fungus, True),
    ("tide_pools", tide_pools, False), ("wreck_ribs", wreck_ribs, True), ("mooring_stakes", mooring_stakes, True), ("net_poles", net_poles, True), ("kelp_heap", kelp_heap, False),
    ("glass_floor", glass_floor, False), ("glass_spires", glass_spires, True), ("giant_ribs", giant_ribs, True), ("sunk_column", sunk_column, True), ("glass_shards", glass_shards, False),
    ("colossus_stair", colossus_stair, True), ("colossus_hand", colossus_hand, True), ("colossus_head", colossus_head, True), ("ice_spikes", ice_spikes, True), ("rime_floor", rime_floor, False),
    ("crust_floor", crust_floor, False), ("basalt_columns", basalt_columns, True), ("obsidian_spire", obsidian_spire, True), ("steam_vent", steam_vent, True), ("charred_stump", charred_stump, True),
    ("nest_rim", nest_rim, True), ("roc_feather", roc_feather, False), ("prey_skull", prey_skull, True), ("eggshell", eggshell, True), ("wind_cairn", wind_cairn, True),
    ("ivory_floor", ivory_floor, False), ("pale_throne", pale_throne, True), ("pale_column", pale_column, True), ("empty_frame", empty_frame, True), ("canvas_banner", canvas_banner, True),
)


def build_all():
    fk.init()
    mk = fk.Maker()
    for name, build, solid in MODELS:
        mk.model(name, build, solid=solid, uv=0.5)
    mk.save()


if __name__ == "__main__":
    build_all()

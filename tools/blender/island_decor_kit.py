# Purpose: (depth pass 2026-12-17, director: "the zombie island needs much more decorations" -> an OVERRUN ISLAND VILLAGE)
# our own pieces of the fallen village that neither Poly Haven nor the Aurelind props have, into assets/models/fantasy/
# (footprints into data/fantasy/props.json):
#   sandbag_wall      a curved run of burlap sandbags, three courses high (about 3 m long, 0.8 m tall)
#   hut_wreck         a plank beach hut caved in: one side wall half fallen, its thatch roof slid down to the sand at
#                     the front, windows nailed over with crossed boards, corner posts leaning (5 x 4 m)
#   barricade_planks  posts with boards nailed across, some split and hanging, a crossed X-brace at each end (3 m)
# Textures come from what each part is made of (game/fantasy_models.gd + data/surfaces.json). Our own designs.
# Run: python3 tools/blender/island_decor_kit.py
# Dependencies: bpy, tools/blender/kit.py, tools/blender/fantasy_kit.py.
import math
import os
import random
import sys

import bpy
import bmesh
from mathutils import Matrix

sys.path.insert(0, os.path.dirname(__file__))
import fantasy_kit as fk
from fantasy_kit import K


def plank(m, mat, size, at, yaw=0.0, roll=0.0, pitch=0.0, bevel=0.008):
    """A board of size (across, up, along) centred at (x, y, f), turned about up (yaw), along (roll) and across (pitch), degrees."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0, matrix=Matrix.Translation((at[0], at[2], at[1])) @ Matrix.Rotation(math.radians(yaw), 4, "Z")
        @ Matrix.Rotation(math.radians(roll), 4, "Y") @ Matrix.Rotation(math.radians(pitch), 4, "X") @ Matrix.Diagonal((size[0], size[2], size[1], 1.0)))
    m._add(bm, mat, "Body", bevel)


def bag(m, mat, at, yaw, rnd):
    """One sandbag: a squashed, lumpy pillow about 0.6 x 0.25 x 0.34 m, the seam end tucked thinner."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=1.0)
    for v in bm.verts:
        x, y, z = v.co
        v.co.x = x * (1.0 - 0.18 * max(x, 0.0) ** 2)  # one end thinner (the tied neck)
        v.co.z = (z * 0.85 if z > 0 else z * 0.55)  # sagged: round on top, flat where it rests
        v.co *= 1.0 + rnd.uniform(-0.05, 0.05)
    bmesh.ops.transform(bm, matrix=Matrix.Translation((at[0], at[2], at[1])) @ Matrix.Rotation(math.radians(yaw), 4, "Z")
        @ Matrix.Rotation(math.radians(rnd.uniform(-5, 5)), 4, "X") @ Matrix.Diagonal((0.31, 0.18, 0.17, 1.0)), verts=bm.verts[:])
    m._add(bm, mat, "Body", 0)


def wood(rnd, base=(0.46, 0.39, 0.31)):
    k = rnd.uniform(0.8, 1.12)
    return K("wood", (base[0] * k, base[1] * k * rnd.uniform(0.96, 1.02), base[2] * k))


def sandbag_wall(m):
    rnd = random.Random(71)
    radius, span = 6.0, 3.0
    for row, (count, lift) in enumerate(((6, 0.0), (6, 0.23), (5, 0.45))):
        for k in range(count):
            u = (k + 0.5 + (0.5 if row % 2 else 0.0)) / 6.0 - 0.5  # each course set half a bag over the one below
            if abs(u) > 0.55:
                continue
            a = u * span / radius
            at = (math.sin(a) * radius, 0.1 + lift + rnd.uniform(-0.01, 0.02), (1.0 - math.cos(a)) * radius - row * 0.04)
            g = rnd.uniform(0.86, 1.08)
            bag(m, K("cloth", (0.4 * g, 0.34 * g, 0.24 * g)), at, math.degrees(-a) + rnd.uniform(-6, 6), rnd)
    bag(m, K("cloth", (0.34, 0.29, 0.21)), (1.75, 0.09, 0.75), 70.0, rnd)  # one fallen off the end


def hut_wreck(m):
    rnd = random.Random(72)
    w, d, wall = 5.0, 4.0, 2.4
    post = K("bark", (0.36, 0.3, 0.24))
    for sx, sf, lean in ((-1, -1, 0), (1, -1, 0), (-1, 1, 0), (1, 1, 9)):  # corner posts, the front-right one leaning out
        top = (sx * (w / 2 + math.sin(math.radians(lean)) * 1.2), wall + 0.2, sf * d / 2)
        m.rod(post, 0.09, (sx * w / 2, -0.2, sf * d / 2), top, segs=7)
    def course(x0, x1, f, y, along_x=True, skip=()):  # one row of boards along a wall, with gaps where boards are missing
        x = x0
        while x < x1 - 0.05:
            length = min(rnd.uniform(0.9, 1.7), x1 - x)
            if not any(a <= x + length / 2 <= b for a, b in skip):
                mid = x + length / 2
                at = (mid, y, f) if along_x else (f, y, mid)
                plank(m, wood(rnd), (length, 0.21, 0.035) if along_x else (0.035, 0.21, length), at,
                      yaw=0.0, roll=rnd.uniform(-1.2, 1.2) if along_x else 0.0, pitch=0.0 if along_x else rnd.uniform(-1.2, 1.2))
            x += length
    for i in range(11):  # walls: back full, front with its door, left with a boarded window, right fallen above the waist
        y = 0.12 + i * 0.22
        course(-w / 2, w / 2, d / 2, y, skip=((0.9, 1.9),) if 3 <= i <= 7 else ())  # back, window gap
        course(-w / 2, w / 2, -d / 2, y, skip=((-0.6, 0.5),) if i <= 8 else ((-1.6, -1.2),))  # front, the doorway
        course(-d / 2, d / 2, -w / 2, y, along_x=False, skip=((-0.6, 0.6),) if 3 <= i <= 7 else ())  # left, window gap
        if i < 5 or (i < 7 and rnd.random() < 0.4):
            course(-d / 2, d / 2, w / 2, y, along_x=False)  # right: only the lower half still standing
    for k in range(4):  # the right wall's boards lying fallen outside it
        plank(m, wood(rnd), (0.21, 0.035, rnd.uniform(1.0, 1.8)), (w / 2 + 0.5 + k * 0.22, 0.04 + k * 0.03, rnd.uniform(-1.2, 1.2)), yaw=rnd.uniform(-25, 25), pitch=rnd.uniform(-4, 4))
    plank(m, wood(rnd), (0.035, 0.21, 1.5), (w / 2 + 0.25, 1.4, 0.3), pitch=38)  # one hanging off a nail
    for cx, f, along_x in ((1.4, d / 2 + 0.04, True), (0.0, -w / 2 - 0.04, False)):  # windows nailed over, two boards crossed
        for tilt in (32, -28, 4):
            if along_x:
                plank(m, wood(rnd, (0.52, 0.44, 0.34)), (1.35, 0.19, 0.04), (cx, 1.36, f), roll=tilt)
            else:
                plank(m, wood(rnd, (0.52, 0.44, 0.34)), (0.04, 0.19, 1.45), (f, 1.36, cx), pitch=tilt)
    for k in range(2):  # the doorway barred from outside, one board already torn off and lying in the sand
        plank(m, wood(rnd), (1.3, 0.2, 0.05), (0.0, 0.7 + k * 0.75, -d / 2 - 0.05), roll=rnd.uniform(-8, 8))
    plank(m, wood(rnd), (1.3, 0.2, 0.05), (-0.3, 0.05, -d / 2 - 0.9), yaw=24, pitch=90)
    thatch = K("thatch", (0.56, 0.48, 0.32))
    plank(m, K("bark", (0.33, 0.27, 0.21)), (0.13, 0.13, w + 0.5), (0.0, wall + 1.05, 0.55), yaw=90, roll=0, pitch=0)  # the ridge beam, still up
    plank(m, thatch, (w + 0.6, 0.22, 2.9), (0.0, wall + 0.52, 1.55), pitch=-36, bevel=0.06)  # back slope, still on
    plank(m, thatch, (w * 0.7, 0.22, 2.7), (0.6, 1.02, -3.0), pitch=46, roll=-6, bevel=0.06)  # front slope, slid down: its foot in the sand, its top on the front wall
    for k in range(9):  # loose thatch bundles and broken rafters around it
        a = rnd.uniform(-math.pi, 0.3)
        fk.blob(m, thatch, (rnd.uniform(0.3, 0.5), 0.12, rnd.uniform(0.25, 0.4)), (math.cos(a) * rnd.uniform(2.6, 3.6), 0.06, math.sin(a) * rnd.uniform(2.6, 3.4)), seed=k, rough=0.3, cuts=1)
    for k in range(3):
        m.rod(post, 0.05, (rnd.uniform(-2, 2), 0.05, -2.6 - k * 0.3), (rnd.uniform(-2, 2), 0.5 + k * 0.3, -d / 2 + 0.1), segs=5)


def barricade_planks(m):
    rnd = random.Random(73)
    post = K("bark", (0.35, 0.29, 0.23))
    for x in (-1.5, 0.0, 1.5):
        m.rod(post, 0.08, (x, -0.3, 0.0), (x + rnd.uniform(-0.05, 0.05), 1.55, rnd.uniform(-0.04, 0.04)), segs=7)
    for i, y in enumerate((0.3, 0.62, 0.95, 1.28)):
        for half in (-0.75, 0.75):
            if (i, half) == (2, 0.75):  # split: one short end hanging from its last nail
                plank(m, wood(rnd), (0.75, 0.2, 0.04), (0.55, y - 0.25, 0.09), roll=-52)
                continue
            plank(m, wood(rnd), (1.58, 0.2, 0.04), (half, y, 0.09), roll=rnd.uniform(-6, 6))
    for x in (-1.75, 1.75):  # X-braces at the ends
        for s in (-1, 1):
            m.rod(post, 0.06, (x, 0.0, -0.55 * s), (x, 1.3, 0.55 * s), segs=6)
    plank(m, wood(rnd), (0.2, 0.04, 1.2), (0.4, 0.03, -0.8), yaw=30)  # a fallen board


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    fk.init()
    maker = fk.Maker()
    maker.model("sandbag_wall", sandbag_wall, solid=True, uv=0.5)
    maker.model("hut_wreck", hut_wreck, solid=True, uv=0.5)
    maker.model("barricade_planks", barricade_planks, solid=True, uv=0.5)
    maker.save()


if __name__ == "__main__":
    main()

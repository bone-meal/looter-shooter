# Purpose: developer-time script (polish pass, director 2026-12-03 "club island filler" -> BEACH CLUB). Models the
# beach club round the neon club and casino, placed by game/club_beach.gd:
#   beach_set: two sun loungers with cushions under a striped parasol, a little table with drinks between them.
#   tiki_bar: a round beach bar: bamboo posts, a tiered thatch roof, a bamboo counter ring with stools, bottles,
#     hanging lanterns and a painted board.
#   tiki_torch: a bamboo torch with a woven cup on top (its flame is drawn by game/fire_flames.gd at the cup).
#   boardwalk: 4 m of plank walk on low joists, its top 0.12 m over the sand.
# Model axes: x right, y up, f forward; the foot at the origin. Footprints go to data/fantasy/props.json.
# Dependencies: kit.py, fantasy_kit.py (materials, blob, Maker), fantasy_buildings.py (beam, shingles),
# fantasy_life.py (post, barrel_at).
# Run: python3 tools/blender/beach_club.py   (ONLY=a,b builds just those; needs pip packages bpy, numpy, pillow)
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import fantasy_kit as fk
from fantasy_kit import K, ROPE
from fantasy_buildings import beam, shingles
from fantasy_life import post

BAMBOO = (0.78, 0.66, 0.4)
TEAK = (0.48, 0.32, 0.2)
THATCH = (0.8, 0.68, 0.42)
PINK = (0.95, 0.3, 0.6)
TEAL = (0.2, 0.75, 0.78)
WHITE = (0.94, 0.93, 0.9)
DECK = (0.62, 0.48, 0.32)


def lounger(m, x, f, yaw_deg, cushion):
    """A sun lounger: teak frame on four legs, slatted bed, raised back, a long cushion. Its head points along +f
    turned by yaw_deg about the up axis round (x, f)."""
    a = math.radians(yaw_deg)
    ca, sa = math.cos(a), math.sin(a)

    def at(lx, y, lf):
        return (x + lx * ca + lf * sa, y, f - lx * sa + lf * ca)

    wood = K("wood", TEAK)
    for lx in (-0.33, 0.33):
        beam(m, wood, at(lx, 0.32, -0.95), at(lx, 0.32, 0.45), 0.06, 0.08)  # side rails
        for lf in (-0.9, 0.35):
            beam(m, wood, at(lx, 0.0, lf), at(lx, 0.32, lf), 0.06, 0.06)  # legs
        beam(m, wood, at(lx, 0.32, 0.45), at(lx, 0.85, 0.95), 0.06, 0.07)  # the raised back's sides
    for k in range(7):  # slats across the bed
        lf = -0.9 + k * 0.2
        beam(m, wood, at(-0.36, 0.37, lf), at(0.36, 0.37, lf), 0.12, 0.03)
    beam(m, K("cloth", cushion), at(0.0, 0.44, -0.95), at(0.0, 0.44, 0.45), 0.66, 0.1)  # cushion on the bed
    beam(m, K("cloth", cushion), at(0.0, 0.44, 0.45), at(0.0, 0.93, 0.92), 0.66, 0.1)  # and on the back
    beam(m, K("cloth", WHITE), at(0.0, 0.5, -0.25), at(0.0, 0.5, -0.05), 0.67, 0.02)  # a white band across


def beach_set(m):
    """Two loungers side by side facing the sea (+f), a striped parasol between and behind them, a table with drinks."""
    lounger(m, -0.75, 0.0, 180, TEAL)
    lounger(m, 0.75, 0.0, 180, PINK)
    pole = K("wood", WHITE)
    m.rod(pole, 0.035, (0, 0, 0.6), (0, 2.45, 0.6), segs=6)
    m.lathe(K("metal", (0.3, 0.3, 0.32)), [(0.25, 0.0), (0.22, 0.06), (0.05, 0.08)], (0, 0, 0.6), segs=10)  # its foot
    n = 8
    for k in range(n):  # the canopy: alternating white and teal panels, each a flat triangle fan piece
        a0 = 2 * math.pi * k / n
        a1 = 2 * math.pi * (k + 1) / n
        col = WHITE if k % 2 else TEAL
        r = 1.75  # the canopy's reach
        top = (0, 2.55, 0.6)
        p0 = (math.cos(a0) * r, 2.1, 0.6 + math.sin(a0) * r)
        p1 = (math.cos(a1) * r, 2.1, 0.6 + math.sin(a1) * r)
        fan(m, K("cloth", col), top, p0, p1)
    m.lathe(K("cloth", WHITE), [(0.06, 2.5), (0.06, 2.62), (0.0, 2.66)], (0, 0, 0.6), segs=8)  # the finial
    # the table between the loungers' heads, two drinks with straws
    m.lathe(K("wood", TEAK), [(0.28, 0.5), (0.28, 0.54), (0.0, 0.54)], (0, 0, -0.55), segs=12)
    m.rod(K("wood", TEAK), 0.04, (0, 0, -0.55), (0, 0.5, -0.55), segs=6)
    for dx, col in ((-0.1, (1.0, 0.55, 0.15)), (0.1, (0.9, 0.2, 0.35))):
        m.lathe(fk.c(col), [(0.035, 0.54), (0.045, 0.66), (0.0, 0.66)], (dx, 0, -0.55), segs=8)
        m.rod(fk.c(WHITE), 0.006, (dx, 0.6, -0.55), (dx + 0.03, 0.73, -0.53), segs=4)


def fan(m, mat, a, b, c):
    """One flat triangle a, b, c (x, y, f) as a very thin wedge (so it shows from both sides)."""
    import bmesh
    bm = bmesh.new()
    vs = [bm.verts.new((p[0], p[2], p[1])) for p in (a, b, c)]
    bm.faces.new(vs)
    bm.faces.new(list(reversed([bm.verts.new((p[0], p[2], p[1] - 0.01)) for p in (a, b, c)])))
    m._add(bm, mat, "Body", 0)


def tiki_bar(m):
    """A round beach bar about 6.4 m across: six bamboo posts under a tiered thatch roof, a ring counter (open at the back
    for the barman), stools round it, bottles on a shelf, lanterns."""
    rnd = random.Random(7)
    bamboo = K("wood", BAMBOO)
    r_post = 2.6
    for k in range(6):
        a = 2 * math.pi * k / 6
        x, f = math.cos(a) * r_post, math.sin(a) * r_post
        post(m, bamboo, x, f, 3.0, r=0.1)
        for y in (0.8, 1.7, 2.5):
            m.lathe(K("wood", (0.6, 0.5, 0.3)), [(0.115, y - 0.02), (0.115, y + 0.02)], (x, 0, f), segs=8)  # nodes
    shingles(m, K("thatch", THATCH), 3.9, 0.15, 2.85, 4.9, 4, 12)
    m.lathe(K("thatch", (0.7, 0.58, 0.34)), [(3.9, 2.78), (3.95, 2.9)], (0, 0, 0), segs=12)  # the roof's ragged edge
    # the counter: a ring of bamboo fronts with a teak top, open over the back quarter
    n = 18
    r_in, r_out = 1.55, 2.05
    for k in range(n):
        a0 = 2 * math.pi * k / n
        if math.pi * 0.35 < a0 < math.pi * 0.65:
            continue  # the barman's way in (toward +f: the back)
        a1 = 2 * math.pi * (k + 1) / n
        mid = (a0 + a1) / 2
        x, f = math.cos(mid) * r_out, math.sin(mid) * r_out
        for j in range(3):
            aj = a0 + (a1 - a0) * (j + 0.5) / 3
            post(m, bamboo, math.cos(aj) * r_out, math.sin(aj) * r_out, 1.05, r=0.055)
        beam(m, K("wood", TEAK), (math.cos(a0) * (r_in + r_out) / 2, 1.1, math.sin(a0) * (r_in + r_out) / 2), (math.cos(a1) * (r_in + r_out) / 2, 1.1, math.sin(a1) * (r_in + r_out) / 2), r_out - r_in + 0.15, 0.08)
    for k in range(7):  # stools round the outside
        a = 2 * math.pi * (k + 0.5) / 7 + math.pi * 0.62
        x, f = math.cos(a) * 2.6, math.sin(a) * 2.6
        if math.pi * 0.3 < (a % (2 * math.pi)) < math.pi * 0.7:
            continue
        m.rod(bamboo, 0.04, (x, 0, f), (x, 0.72, f), segs=5)
        m.lathe(K("leather", (0.45, 0.28, 0.18)), [(0.2, 0.72), (0.2, 0.79), (0.0, 0.8)], (x, 0, f), segs=10)
    # the back shelf with bottles, inside the ring
    m.box(K("wood", TEAK), (1.6, 0.06, 0.3), (0, 1.5, 0.9), bevel=0.0)
    m.box(K("wood", TEAK), (1.6, 0.06, 0.3), (0, 1.9, 0.9), bevel=0.0)
    for k in range(10):
        x = -0.7 + k * 0.155
        y = 1.53 if k % 2 else 1.93
        col = [(0.2, 0.55, 0.25), (0.75, 0.45, 0.15), (0.85, 0.85, 0.8), (0.55, 0.12, 0.15)][k % 4]
        m.lathe(fk.c(col), [(0.04, y), (0.04, y + 0.2), (0.015, y + 0.27), (0.0, y + 0.28)], (x, 0, 0.9), segs=8)
    m.rod(bamboo, 0.04, (-0.85, 0, 0.9), (-0.85, 2.0, 0.9), segs=5)
    m.rod(bamboo, 0.04, (0.85, 0, 0.9), (0.85, 2.0, 0.9), segs=5)
    # lanterns hanging under the roof, glowing
    for k in range(3):
        a = 2 * math.pi * k / 3 + 0.5
        x, f = math.cos(a) * 1.8, math.sin(a) * 1.8
        m.rod(K("cloth", ROPE), 0.01, (x, 2.9, f), (x, 2.35, f), segs=3)
        m.ball(fk.GLOW, (0.14, 0.18, 0.14), (x, 2.22, f), u=8, v=6)
    # the painted board over the front
    m.box(K("wood", TEAK), (1.8, 0.5, 0.06), (0, 2.6, -r_post - 0.05), bevel=0.01)
    m.box(fk.c(PINK), (1.55, 0.3, 0.02), (0, 2.6, -r_post - 0.09), bevel=0.0)
    for k in range(4):  # a few leaves of thatch hanging loose
        a = rnd.uniform(0, 2 * math.pi)
        m.rod(K("thatch", THATCH), 0.02, (math.cos(a) * 3.85, 2.85, math.sin(a) * 3.85), (math.cos(a) * 3.95, 2.45, math.sin(a) * 3.95), segs=3)


def tiki_torch(m):
    """A bamboo torch: a pole with nodes pushed into the sand, a woven cup on top (the flame stands at y 2.25)."""
    bamboo = K("wood", BAMBOO)
    m.rod(bamboo, 0.045, (0, -0.1, 0), (0, 2.0, 0), r2=0.04, segs=6)
    for y in (0.5, 1.1, 1.6):
        m.lathe(K("wood", (0.6, 0.5, 0.3)), [(0.05, y - 0.015), (0.05, y + 0.015)], (0, 0, 0), segs=6)
    m.lathe(K("thatch", (0.55, 0.42, 0.25)), [(0.05, 1.95), (0.12, 2.05), (0.15, 2.22), (0.13, 2.25), (0.0, 2.2)], (0, 0, 0), segs=8)
    m.lathe(K("cloth", ROPE), [(0.13, 2.08), (0.13, 2.12)], (0, 0, 0), segs=8)
    m.ball(fk.GLOW, (0.09, 0.04, 0.09), (0, 2.23, 0), u=6, v=4)


def boardwalk(m):
    """4 m of plank walk 2.6 m wide on joists, top 0.12 m over the sand; a rope edge on low posts."""
    for x in (-1.0, 0.0, 1.0):
        m.box(K("wood", (0.4, 0.3, 0.2)), (0.12, 0.06, 4.0), (x, 0.03, 0), bevel=0.0)
    for k in range(20):
        tone = 0.9 + 0.1 * ((k * 7) % 3) / 2
        m.box(K("wood", tuple(v * tone for v in DECK)), (2.6, 0.05, 0.18), (0, 0.095, -2.0 + 0.1 + k * 0.2), bevel=0.0)


def build_all():
    fk.init()
    mk = fk.Maker()
    mk.model("beach_set", beach_set, solid=True, uv=0.5)
    mk.model("tiki_bar", tiki_bar, solid=True, uv=0.5)
    mk.model("tiki_torch", tiki_torch, solid=True, uv=0.5)
    mk.model("boardwalk", boardwalk, solid=False, uv=0.5)
    mk.save()


if __name__ == "__main__":
    build_all()

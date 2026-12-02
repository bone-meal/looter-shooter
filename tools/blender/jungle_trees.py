# Purpose: developer-time script (polish pass, director 2026-12-02 "jungle trees"). Models Brinemouth's jungle and
# mangrove trees, instanced like the other trees (game/fantasy_scatter.gd, one draw per kind and chunk):
#   tree_jungle: a tall rainforest giant: pale buttressed trunk, a wide flat crown on spreading limbs, a lower layer
#     of leaves, lianas hanging to the ground, ferns and moss on the trunk.
#   tree_mangrove: a low dense crown over a short twisted trunk standing on arched stilt roots, aerial roots
#     dangling; it grows on the low ground by the water (data/fantasy/world.json region "shore_trees").
# Model axes: x right, y up, f forward; the foot at the origin. Footprints go to data/fantasy/props.json.
# Dependencies: kit.py, fantasy_kit.py (materials, blob, Maker), fantasy_buildings.py (beam).
# Run: python3 tools/blender/jungle_trees.py   (ONLY=a,b builds just those; needs pip packages bpy, numpy, pillow)
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import fantasy_kit as fk
from fantasy_kit import K, blob
from fantasy_buildings import beam

LEAVES = [(0.16, 0.36, 0.14), (0.2, 0.43, 0.16), (0.12, 0.3, 0.12)]
DARK_LEAVES = [(0.12, 0.28, 0.13), (0.15, 0.33, 0.15), (0.1, 0.24, 0.11)]
VINE = (0.18, 0.3, 0.12)


def tree_jungle(m):
    rnd = random.Random(21)
    bark = K("bark", (0.5, 0.45, 0.37))
    h = 11.0
    m.loft(bark, [(0, 0, 0, 0.5, 0.5), (0.05, 3.0, 0.0, 0.38, 0.38), (0.15, 7.0, 0.1, 0.28, 0.28), (0.2, h - 0.6, 0.15, 0.22, 0.22)], segs=8, steps=3)
    for k in range(5):  # buttress fins: thin tall slabs from the trunk down to the ground
        a = 2 * math.pi * k / 5 + 0.3
        out = 1.7 + 0.3 * (k % 2)
        beam(m, bark, (math.cos(a) * 0.2, 2.2, math.sin(a) * 0.2), (math.cos(a) * out, -0.2, math.sin(a) * out), 0.14, 0.75)
    limbs = []
    for k in range(5):  # limbs spreading wide under the crown
        a = 2 * math.pi * k / 5 + rnd.uniform(-0.25, 0.25)
        tip = (0.2 + math.cos(a) * 4.0, h + rnd.uniform(-0.4, 0.6), 0.15 + math.sin(a) * 4.0)
        m.rod(bark, 0.16, (0.2, h - 1.6, 0.15), tip, r2=0.06, segs=5)
        limbs.append(tip)
    for k, tip in enumerate(limbs):  # the flat crown: a wide flattened puff over each limb's end and one in the middle
        blob(m, K("leaf", LEAVES[k % 3]), (2.3, 1.0, 2.3), (tip[0] * 0.85, tip[1] + 0.5, tip[2] * 0.85), seed=40 + k, rough=0.22)
    blob(m, K("leaf", LEAVES[1]), (2.6, 1.2, 2.6), (0.2, h + 1.0, 0.15), seed=47, rough=0.2)
    for k, (x, f) in enumerate(((1.6, -1.0), (-1.4, 1.2))):  # a lower layer
        blob(m, K("leaf", DARK_LEAVES[k]), (1.5, 0.8, 1.5), (x, 6.4 + k * 0.6, f), seed=50 + k, rough=0.22)
        m.rod(bark, 0.08, (0.12, 5.6 + k * 0.6, 0.05), (x * 0.8, 6.3 + k * 0.6, f * 0.8), r2=0.04, segs=5)
    for k, tip in enumerate(limbs[:4]):  # lianas hanging from the limbs, swinging a little
        x, y, f = tip[0] * 0.7, tip[1] - 0.3, tip[2] * 0.7
        sway = 0.4 if k % 2 else -0.4
        m.loft(K("bark", VINE), [(x, y, f, 0.035, 0.035), (x + sway, y * 0.55, f, 0.04, 0.04), (x + sway * 0.3, 0.0, f + 0.3, 0.035, 0.035)], segs=4, steps=3)
    for k in range(3):  # ferns and moss on the trunk
        a = k * 2.1
        blob(m, K("leaf", (0.24, 0.42, 0.16)), (0.45, 0.22, 0.45), (math.cos(a) * 0.38, 3.5 + k * 1.6, math.sin(a) * 0.38), seed=60 + k, rough=0.3, cuts=1)


def tree_mangrove(m):
    rnd = random.Random(33)
    bark = K("bark", (0.36, 0.3, 0.24))
    root_top = 1.7
    for k in range(9):  # arched stilt roots from the trunk's foot down into the mud
        a = 2 * math.pi * k / 9 + rnd.uniform(-0.15, 0.15)
        out = rnd.uniform(1.5, 2.3)
        start = (math.cos(a) * 0.15, root_top - rnd.uniform(0.0, 0.5), math.sin(a) * 0.15)
        knee = (math.cos(a) * out * 0.6, root_top + 0.15, math.sin(a) * out * 0.6)
        foot = (math.cos(a) * out, -0.2, math.sin(a) * out)
        m.loft(bark, [start + (0.12, 0.12), knee + (0.1, 0.1), foot + (0.08, 0.08)], segs=5, steps=3)
    m.loft(bark, [(0, root_top - 0.6, 0, 0.3, 0.3), (0.1, 2.8, 0.05, 0.24, 0.24), (-0.05, 3.8, 0.1, 0.17, 0.17)], segs=7, steps=2)
    limbs = []
    for k in range(4):
        a = 2 * math.pi * k / 4 + 0.5
        tip = (math.cos(a) * 1.9, 4.9 + rnd.uniform(-0.2, 0.3), math.sin(a) * 1.9)
        m.rod(bark, 0.1, (-0.05, 3.6, 0.1), tip, r2=0.05, segs=5)
        limbs.append(tip)
    for k, tip in enumerate(limbs):  # a dense low dome
        blob(m, K("leaf", DARK_LEAVES[k % 3]), (1.9, 1.25, 1.9), (tip[0] * 0.9, tip[1] + 0.4, tip[2] * 0.9), seed=70 + k, rough=0.2)
    blob(m, K("leaf", DARK_LEAVES[1]), (2.2, 1.4, 2.2), (0.0, 5.8, 0.1), seed=75, rough=0.18)
    for k, tip in enumerate(limbs):  # aerial roots dangling from the limbs
        x, f = tip[0] * 0.75, tip[2] * 0.75
        m.rod(bark, 0.03, (x, tip[1] - 0.5, f), (x * 1.05, 0.6 + 0.4 * (k % 2), f * 1.05), segs=4)


def build_all():
    fk.init()
    mk = fk.Maker()
    mk.model("tree_jungle", tree_jungle, solid=True, uv=0.5)
    mk.model("tree_mangrove", tree_mangrove, solid=True, uv=0.5)
    mk.save()


if __name__ == "__main__":
    build_all()

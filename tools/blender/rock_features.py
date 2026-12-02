# Purpose: developer-time script (polish pass, director 2026-12-02 "small world gaps"). Models the two natural rock
# features the countries never had, one of each per country stone (data/fantasy/country_rocks.json "stone"):
#   cave_<stone>: a cave mouth in a knot of rock, its dark opening at the foot of the front (+f, which the game turns
#     to face downhill), fallen blocks before it. Not enterable: the rock is solid.
#   arch_<stone>: a free-standing natural arch of weathered rock, high enough to walk under; its feet are named as
#     walls so only they stop people (game/fantasy_scatter.gd).
# Laid by core/fantasy_layout.gd _country_rocks: a share of the crags become caves, a share of the boulders arches.
# Dependencies: kit.py, fantasy_kit.py (materials, Maker, blob), fantasy_clutter.py (STONES: each stone's colour).
# Run: python3 tools/blender/rock_features.py   (ONLY=a,b builds just those; needs pip packages bpy, numpy, pillow)
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import fantasy_kit as fk
from fantasy_kit import K, c, blob
from fantasy_clutter import STONES


def shade(rgb, k):
    return tuple(min(v * k, 1.0) for v in rgb)


def cave_mouth(m, kind, rgb, cap, seed):
    """About 10 m across, 6 m tall: a heap of rock with an arched opening about 4 m wide and 3.6 m high at the front."""
    rnd = random.Random(seed)
    blob(m, K(kind, shade(rgb, 0.85)), (4.6, 3.4, 3.0), (0, 2.4, -1.6), seed=seed, rough=0.28, cuts=2)  # the body behind
    blob(m, K(kind, shade(rgb, 0.92)), (3.0, 2.2, 2.2), (rnd.uniform(-0.8, 0.8), 4.6, -1.8), seed=seed + 1, rough=0.3, cuts=2)
    for side in (-1, 1):  # the cheeks either side of the opening
        blob(m, K(kind, shade(rgb, 0.95 + 0.05 * side)), (1.5, 2.6, 1.6), (side * 3.0, 1.6, 0.4), seed=seed + 2 + side, rough=0.3, cuts=2)
        blob(m, K(kind, shade(rgb, 0.9)), (1.2, 1.4, 1.2), (side * 4.3, 0.8, 0.1), seed=seed + 5 + side, rough=0.3, cuts=1)
    blob(m, K(kind, shade(rgb, 1.02)), (3.4, 1.1, 1.5), (0, 4.2, 0.6), seed=seed + 8, rough=0.25, cuts=2)  # the lintel
    dark = K(kind, shade(rgb, 0.12))  # the dark inside: a hollow shell set back in the opening
    m.lathe(dark, [(2.0, 0.0), (2.0, 1.9), (1.65, 3.0), (0.9, 3.6), (0.0, 3.75)], (0, -0.2, 0.75), segs=12, squash=0.55)
    blob(m, K(kind, shade(rgb, 0.08)), (1.9, 1.8, 1.2), (0, 1.5, 0.0), seed=seed + 9, rough=0.1, cuts=1)
    for j in range(5):  # blocks fallen before it
        blob(m, K(kind, shade(rgb, rnd.uniform(0.85, 1.05))), (rnd.uniform(0.35, 0.75),) * 3, (rnd.choice((-1, 1)) * rnd.uniform(2.4, 4.0), 0.25, rnd.uniform(1.6, 3.0)), seed=seed + 20 + j, rough=0.3, cuts=1)
    if cap:
        blob(m, c(cap), (3.4, 0.35, 2.2), (0, 5.6, -1.6), seed=seed + 30, rough=0.2, cuts=1)
        blob(m, c(cap), (2.4, 0.2, 0.9), (0, 4.6, 0.6), seed=seed + 31, rough=0.2, cuts=1)


def rock_arch(m, kind, rgb, cap, seed):
    """A natural arch about 10 m across and 7 m tall, the gap under it 5 m wide and 4.5 m high."""
    rnd = random.Random(seed)
    rock = K(kind, rgb)
    for side in (-1, 1):  # the two legs, wide at the foot, one thicker than the other
        x = side * 3.9
        t = 1.15 if side < 0 else 0.85
        m.loft(K(kind, shade(rgb, 0.92)), [(x, -0.4, 0.0, 1.9 * t, 1.6 * t), (x * 0.98 + 0.2, 1.8, 0.25, 1.45 * t, 1.3 * t), (x * 0.9 - 0.1, 4.0, -0.1, 1.3 * t, 1.15), (x * 0.8, 5.4, 0.1, 1.25, 1.1)], segs=9, steps=2)
        blob(m, K(kind, shade(rgb, 0.88)), (1.8, 1.0, 1.6), (x * 1.1, 0.3, 0.2), seed=seed + 2 + side, rough=0.3, cuts=1)
    # the span: a thick lumpy band over the top
    m.loft(rock, [(-3.4, 5.0, 0.0, 1.4, 1.4), (-1.9, 6.5, 0.2, 1.15, 1.2), (-0.4, 6.9, 0.0, 0.85, 0.95), (1.4, 6.3, -0.25, 0.75, 0.85), (3.2, 5.0, 0.0, 1.05, 1.1)], segs=9, steps=3)
    for k in range(4):  # lumps along the top so the line is not smooth
        x = -2.7 + k * 1.8
        blob(m, K(kind, shade(rgb, rnd.uniform(0.9, 1.05))), (rnd.uniform(0.8, 1.2), rnd.uniform(0.5, 0.8), rnd.uniform(0.8, 1.1)), (x, 6.6 - abs(x) * 0.3, rnd.uniform(-0.2, 0.2)), seed=seed + 10 + k, rough=0.3, cuts=1)
    for j in range(4):  # rubble at the feet
        blob(m, K(kind, shade(rgb, 0.9)), (rnd.uniform(0.3, 0.6),) * 3, (rnd.choice((-1, 1)) * rnd.uniform(4.5, 6.0), 0.2, rnd.uniform(-1.5, 1.5)), seed=seed + 20 + j, rough=0.3, cuts=1)
    if cap:
        blob(m, c(cap), (3.0, 0.3, 1.0), (0, 7.2, 0), seed=seed + 30, rough=0.2, cuts=1)
    m.walls = [[-3.9, 0.0, 3.0, 3.0], [3.9, 0.0, 3.0, 3.0]]


def build_all():
    fk.init()
    mk = fk.Maker()
    for k, (name, (kind, rgb, cap)) in enumerate(sorted(STONES.items())):
        mk.model("cave_" + name, lambda m, kind=kind, rgb=rgb, cap=cap, k=k: cave_mouth(m, kind, rgb, cap, 501 + k * 17))
        mk.model("arch_" + name, lambda m, kind=kind, rgb=rgb, cap=cap, k=k: rock_arch(m, kind, rgb, cap, 701 + k * 19))
    mk.save()


if __name__ == "__main__":
    build_all()

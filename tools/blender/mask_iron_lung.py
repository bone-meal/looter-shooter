# Iron Lung mask (elite / mob mask 26, diary/DECISIONS_SKINS.md B26 "heavy industrial gas mask with moving pistons",
# plan in diary/MASK_PLANS_DROPS.md 26): a furnace-room respirator of riveted boiler iron that breathes by machine.
# FRONT = a riveted iron face plate under a jutting brow ledge, two small deep-set round lenses in thick bolted bezels
# (a dull furnace glow behind smoked glass, fxR_), one big round intake drum with a radial-fin grille on the mouth, a
# piston up each cheek (iron cylinder, bright steel rod = fxB_, the part the game slides). SIDE = the pistons standing
# proud, cooling fins along the jaw, armoured hoses looping from the drum back under the ears, iron bands over the
# crown. BACK = a riveted pressure tank across the back of the head (gauge, valve wheel), a two-plate neck guard.
# Run: python3 tools/blender/mask_iron_lung.py <out dir> [all | 34,front,side,back]   (env RES / SPP)
# Game build: python3 tools/blender/mask_bake.py iron_lung
# Dependencies: tools/blender/mask_kit.py.
import os
import sys
import math

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mask_kit as K  # noqa: E402
from mask_kit import np, sd_ellipsoid, sd_capsule, sd_box, smin, smax, groove  # noqa: E402
from mathutils import Vector  # noqa: E402

GAME_FIT = {"scale": 0.13, "lift": 0.10, "back": -0.02}
SC = K.setup(261)

IRON = K.steel("iron", base=(0.045, 0.043, 0.04), heat=0.12, rust=0.85, scale=1.4, rough=0.62)
ROD = K.steel("fxB_rod", base=(0.52, 0.52, 0.54), heat=0.25, rust=0.0, scale=2.0, rough=0.18)
BRASS = K.simple("brass", (0.55, 0.38, 0.13), 0.32, metal=1.0)
GLASS = K.simple("gauge_glass", (0.85, 0.82, 0.72), 0.25)
LENS = K.glow("fxR_furnace", (1.0, 0.3, 0.04), 1.6, base=(0.02, 0.01, 0.005))
DARK = K.simple("soot_dark", (0.006, 0.006, 0.006), 0.9)
HOSE = K.rubber("hose", (0.03, 0.028, 0.026))
GRILLE = K.steel("grille", base=(0.2, 0.2, 0.21), heat=0.3, rust=0.4, scale=2.0, rough=0.45)

PIST_DIR = np.array([0.0, 0.12, 1.0]) / np.linalg.norm([0.0, 0.12, 1.0])  # both pistons parallel: one slide vector moves both rods


# ------------------------------------------------------------------ the iron body (one solid: shell, face plate, brow, fins)
def body(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    d = sd_ellipsoid(P, (0, 0.03, 0.3), (0.68, 0.8, 0.78))
    d = smin(d, sd_capsule(P, (0, 0.07, -0.15), (0, 0.09, -0.95), 0.5), 0.2)
    d = smin(d, sd_box(P, (0, -0.15, -0.35), (0.5, 0.42, 0.45), 0.25), 0.15)  # a squarer jaw box under the face
    d = smax(d, -(y + 0.6), 0.08)  # the front flattened for the plate
    plate = sd_box(P, (0, -0.63, -0.02), (0.5, 0.06, 0.56), 0.09)
    d = smin(d, plate, 0.015)
    d = groove(d, np.maximum(np.abs(x) - 0.47, np.abs(z + 0.02) - 0.53), 0.01, 0.012)  # the plate's riveted seam
    for s in (-1, 1):  # (v2) brow ledge jutting over the lenses, arched up in the middle and swept back at the temples
        d = smin(d, sd_capsule(P * np.array([1, 1, 1.6]), (0, -0.78, 0.6 * 1.6), (s * 0.3, -0.75, 0.53 * 1.6), 0.08), 0.03)
        d = smin(d, sd_capsule(P * np.array([1, 1, 1.6]), (s * 0.3, -0.75, 0.53 * 1.6), (s * 0.58, -0.55, 0.47 * 1.6), 0.07), 0.04)
    # (v2) crown plates: an overlapping seam ring round the crown and a seam either side of the middle band
    d = groove(d, np.where(y > -0.55, z - 0.62, -9.0), 0.008, 0.01, 0.015)
    for s in (-1, 1):
        d = groove(d, np.where((z > 0.05) & (y > -0.55), x - s * 0.34, -9.0) * s, 0.008, 0.01, 0.0)
    for s in (-1, 1):  # lens sockets: deep round holes
        hole = np.maximum(np.hypot(x - s * 0.24, z - 0.33) - 0.105, np.abs(y + 0.75) - 0.16)
        d = smax(d, -hole, 0.012)
        for k in range(6):  # cooling fins stacked along the jaw
            zz = -0.36 - 0.075 * k
            fin = sd_box(P, (s * 0.53, -0.15, zz), (0.09, 0.2, 0.012), 0.008)
            d = smin(d, fin, 0.01)
    # iron bands over the crown: front-to-back along the middle and ear to ear
    shell = sd_ellipsoid(P, (0, 0.03, 0.3), (0.68, 0.8, 0.78))
    band = np.maximum(np.abs(shell - 0.015) - 0.028, np.minimum(np.abs(x) - 0.07, np.abs(y - 0.05) - 0.07))
    d = smin(d, np.where(z > 0.05, band, 9.0), 0.012)
    # neck guard: two plates overlapping down the back to the collar
    for zt in (-0.45, -0.72):
        d = groove(d, np.where(y > -0.1, z - zt, -9.0), 0.008, 0.01, 0.02)  # (-9: the step raises the far side of the plane)
    return smax(d, -(z + 0.98), 0.02)


K.sdf_mesh("body", body, (-0.85, -0.9, -1.02), (0.85, 0.95, 1.12), 0.011, IRON)

# rivets round the face plate and along the bands
for i in range(14):
    t = i / 13
    for s in (-1, 1):
        K.ball("rivet", 0.024, (s * 0.47, -0.7, 0.48 - 1.0 * t), IRON, (1, 0.7, 1), 8)
for i in range(9):
    xx = -0.42 + 0.84 * i / 8
    for zz in (0.5, -0.55):
        if zz < 0 and abs(xx) < 0.3:
            continue  # the drum covers the chin's middle
        K.ball("rivet", 0.024, (xx, -0.7, zz), IRON, (1, 0.7, 1), 8)
for i in range(11):  # along the middle crown band
    a = -0.15 + 2.6 * i / 10
    K.ball("rivet", 0.022, (0.0, 0.03 + 0.83 * math.sin(a), 0.3 + 0.81 * math.cos(a)), IRON, (1, 1, 1), 8)
for k in range(22):  # (v2) along the crown ring's seam
    a = 2 * math.pi * k / 22
    p = (0.635 * math.sin(a), 0.03 + 0.745 * math.cos(a), 0.6)
    if p[1] > -0.5:
        K.ball("rivet", 0.02, p, IRON, (1, 1, 1), 8)

# ------------------------------------------------------------------ lenses: smoked glass deep in thick bolted bezels
for s in (-1, 1):
    c = Vector((s * 0.24, -0.62, 0.33))
    K.cyl("lens", 0.1, 0.02, (c.x, -0.6, c.z), (math.pi / 2, 0, 0), LENS, 32)  # sunk ~0.08 behind the plate's face
    ring = [Vector((c.x + 0.13 * math.cos(a), -0.72, c.z + 0.13 * math.sin(a))) for a in np.linspace(0, 2 * math.pi, 33)]
    K.tube("bezel", ring, 0.035, IRON, res=4)
    for k in range(6):
        a = 2 * math.pi * k / 6 + 0.3
        K.bolt((c.x + 0.13 * math.cos(a), -0.755, c.z + 0.13 * math.sin(a)), (0, -1, 0), 0.022, IRON)


# ------------------------------------------------------------------ the intake drum with its radial-fin grille
DRUM_Z, DRUM_R = -0.14, 0.24


def drum(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    rr = np.hypot(x, z - DRUM_Z)
    d = np.maximum(rr - DRUM_R, np.abs(y + 0.8) - 0.17)  # from the plate (y -0.63) out to y -0.97
    d = smin(d, np.maximum(rr - DRUM_R - 0.035, np.abs(y + 0.93) - 0.035), 0.01)  # the bolted front rim
    d = smax(d, -np.maximum(rr - DRUM_R + 0.05, y + 0.905), 0.008)  # the grille's recess (in front of y -0.905)
    for k in range(3):  # banded ribs round the drum's side
        d = groove(d, y + 0.7 + 0.065 * k, -0.008, 0.008)
    return d


def grille(P):
    """12 radial fins and a hub standing in the drum's recess (worn lighter steel, so they read against the dark throat)."""
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    rr = np.hypot(x, z - DRUM_Z)
    fin = np.abs(np.sin(np.arctan2(z - DRUM_Z, x) * 6.0)) * rr - 0.016
    d = np.maximum(np.maximum(fin, rr - DRUM_R + 0.045), np.abs(y + 0.915) - 0.035)
    return np.minimum(d, np.maximum(rr - 0.06, np.abs(y + 0.92) - 0.035))


K.sdf_mesh("drum", drum, (-0.32, -1.02, -0.45), (0.32, -0.55, 0.17), 0.006, IRON)
K.sdf_mesh("grille", grille, (-0.22, -0.97, -0.36), (0.22, -0.86, 0.08), 0.004, GRILLE)
for k in range(10):
    a = 2 * math.pi * k / 10
    K.bolt((0.255 * math.cos(a), -0.965, DRUM_Z + 0.255 * math.sin(a)), (0, -1, 0), 0.02, IRON)
K.cyl("drum_soot", 0.17, 0.01, (0, -0.905, DRUM_Z), (math.pi / 2, 0, 0), DARK, 24)  # the dark throat behind the fins

# ------------------------------------------------------------------ pistons: iron cylinder below, bright rod above
for s in (-1, 1):
    A = Vector((s * 0.6, -0.52, -0.5)); D = Vector(PIST_DIR.tolist())
    M = A + D * 0.44; B = A + D * 0.86
    K.tube("piston_cyl", [A, M], 0.062, IRON, res=4)
    K.tube("piston_gland", [M - D * 0.01, M + D * 0.03], 0.075, IRON, res=4)
    K.tube("piston_rod", [M - D * 0.05, B - D * 0.02], 0.027, ROD, res=4)
    K.box("piston_clevis", (0.07, 0.09, 0.07), tuple(B), mat=ROD, bev=0.012)
    K.box("piston_mount", (0.1, 0.12, 0.08), tuple(A - D * 0.02), mat=IRON, bev=0.015)
    K.box("piston_bracket", (0.06, 0.16, 0.06), tuple(B + Vector((0, 0.06, 0.06))), mat=IRON, bev=0.012)  # bolted to the temple
    K.cyl("piston_pin", 0.022, 0.13, tuple(A), (0, math.pi / 2, 0), IRON, 12)

# ------------------------------------------------------------------ armoured hoses from the drum, under the ears, to the tank
for s in (-1, 1):
    ctrl = [(s * 0.2, -0.86, -0.3), (s * 0.42, -0.78, -0.55), (s * 0.66, -0.32, -0.62), (s * 0.74, 0.25, -0.4),
            (s * 0.42, 0.8, -0.22), (s * 0.21, 0.9, -0.24)]
    f = K.path_fn(K.smooth_path(ctrl, 60))
    K.loft("hose", f, lambda t: 0.05 + 0.008 * max(0.0, math.cos(t * 140.0)), 240, 14, mat=HOSE)
    for t in (0.0, 0.98):  # iron couplings at both ends
        p = f(t); q = f(min(t + 0.02, 1.0)) - f(max(t - 0.02, 0.0))
        K.tube("hose_cuff", [p - q.normalized() * 0.04, p + q.normalized() * 0.04], 0.064, IRON, res=4)


# ------------------------------------------------------------------ the pressure tank across the back of the head
def tank(P):
    """(v2) an upright riveted boiler (v1's tank lay across and read as a barbell), domed at both ends."""
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    d = sd_capsule(P, (0, TY, -0.3), (0, TY, 0.2), 0.21)
    for zz in (-0.18, 0.08):  # riveted seams round it
        d = groove(d, z - zz, -0.01, 0.01)
    return d


TY = 0.93
K.sdf_mesh("tank", tank, (-0.3, 0.66, -0.56), (0.3, 1.2, 0.46), 0.008, IRON)
for zz in (-0.18, 0.08):
    for k in range(14):
        a = 2 * math.pi * k / 14
        K.ball("rivet", 0.018, (0.215 * math.sin(a), TY + 0.215 * math.cos(a), zz), IRON, (1, 1, 1), 6)
for zz in (-0.33, 0.24):  # two straps round it, bolted to the head either side
    ring = [Vector((0.225 * math.sin(a), TY + 0.225 * math.cos(a), zz)) for a in np.linspace(0, 2 * math.pi, 33)]
    K.tube("tank_strap", ring, 0.028, IRON, res=2)
    for s in (-1, 1):
        K.tube("tank_strap", [Vector((s * 0.2, TY - 0.08, zz)), Vector((s * 0.36, TY - 0.3, zz + 0.02))], 0.028, IRON, res=2)
# the gauge on the boiler's back and the valve wheel on its dome
g = Vector((0.0, TY + 0.22, -0.05))
K.cyl("gauge_body", 0.1, 0.06, (g.x, g.y - 0.02, g.z), (math.pi / 2, 0, 0), BRASS, 32, bev=0.01)
K.cyl("gauge_face", 0.082, 0.01, (g.x, g.y + 0.012, g.z), (math.pi / 2, 0, 0), GLASS, 32)
K.box("gauge_needle", (0.012, 0.006, 0.07), (g.x + 0.018, g.y + 0.02, g.z + 0.018), (0, 0.6, 0), DARK, bev=0.0)
v = Vector((0.0, TY, 0.48))
K.cyl("valve_stem", 0.025, 0.12, (v.x, v.y, v.z - 0.04), mat=IRON)
wheel = [Vector((v.x + 0.1 * math.cos(a), v.y + 0.1 * math.sin(a), v.z + 0.03)) for a in np.linspace(0, 2 * math.pi, 25)]
K.tube("valve_wheel", wheel, 0.018, IRON, res=3)
for k in range(4):
    a = math.pi / 4 + k * math.pi / 2
    K.tube("valve_spoke", [Vector((v.x, v.y, v.z + 0.03)), Vector((v.x + 0.1 * math.cos(a), v.y + 0.1 * math.sin(a), v.z + 0.03))], 0.012, IRON, res=2)

if K.GAME:
    raise SystemExit(0)

K.stage(head=False)
K.shoot_views("iron_lung")
print("ok")

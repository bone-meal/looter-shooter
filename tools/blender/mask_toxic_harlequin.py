# Toxic Harlequin mask (loot mask 39, diary/DECISIONS_SKINS.md C39 "colourful mascot head dripping multicoloured toxic
# particles", plan in diary/MASK_PLANS_DROPS.md 39): a jester mascot head in harlequin diamonds leaking neon goo.
# FRONT = a round plush head in two-tone diamonds, a white face patch, big glossy black eyes, a painted wide closed
# smile, neon goo (pink, green, yellow: fxG_, each its own colour) leaking from the eyes and the smile's corners.
# SIDE = a three-point jester cap (one up and forward, two drooping to the sides) with brass bells, goo off the bells.
# BACK = the cap's points, a pleated ruff at the neck with goo pooled in its folds.
# Run: python3 tools/blender/mask_toxic_harlequin.py <out dir> [all | 34,front,side,back]   (env RES / SPP)
# Game build: python3 tools/blender/mask_bake.py toxic_harlequin
# Dependencies: tools/blender/mask_kit.py.
import os
import sys
import math
import random

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mask_kit as K  # noqa: E402
from mask_kit import np, sd_ellipsoid, sd_capsule, smin, smax, groove  # noqa: E402
from mathutils import Vector  # noqa: E402

GAME_FIT = {"scale": 0.13, "lift": 0.10, "back": -0.02}
SC = K.setup(391)
RNG = random.Random(39)
BAKE_ONLY = ("smile_paint", "pool", "stain", "stitch")  # the painted smile and the goo pools are baked onto what they lie on


def diamonds(name, c1, c2, scale=5.0):
    """Plush felt in harlequin diamonds: a 3D checker on object space turned 45 degrees about the front axis and
    stretched tall, fuzzy relief, darker in the creases."""
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    mp = N.new("ShaderNodeMapping")
    mp.inputs["Rotation"].default_value = (0.0, math.radians(45), 0.0)
    mp.inputs["Scale"].default_value = (1.0, 1.0, 0.62)
    L.new(tc.outputs["Object"], mp.inputs["Vector"])
    ck = N.new("ShaderNodeTexChecker"); ck.inputs["Scale"].default_value = scale
    ck.inputs["Color1"].default_value = (*c1, 1); ck.inputs["Color2"].default_value = (*c2, 1)
    L.new(mp.outputs["Vector"], ck.inputs["Vector"])
    c, ao = K._ao_mix(N, L, ck.outputs["Color"], (0.01, 0.01, 0.012), 0.07)
    L.new(c, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.92
    b.inputs["Sheen Weight"].default_value = 0.4
    fz = N.new("ShaderNodeTexNoise"); fz.inputs["Scale"].default_value = 150.0
    L.new(tc.outputs["Object"], fz.inputs["Vector"])
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.3; bump.inputs["Distance"].default_value = 0.002
    L.new(fz.outputs["Fac"], bump.inputs["Height"]); L.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


def felt(name, col):
    m = K.simple(name, col, 0.9)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    b.inputs["Sheen Weight"].default_value = 0.4
    c, ao = K._ao_mix(N, L, K._const(N, col), (col[0] * 0.3, col[1] * 0.3, col[2] * 0.3), 0.06)
    L.new(c, b.inputs["Base Color"])
    return m


HEAD_M = diamonds("harlequin_felt", (0.22, 0.04, 0.32), (0.02, 0.32, 0.3))
CAP_A = diamonds("cap_felt_a", (0.22, 0.04, 0.32), (0.02, 0.32, 0.3), 7.0)
CAP_B = felt("cap_felt_yellow", (0.62, 0.45, 0.03))
FACE = felt("face_white", (0.75, 0.73, 0.7))
RUFF = felt("ruff_white", (0.7, 0.68, 0.66))
EYE = K.simple("eye_gloss", (0.006, 0.006, 0.008), 0.05)
SPARK = K.simple("eye_highlight", (0.85, 0.85, 0.85), 0.2)
SMILE = K.simple("smile_paint", (0.4, 0.02, 0.06), 0.5)
BRASS = K.steel("bell_brass", (0.55, 0.4, 0.12), heat=0.0, rust=0.15, rough=0.3)
GOO = {"pink": K.glow("fxG_goo_pink", (1.0, 0.15, 0.7), 1.6, base=(0.7, 0.06, 0.45)),
       "green": K.glow("fxG_goo_green", (0.35, 1.0, 0.1), 1.6, base=(0.2, 0.6, 0.04)),
       "yellow": K.glow("fxG_goo_yellow", (1.0, 0.85, 0.05), 1.6, base=(0.7, 0.55, 0.02))}
for m in GOO.values():
    m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.08


# ------------------------------------------------------------------ the head, the face patch, the ruff
def head(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    d = sd_ellipsoid(P, (0, -0.02, 0.3), (0.92, 0.92, 0.9))  # a big round mascot head
    d = smin(d, sd_ellipsoid(P, (0, -0.55, -0.12), (0.58, 0.5, 0.42)), 0.2)  # full cheeks and chin
    for s in (-1, 1):
        d = smin(d, sd_ellipsoid(P, (s * 0.38, -0.72, -0.05), (0.26, 0.2, 0.2)), 0.1)  # round cheeks
    d = smin(d, sd_capsule(P, (0, 0.05, -0.3), (0, 0.08, -0.95), 0.54), 0.2)
    return smax(d, -(z + 0.97), 0.03)


hd = K.sdf_mesh("head", head, (-1.0, -1.2, -1.0), (1.0, 1.0, 1.25), 0.012, HEAD_M)


def face_patch(P):
    """A white face patch: a shell a hair proud of the head over an oval face area."""
    hdd = head(P)
    x, z = P[..., 0], P[..., 2]
    oval = (np.sqrt((x / 0.62) ** 2 + ((z - 0.12) / 0.68) ** 2) - 1.0) * 0.5
    d = np.maximum(np.maximum(hdd - 0.018, -hdd - 0.004), oval)
    return np.maximum(d, P[..., 1] + 0.45)


fp = K.sdf_mesh("face_patch", face_patch, (-0.7, -1.25, -0.65), (0.7, -0.4, 0.85), 0.007, FACE)


def ruff(P):
    """A pleated ruff round the neck: a thick ring with deep regular pleats, its outer edge wavy."""
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    th = np.arctan2(x, y - 0.06)
    r = np.sqrt(x ** 2 + (y - 0.06) ** 2)
    pleat = 0.5 + 0.5 * np.cos(th * 22.0)  # (v1) soft rounded pleats, two layers (v0's read as a cog)
    lower = np.maximum(np.abs(r - 0.66 - 0.04 * pleat) - 0.15, np.abs(z + 0.84 + 0.025 * np.cos(th * 22.0)) - 0.08) - 0.015
    pleat2 = 0.5 + 0.5 * np.cos(th * 22.0 + math.pi)
    upper = np.maximum(np.abs(r - 0.62 - 0.04 * pleat2) - 0.13, np.abs(z + 0.7 + 0.025 * np.cos(th * 22.0 + math.pi)) - 0.07) - 0.015
    return np.minimum(lower, upper)


K.sdf_mesh("ruff", ruff, (-0.9, -0.85, -0.97), (0.9, 0.95, -0.6), 0.008, RUFF)

# eyes: big glossy black domes with a highlight
EYES = [(s * 0.27, 0.3) for s in (-1, 1)]
for (ex, ez) in EYES:
    loc, n = K.ray_onto(fp, Vector((ex, -2.0, ez)), Vector((0, 1, 0)))
    if loc:
        o = K.ball("eye", 0.14, tuple(loc + n * 0.01), EYE, (1.0, 1.25, 0.45), 24)
        K.align(o, n)
        o.scale = (1.0, 1.25, 0.45)
        K.ball("eye_highlight", 0.03, tuple(loc + n * 0.06 + Vector((0.04, 0, 0.06))), SPARK, (1, 1, 0.5), 10)

# the painted smile: a wide closed curve with little upturned ends
sm = []
for t in np.linspace(-1, 1, 33):  # (v2) wider and crooked: the right end higher than the left
    x = 0.44 * t
    z = -0.22 + 0.17 * t ** 2 + 0.05 * max(0.0, abs(t) - 0.85) * 8 + 0.05 * t
    loc, n = K.ray_onto(fp, Vector((x, -2.0, z)), Vector((0, 1, 0)))
    if loc:
        sm.append(loc + n * 0.004)
if len(sm) > 6:
    K.tube("smile_paint", sm, 0.022, SMILE, res=3)
    for i in range(3, len(sm) - 3, 3):  # crude stitches across the smile
        T = (sm[i + 1] - sm[i - 1]).normalized()
        nrm = (sm[i] - Vector((0, 0, sm[i].z))).normalized()
        up = T.cross(nrm).normalized()
        K.tube("stitch", [sm[i] + up * 0.04, sm[i] + nrm * 0.01, sm[i] - up * 0.04], 0.007, K.simple("stitch_thread", (0.05, 0.04, 0.05), 0.8), res=2)


# ------------------------------------------------------------------ neon goo leaking from the eyes and the smile's corners
STAINS = []  # (x, z top, z bottom) of each goo run: the felt round it is stained


def drip(x, z, col, length, w, target=None):
    pts = []
    zz = z
    for i in range(int(length / 0.02)):
        xx = x + 0.008 * math.sin(i * 0.9 + x * 30)
        best = None
        for tgt in (target or (fp, hd)):
            loc, n = K.ray_onto(tgt, Vector((xx, -2.0, zz)), Vector((0, 1, 0)))
            if loc and (best is None or loc.y < best[0].y):
                best = (loc, n)
        if not best:
            break
        pts.append(best[0] + best[1] * 0.012)
        zz -= 0.02
    if len(pts) > 2:
        K.tube("goo", pts, w, GOO[col], res=4, taper=lambda t: 1.0 - 0.35 * t + 0.4 * max(0.0, t - 0.85) * 6)
        for k in range(1, len(pts) - 1, 4):  # (v2) blobs along the run
            K.ball("goo_drop", w * 1.4, tuple(pts[k]), GOO[col], (1, 0.7, 1.2), 10)
        STAINS.append((x, z, z - length))
        K.ball("goo_drop", w * 1.6, tuple(pts[-1] + Vector((0, 0, -0.01))), GOO[col], (1, 0.8, 1.3), 12)


for (ex, ez), cols in zip(EYES, (("pink", "green"), ("yellow", "pink"))):
    drip(ex - 0.04, ez - 0.2, cols[0], 0.44, 0.033)  # starting under the eye domes (the scene ray cast stops on them)
    drip(ex + 0.05, ez - 0.19, cols[1], 0.28, 0.025)
drip(-0.44, -0.2, "green", 0.42, 0.032)
drip(0.44, -0.08, "yellow", 0.4, 0.03)
drip(0.0, -0.24, "pink", 0.2, 0.022)
drip(-0.2, -0.17, "yellow", 0.25, 0.02)


# (v2) the felt stained a sickly yellow-green round every goo run (a thin layer over the face patch and head)
STAIN = K.simple("stain_felt", (0.2, 0.24, 0.04), 0.9)


def stain(P):
    x, z = P[..., 0], P[..., 2]
    d = 9.0
    for (sx, zt, zb) in STAINS:
        zz = np.clip(z, zb, zt)
        w = 0.06 + 0.03 * np.sin(z * 31.0 + sx * 17.0) + 0.02 * np.sin(z * 67.0)
        d = np.minimum(d, np.hypot(x - sx, z - zz) - w)
    outer = np.minimum(face_patch(P) - 0.006, np.maximum(head(P) - 0.006, -head(P) - 0.004))
    lay = np.maximum(outer, -np.minimum(face_patch(P), head(P)) - 0.003)
    return np.maximum(np.maximum(lay, d), P[..., 1] + 0.3)


K.sdf_mesh("stain", stain, (-0.75, -1.25, -0.75), (0.75, -0.3, 0.3), 0.005, STAIN)

# ------------------------------------------------------------------ the jester cap: a band and three floppy points with bells
band = []
for a in np.linspace(0, 2 * math.pi, 49):
    d_ = Vector((math.sin(a), -math.cos(a), 0.0))
    loc, n = K.ray_onto(hd, Vector((0, -0.02, 0.78 + 0.05 * math.cos(a))) + d_ * 3.0, -d_)
    if loc:
        band.append(loc + n * 0.03)
if len(band) > 10:
    K.loft("cap_band", K.path_fn(band), lambda t: 0.09, 96, 10, mat=CAP_B, profile=lambda th, t: (0.6, 1.0))


def cap_dome(P):
    """The cap's crown over the head, above the band."""
    d = sd_ellipsoid(P, (0, -0.02, 0.32), (0.97, 0.97, 0.95))
    return np.maximum(d, -(P[..., 2] - 0.78))


K.sdf_mesh("cap_dome", cap_dome, (-1.0, -1.0, 0.7), (1.0, 1.0, 1.3), 0.012, CAP_A)

BELLS = []
POINTS = [  # (control points, root radius, material)
    ([(0.0, -0.1, 1.15), (0.0, -0.35, 1.6), (0.0, -0.75, 1.72), (0.0, -1.0, 1.5)], 0.32, CAP_B),
    ([(0.5, 0.05, 1.05), (0.95, 0.1, 1.3), (1.35, 0.15, 1.15), (1.45, 0.2, 0.75)], 0.3, CAP_A),
    ([(-0.5, 0.05, 1.05), (-0.95, 0.1, 1.3), (-1.35, 0.15, 1.15), (-1.45, 0.2, 0.75)], 0.3, CAP_A),
]
for ctrl, r0, mat in POINTS:
    f = K.path_fn(K.smooth_path([Vector(c) for c in ctrl], 40))
    K.loft("cap_point", f, lambda t, r0=r0: r0 * (1.0 - 0.88 * t ** 0.9) + 0.02, 80, 20, mat=mat)
    tip = f(1.0)
    T = (f(1.0) - f(0.97)).normalized()
    bell_c = tip + T * 0.05 + Vector((0, 0, -0.06))
    K.ball("bell", 0.075, tuple(bell_c), BRASS, (1, 1, 1), 16)
    K.box("bell_slit", (0.1, 0.012, 0.016), tuple(bell_c + Vector((0, 0, -0.03))), (0, 0, 0), K.simple("slit", (0.01, 0.01, 0.01), 0.9), 0.004, 1)
    BELLS.append(bell_c)
for c, col in zip(BELLS, ("green", "pink", "yellow")):  # goo hanging off each bell
    pts = [c + Vector((0.01, -0.01, -0.07)), c + Vector((0.015, -0.01, -0.13)), c + Vector((0.01, -0.01, -0.18))]
    K.tube("goo", pts, 0.022, GOO[col], res=4, taper=lambda t: 1.0 - 0.3 * t)
    K.ball("goo_drop", 0.034, tuple(pts[-1] + Vector((0, 0, -0.015))), GOO[col], (1, 0.8, 1.3), 12)


# (v2) a puddle of goo on the cap's crown, off to the front-left of the centre point, with runs down to the band
DOME_C = Vector((0, -0.02, 0.32))
domes = [x for x in SC.objects if x.name.startswith("cap_dome")]


def on_dome(az, el, lift):
    d_ = Vector((math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el)))
    for tgt in domes:
        loc, n = K.ray_onto(tgt, DOME_C + d_ * 3.0, -d_)
        if loc:
            return loc + n * lift, n
    return None, None


pc, pn = on_dome(-0.55, 0.95, 0.0)
if pc:  # runs first: the puddle would block their rays
    for (daz, n_el) in ((-0.25, 0.45), (0.2, 0.42), (-0.5, 0.5)):
        pts = []
        for t in np.linspace(0, 1, 14):
            loc, _ = on_dome(-0.55 + daz * t, 0.95 - (0.95 - n_el) * t, 0.012)
            if loc:
                pts.append(loc)
        if len(pts) > 4:
            K.tube("goo", pts, 0.032, GOO["green"], res=4, taper=lambda t: 1.0 - 0.3 * t + 0.4 * max(0.0, t - 0.85) * 6)
            K.ball("goo_drop", 0.045, tuple(pts[-1]), GOO["green"], (1, 1, 1.2), 10)
    pud = K.ball("goo_puddle", 0.17, tuple(pc), GOO["green"], (1.25, 1.0, 0.28), 20)
    K.align(pud, pn)
    for k in range(7):  # lumps round the rim so it reads as spilt goo, not a flat disc
        a_ = k * 0.9 + 0.3
        rim = pud.matrix_world @ Vector((0.2 * math.cos(a_), 0.17 * math.sin(a_), 0.0))
        K.ball("goo_drop", 0.05 + 0.015 * (k % 3), tuple(rim), GOO["green"], (1, 1, 0.6), 10)


# goo pooled in the ruff's folds at the front and sides
for k, col in enumerate(("green", "pink", "yellow", "green", "pink")):
    a = -1.2 + 0.6 * k + math.pi  # round the front (y negative is the front: th measured from +y)
    p = Vector((0.6 * math.sin(a), 0.06 + 0.6 * math.cos(a), -0.68))
    K.ball("pool", 0.06, tuple(p), GOO[col], (1.6, 1.0, 0.35), 12)

if K.GAME:
    raise SystemExit(0)

K.stage(head=False)
K.shoot_views("toxic_harlequin")
print("ok")

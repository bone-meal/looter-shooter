# Ironsight mask (hero mask 44, diary/MASK_PLANS_DROPS.md 44: the model for the gun / shot / headshot / damage / knife
# achievement family; the full mask from "Ten Thousand Notches"): a marksman's riveted blued-steel upper-face plate
# (base 10, half-mask) over a dark knit balaclava. FRONT = the plate over brow, eyes, nose and cheekbones, cut in a hard
# line across the upper lip; a SCOPE over the right eye (blued tube, turrets, a glinting lens fxR_), a narrow slit for
# the left; a leather band of brass CARTRIDGES across the brow; tally NOTCHES filed into the left cheek; rivets round
# the edge. SIDE = the scope standing proud, a hinge at each temple, a leather strap. BACK = a bandolier of cartridges
# round the back of the head over the knit to the collar. Game: the lens glints, breath puffs from the knit's mouth.
# (Every mask hides the whole head in the game, so the half-mask's bare jaw is the balaclava's knit.)
# Run: python3 tools/blender/mask_ironsight.py <out dir> [all | 34,front,side,back]   (env RES / SPP)
# Game build: python3 tools/blender/mask_bake.py ironsight
# Dependencies: tools/blender/mask_kit.py.
import os
import sys
import math

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mask_kit as K  # noqa: E402
from mask_kit import np, sd_ellipsoid, sd_capsule, smin, smax, groove  # noqa: E402
from mathutils import Vector  # noqa: E402

GAME_FIT = {"scale": 0.13, "lift": 0.10, "back": -0.02}
SC = K.setup(441)
BAKE_ONLY = ("rivet", "notch")


def knit(name, col):
    """Dark wool knit: vertical ribs and a fuzzy grain."""
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    wv = N.new("ShaderNodeTexWave"); wv.wave_type = "BANDS"; wv.bands_direction = "X"
    wv.inputs["Scale"].default_value = 16.0; wv.inputs["Distortion"].default_value = 0.8
    L.new(tc.outputs["Object"], wv.inputs["Vector"])
    nz = N.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 160.0; nz.inputs["Detail"].default_value = 6
    L.new(tc.outputs["Object"], nz.inputs["Vector"])
    mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"
    L.new(nz.outputs["Fac"], mx.inputs[0]); mx.inputs[6].default_value = (*col, 1)
    mx.inputs[7].default_value = (col[0] * 1.5, col[1] * 1.5, col[2] * 1.5, 1)
    c, ao = K._ao_mix(N, L, mx.outputs[2], (0.005, 0.005, 0.006), 0.06)
    L.new(c, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.95
    b.inputs["Specular IOR Level"].default_value = 0.1
    add = N.new("ShaderNodeMath"); add.operation = "ADD"
    L.new(wv.outputs["Fac"], add.inputs[0]); L.new(nz.outputs["Fac"], add.inputs[1])
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 1.0; bump.inputs["Distance"].default_value = 0.02
    L.new(add.outputs[0], bump.inputs["Height"]); L.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


KNIT = knit("knit_wool", (0.075, 0.078, 0.07))  # (v1) lighter: v0 read as a smooth grey bulb
CAP_KNIT = knit("cap_wool", (0.16, 0.13, 0.08))
BLUED = K.steel("blued_steel", (0.24, 0.28, 0.34), heat=0.15, rust=0.12, rough=0.26)  # (v2) lighter worn steel: v1 read black
BRASS = K.steel("brass", (0.6, 0.43, 0.14), heat=0.0, rust=0.15, rough=0.28)
COPPER = K.steel("copper_tip", (0.55, 0.28, 0.14), heat=0.0, rust=0.1, rough=0.3)
LEATHER = K.simple("leather", (0.12, 0.07, 0.04), 0.6)
LENS = K.glow("fxR_scope_lens", (1.0, 0.85, 0.6), 2.0, base=(0.08, 0.12, 0.16))
DARK = K.simple("dark", (0.008, 0.008, 0.01), 0.9)

EYE_R = (-0.25, -0.8, 0.33)  # the wearer's right eye (-x), behind the scope
EYE_L = (0.25, -0.8, 0.33)


# ------------------------------------------------------------------ the knit balaclava (head, face and neck to the collar)
def face(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    d = sd_ellipsoid(P, (0, 0.03, 0.38), (0.64, 0.8, 0.8))
    d = smax(d, P @ np.array([0, -0.95, 0.28]) - 0.8, 0.14)  # a flatter face
    d = smin(d, sd_capsule(P, (0, 0.08, -0.1), (0, 0.1, -0.92), 0.5), 0.18)
    d = smin(d, sd_capsule(P, (0, -0.84, 0.32), (0, -0.92, 0.06), 0.065), 0.08)  # nose
    d = smin(d, sd_ellipsoid(P, (0, -0.56, -0.3), (0.26, 0.2, 0.2)), 0.2)  # chin, blended in (v0 stood out as a ball)
    return smax(d, -(z + 0.98), 0.03)


def balaclava(P):
    d = face(P)
    d = smax(d, -sd_ellipsoid(P, (0, -0.8, -0.18), (0.12, 0.12, 0.05)), 0.03)  # the mouth hole
    return d


def cap(P):
    """(v1) a wool watch cap over the balaclava with a thick rolled cuff, higher at the front (v0 was a bald egg)."""
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    f = face(P)
    zc = 0.84 - 0.22 * np.clip((y + 0.8) / 1.6, 0, 1)
    top = smax(np.abs(f - 0.03) - 0.03, zc - z, 0.02)
    cuff = smax(np.abs(f - 0.075) - 0.075, np.abs(z - zc + 0.02) - 0.085, 0.03)
    d = smin(top, cuff, 0.02)
    d = groove(d, np.where(z > zc + 0.1, np.abs(np.sin(np.arctan2(x, y - 0.03) * 14.0)) * 0.05, 9.0), 0.01, 0.004)  # ribs up the crown
    return d


K.sdf_mesh("cap", cap, (-0.85, -1.05, 0.3), (0.85, 1.05, 1.3), 0.01, CAP_KNIT)
head = K.sdf_mesh("balaclava", balaclava, (-0.8, -1.05, -1.0), (0.8, 1.0, 1.25), 0.012, KNIT)
K.ball("mouth_dark", 0.11, (0, -0.72, -0.18), DARK, (1.0, 0.5, 0.42), 14)


# ------------------------------------------------------------------ the steel plate
def edge_z(x):
    return -0.08 + 0.3 * (np.abs(x) / 0.6) ** 2  # the lower edge: across the upper lip, rising over the cheekbones


def plate(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    f = face(P)
    s = np.abs(f - 0.045) - 0.028
    s = smin(s, np.maximum(sd_ellipsoid(P, (0, -0.84, 0.5), (0.42, 0.12, 0.07)), -f - 0.02), 0.04)  # a heavy brow ridge
    reg = np.maximum(np.maximum(edge_z(x) - z, z - 0.86), np.maximum(np.abs(x) - 0.62, y + 0.12))
    s = smax(s, reg, 0.015)
    s = smax(s, -sd_ellipsoid(P, (EYE_L[0], -0.85, EYE_L[2]), (0.13, 0.3, 0.032)), 0.01)  # the left eye: a narrow slit
    s = smax(s, -sd_capsule(P, (EYE_R[0] + 0.06, -0.6, EYE_R[2]), (EYE_R[0] - 0.09, -1.1, EYE_R[2]), 0.075), 0.01)  # the scope's hole, along its tilt
    return s


pl = K.sdf_mesh("plate", plate, (-0.75, -1.05, -0.25), (0.75, 0.0, 0.95), 0.008, BLUED)

# tally notches filed into the left cheek plate: five groups of four with a slash
for g in range(4):
    x0 = 0.24 + 0.075 * g
    for k in range(4):
        x = x0 + 0.011 * k
        a, n = K.ray_onto(pl, Vector((x, -3.0, 0.16)), Vector((0, 1, 0)))
        b, _ = K.ray_onto(pl, Vector((x, -3.0, 0.07)), Vector((0, 1, 0)))
        if a and b:
            K.tube("notch", [a + n * 0.002, b + n * 0.002], 0.004, DARK, res=1)
    a, n = K.ray_onto(pl, Vector((x0 - 0.01, -3.0, 0.08)), Vector((0, 1, 0)))
    b, _ = K.ray_onto(pl, Vector((x0 + 0.045, -3.0, 0.15)), Vector((0, 1, 0)))
    if a and b:
        K.tube("notch", [a + n * 0.003, b + n * 0.003], 0.004, DARK, res=1)

# rivets round the plate's edge
for t in np.linspace(-0.58, 0.58, 15):
    loc, n = K.ray_onto(pl, Vector((t, -3.0, float(edge_z(t)) + 0.04)), Vector((0, 1, 0)))
    if loc:
        K.ball("rivet", 0.018, tuple(loc + n * 0.005), BRASS, (1, 1, 0.6), 8)

# ------------------------------------------------------------------ the scope over the right eye
ax = Vector((-0.3, -1, 0.04)).normalized()  # (v2) angled outward so it shows from the front (v1 was end-on)
c0 = Vector(EYE_R) + Vector((0, -0.02, 0))
# (v1) twice v0's size: v0's scope barely showed past the plate
K.loft("scope_eyepiece", lambda t: c0 + ax * (-0.02 + 0.18 * t), lambda t: 0.1 + 0.012 * math.sin(math.pi * t), 12, 28, mat=BLUED)
K.loft("scope_tube", lambda t: c0 + ax * (0.14 + 0.42 * t), lambda t: 0.068, 20, 24, mat=BLUED)
K.loft("scope_bell", lambda t: c0 + ax * (0.54 + 0.16 * t), lambda t: 0.075 + 0.06 * min(1.0, t * 2.0), 14, 28, mat=BLUED)
K.loft("scope_shade", lambda t: c0 + ax * (0.7 + 0.12 * t), lambda t: 0.135, 8, 28, mat=BLUED, cap=False)  # the sunshade
for t in (0.15, 0.54, 0.7):  # rings
    p = c0 + ax * t
    K.loft("scope_ring", lambda u, p=p: p + ax * (-0.012 + 0.024 * u), lambda u, t=t: 0.085 if t < 0.5 else 0.142, 3, 28, mat=BRASS)
mid = c0 + ax * 0.34
K.cyl("scope_turret", 0.045, 0.12, tuple(mid + Vector((0, 0, 0.1))), (0, 0, 0), BLUED, 16, 0.006)
K.cyl("scope_turret", 0.045, 0.12, tuple(mid + Vector((-0.1, 0, 0))), (0, math.pi / 2, 0), BLUED, 16, 0.006)
lens = K.ball("scope_lens", 0.125, tuple(c0 + ax * 0.69), LENS, (1, 1, 0.18), 20)
K.align(lens, ax)

# ------------------------------------------------------------------ the brow band of cartridges and the bandolier round the back
def band_path(z0, a0, a1, n=41, lift=0.02):
    pts = []
    for a in np.linspace(a0, a1, n):
        d_ = Vector((math.sin(a), -math.cos(a), 0.0))
        loc, nn = K.ray_onto(head if abs(a) > 1.2 else pl, Vector((0, 0.03, z0)) + d_ * 3.0, -d_)
        if loc is None:
            loc, nn = K.ray_onto(head, Vector((0, 0.03, z0)) + d_ * 3.0, -d_)
        if loc:
            pts.append((loc + nn * lift, nn))
    return pts


CART = []  # (base, up, normal) of each cartridge


def cartridges(pts, every, tilt):
    for k in range(0, len(pts), every):
        p, n = pts[k]
        up = (Vector((0, 0, 1)) - n * n.z).normalized()
        CART.append((p + n * 0.035 - up * 0.07, (up + n * tilt).normalized()))


front = band_path(0.66, -1.05, 1.05, 31, 0.02)
back = band_path(0.36, 1.25, 2 * math.pi - 1.25, 41, 0.02)
for pts in (front, back):
    if len(pts) > 4:
        K.loft("cart_band", K.path_fn([p for p, n in pts]), lambda t: 0.06, len(pts) * 3, 6, mat=LEATHER, profile=lambda th, t: (0.4, 1.0))
cartridges(front, 2, 0.15)
cartridges(back, 2, 0.1)
CB = np.array([c for c, u in CART]); CU = np.array([u for c, u in CART])


def carts(P):
    d = 9.0
    for c, u in zip(CB, CU):
        q = P - c
        h = q @ u
        r = np.linalg.norm(q - np.multiply.outer(h, u), axis=-1)
        case = np.maximum(r - 0.027, np.maximum(-h, h - 0.11))
        bullet = np.maximum(r - (0.022 - 0.012 * np.clip((h - 0.11) / 0.05, 0, 1) ** 2), np.maximum(0.105 - h, h - 0.165))
        d = np.minimum(d, np.minimum(case, bullet))
    return d


lo = CB.min(0) - 0.2; hi = CB.max(0) + 0.2
K.sdf_mesh("cartridges", carts, tuple(lo), tuple(hi), 0.006, BRASS)

# temple hinges and the leather strap from hinge to the bandolier
for s in (-1, 1):
    loc, n = K.ray_onto(pl, Vector((s * 3.0, -0.3, 0.42)), Vector((-s, 0, 0)))
    if loc:
        K.cyl("hinge", 0.045, 0.16, tuple(loc + n * 0.03), (0, 0, 0), BLUED, 16, 0.008)
        K.ball("rivet", 0.02, tuple(loc + n * 0.06 + Vector((0, 0, 0.07))), BRASS, (1, 1, 0.6), 8)
        K.ball("rivet", 0.02, tuple(loc + n * 0.06 - Vector((0, 0, 0.07))), BRASS, (1, 1, 0.6), 8)

print("LENS_AT", [round(-(c0 + ax * 0.7).x * 0.13, 4), round((c0 + ax * 0.7).z * 0.13 + 0.1, 4), round((c0 + ax * 0.7).y * 0.13 - 0.02, 4)])
print("BREATH_AT", [0.0, round(-0.18 * 0.13 + 0.1, 4), round(-0.86 * 0.13 - 0.02, 4)])

if K.GAME:
    raise SystemExit(0)

K.stage(head=False)
K.shoot_views("ironsight")
print("ok")

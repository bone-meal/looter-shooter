# Trophy Hunter mask (hero mask 45, diary/MASK_PLANS_DROPS.md 45: the model for the enemy-type / elite / boss / bestiary
# achievement family; the full mask from "Hunter of Giants"): a hunter's hood made from a great stag's head (base 8,
# animal). FRONT = the stag's long face over the wearer's (brow over the brow, the muzzle out over the nose and mouth),
# dark eye holes under the stag's own eyes, a dark wet nose, strings of claws, teeth and beads hanging from the brow
# (fxB_ charms, they sway). SIDE = huge branching ANTLERS (the silhouette), the muzzle, ears out behind the antlers.
# BACK = the hide falling as a hood to the collar, laced up the nape with a thong, a tuft of mane down the neck.
# Run: python3 tools/blender/mask_trophy_hunter.py <out dir> [all | 34,front,side,back]   (env RES / SPP)
# Game build: python3 tools/blender/mask_bake.py trophy_hunter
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
SC = K.setup(451)
RNG = random.Random(45)
BAKE_ONLY = ("thong",)


def stag_fur(name):
    """Short grey-brown deer fur: darker down the face's middle, a pale throat and chin, strands in the relief."""
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    geo = N.new("ShaderNodeNewGeometry")
    sep = N.new("ShaderNodeSeparateXYZ"); L.new(geo.outputs["Position"], sep.inputs[0])
    th0 = N.new("ShaderNodeMapRange"); th0.inputs["From Min"].default_value = -0.3; th0.inputs["From Max"].default_value = -0.5
    L.new(sep.outputs[2], th0.inputs["Value"])
    fr = N.new("ShaderNodeMapRange"); fr.inputs["From Min"].default_value = -0.25; fr.inputs["From Max"].default_value = -0.6
    L.new(sep.outputs[1], fr.inputs["Value"])
    th = N.new("ShaderNodeMath"); th.operation = "MULTIPLY"; L.new(th0.outputs["Result"], th.inputs[0]); L.new(fr.outputs["Result"], th.inputs[1])
    th.outputs[0].name = "Result"  # a pale throat patch in front only (v1: v0's pale band went round the neck like a bottle)
    nz = N.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 5.0
    L.new(tc.outputs["Object"], nz.inputs["Vector"])
    base = N.new("ShaderNodeMix"); base.data_type = "RGBA"
    L.new(nz.outputs["Fac"], base.inputs[0]); base.inputs[6].default_value = (0.15, 0.09, 0.045, 1); base.inputs[7].default_value = (0.21, 0.14, 0.075, 1)
    mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"
    L.new(th.outputs[0], mx.inputs[0]); L.new(base.outputs[2], mx.inputs[6]); mx.inputs[7].default_value = (0.55, 0.48, 0.38, 1)
    ax = N.new("ShaderNodeMath"); ax.operation = "ABSOLUTE"; L.new(sep.outputs[0], ax.inputs[0])
    md = N.new("ShaderNodeMapRange"); md.inputs["From Min"].default_value = 0.12; md.inputs["From Max"].default_value = 0.0
    md.inputs["To Max"].default_value = 0.6; L.new(ax.outputs[0], md.inputs["Value"])  # a dark stripe down the face's middle
    mx2 = N.new("ShaderNodeMix"); mx2.data_type = "RGBA"
    L.new(md.outputs["Result"], mx2.inputs[0]); L.new(mx.outputs[2], mx2.inputs[6]); mx2.inputs[7].default_value = (0.08, 0.05, 0.03, 1)
    w = N.new("ShaderNodeTexWave"); w.inputs["Scale"].default_value = 38.0; w.inputs["Distortion"].default_value = 10.0
    w.wave_type = "BANDS"; w.bands_direction = "Z"
    L.new(tc.outputs["Object"], w.inputs["Vector"])
    c, ao = K._ao_mix(N, L, mx2.outputs[2], (0.02, 0.012, 0.006), 0.07)
    L.new(c, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.85
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.9; bump.inputs["Distance"].default_value = 0.012  # (v2) shaggier
    L.new(w.outputs["Fac"], bump.inputs["Height"]); L.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


def antler_mat(name):
    """Antler: brown-grey bone with lengthwise grooves and pearling, pale polished tips (by world height)."""
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    geo = N.new("ShaderNodeNewGeometry")
    sep = N.new("ShaderNodeSeparateXYZ"); L.new(geo.outputs["Position"], sep.inputs[0])
    tip = N.new("ShaderNodeMapRange"); tip.inputs["From Min"].default_value = 1.6; tip.inputs["From Max"].default_value = 2.2
    L.new(sep.outputs[2], tip.inputs["Value"])
    mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"
    L.new(tip.outputs["Result"], mx.inputs[0]); mx.inputs[6].default_value = (0.3, 0.24, 0.17, 1); mx.inputs[7].default_value = (0.82, 0.78, 0.68, 1)
    c, ao = K._ao_mix(N, L, mx.outputs[2], (0.06, 0.04, 0.03), 0.05)
    L.new(c, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.55
    vo = N.new("ShaderNodeTexNoise"); vo.inputs["Scale"].default_value = 40.0; vo.inputs["Detail"].default_value = 6
    vo.inputs["Distortion"].default_value = 2.0
    L.new(tc.outputs["Object"], vo.inputs["Vector"])
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.8; bump.inputs["Distance"].default_value = 0.01
    L.new(vo.outputs["Fac"], bump.inputs["Height"]); L.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


FUR = stag_fur("stag_fur")
ANTLER = antler_mat("antler")
NOSE = K.simple("nose_leather", (0.012, 0.01, 0.01), 0.18)
EYE = K.simple("stag_eye", (0.02, 0.012, 0.008), 0.05)
DARK = K.simple("dark", (0.006, 0.005, 0.005), 0.9)
EAR_IN = K.simple("ear_inside", (0.3, 0.2, 0.16), 0.8)
CHARM = K.simple("fxB_charms", (0.72, 0.64, 0.48), 0.45)
THONG = K.simple("thong", (0.18, 0.1, 0.05), 0.7)


# ------------------------------------------------------------------ the stag's head as a hood
def muzzle_c(t):
    a = Vector((0, -0.66, 0.4)); b = Vector((0, -1.52, -0.16))
    return a.lerp(b, t) + Vector((0, 0, 0.05 * math.sin(math.pi * t)))


def stag(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    d = sd_ellipsoid(P, (0, 0.05, 0.45), (0.68, 0.82, 0.78))  # the skull over the wearer's head
    d = smin(d, sd_capsule(P, (0, 0.1, -0.1), (0, 0.12, -0.92), 0.52), 0.2)  # hide down the neck
    for k in range(8):  # the long muzzle, tapering
        t0, t1 = k / 8, (k + 1) / 8
        r = 0.25 * (1 - t0) ** 1.6 + 0.095  # (v2) sharper toward the nose (v0's fat muzzle read as a toy)
        a = muzzle_c(t0); b = muzzle_c(t1)
        d = smin(d, sd_capsule(P, tuple(a), tuple(b), r), 0.08)
    d = smax(d, np.where(y < -0.55, z - (0.75 - 0.55 * np.clip(-(y + 0.6), 0, 1)), -9.0), 0.12)  # the bridge slopes down to the nose
    for s in (-1, 1):
        d = smin(d, sd_ellipsoid(P, (s * 0.36, -0.68, 0.42), (0.16, 0.16, 0.14)), 0.1)  # brow bosses over the stag's eyes
        d = smax(d, -sd_ellipsoid(P, (s * 0.25, -0.86, 0.22), (0.1, 0.2, 0.06)), 0.03)  # the wearer's eye holes, under them
        d = smin(d, sd_ellipsoid(P, (s * 0.1, -1.46, -0.27), (0.07, 0.09, 0.05)), 0.05)  # lip
    d = smin(d, sd_ellipsoid(P, (0, -0.95, -0.3), (0.2, 0.42, 0.13)), 0.14)  # the lower jaw under the muzzle (v0's throat tube read as a pipe)
    for s in (-1, 1):
        d = smin(d, sd_ellipsoid(P, (s * 0.3, -0.62, 0.05), (0.2, 0.26, 0.22)), 0.16)  # cheeks
    d = groove(d, np.where(y < -1.25, np.abs(x) - 0.0, 9.0), 0.008, 0.01)  # the philtrum line
    d = groove(d, np.where((y < -0.9) & (z < -0.2), z + 0.31 + 0.15 * (x * x), 9.0), 0.01, 0.012)  # the mouth line
    # (v2) a shaggy neck ruff: long fur in clumps round the throat and down the neck
    th = np.arctan2(x, y - 0.1)
    rr = np.hypot(x, y - 0.1)
    wob = th * 7.0 + 1.3 * np.sin(th * 3.0) + z * 5.0  # irregular clumps (v2 first try: even pleats read as a basket)
    clump = 0.06 * np.abs(np.sin(wob)) ** 0.7 + 0.03 * np.sin(th * 17.0 - z * 9.0) + 0.02 * np.sin(th * 5.0 + 2.0)
    ruff = np.maximum(rr - (0.6 + clump * np.clip((-0.15 - z) / 0.25, 0, 1) + 0.07 * np.clip(-(z + 0.3), 0, 1)), np.abs(z + 0.52) - 0.34)
    d = smin(d, ruff, 0.15)
    return smax(d, -(z + 0.98), 0.03)


head = K.sdf_mesh("stag", stag, (-0.85, -1.6, -1.0), (0.85, 1.0, 1.3), 0.012, FUR)
NP = muzzle_c(1.0) + Vector((0, -0.04, 0.03))
K.ball("nose", 0.105, tuple(NP), NOSE, (1.15, 0.75, 0.75), 18)
for s in (-1, 1):  # (v2) nostrils
    K.ball("nostril", 0.032, tuple(NP + Vector((s * 0.055, -0.07, -0.01))), DARK, (0.8, 0.5, 1.2), 10)
for s in (-1, 1):
    K.ball("stag_eye", 0.075, (s * 0.43, -0.7, 0.42), EYE, (0.7, 1.0, 0.75), 16)
    K.ball("eye_dark", 0.08, (s * 0.25, -0.8, 0.22), DARK, (1.0, 0.6, 0.5), 12)


# ------------------------------------------------------------------ antlers: a main beam curving up, back and out, tines forward-up
def ptloft(name, pts, r0, r1, mat):
    f = K.path_fn(K.smooth_path([Vector(p) for p in pts], 40))
    K.loft(name, f, lambda t: r0 + (r1 - r0) * t ** 0.8, 40, 14, mat=mat)
    return f


for s in (-1, 1):
    base = Vector((s * 0.3, 0.02, 1.08))
    beam = [base, base + Vector((s * 0.22, 0.12, 0.35)), base + Vector((s * 0.5, 0.32, 0.75)), base + Vector((s * 0.66, 0.38, 1.12)),
            base + Vector((s * 0.66, 0.2, 1.42))]
    f = ptloft("antler", beam, 0.11, 0.035, ANTLER)  # (v2 game) thicker: thin tines were dropped from the game mesh
    K.ball("antler_burr", 0.1, tuple(base + Vector((0, 0, 0.02))), ANTLER, (1, 1, 0.55), 16)  # the burr at the base
    for t, dirn, ln in ((0.06, Vector((s * 0.15, -0.8, 0.35)), 0.38), (0.32, Vector((s * 0.1, -0.7, 0.65)), 0.4),
                        (0.55, Vector((s * 0.2, -0.5, 0.8)), 0.36), (0.78, Vector((s * 0.35, -0.3, 0.85)), 0.28)):
        a = f(t)
        d = dirn.normalized()
        pts = [a, a + d * ln * 0.5 + Vector((0, 0, 0.04)), a + d * ln]
        ptloft("antler", pts, 0.068, 0.026, ANTLER)

# ears: out to the sides behind the antlers, cupped
for s in (-1, 1):
    c = Vector((s * 0.64, 0.14, 0.82))
    f = K.path_fn([c, c + Vector((s * 0.24, 0.08, 0.1)), c + Vector((s * 0.5, 0.12, 0.1))])  # (v1) bigger deer ears
    K.loft("ear", f, lambda t: 0.18 * math.sin(math.pi * min(0.95, 0.15 + t * 0.85)), 24, 18, mat=FUR, profile=lambda th, t: (1.0, 0.4))
    K.loft("ear_in", lambda t, f=f: f(t) + Vector((0, -0.03, 0)), lambda t: 0.13 * math.sin(math.pi * min(0.95, 0.15 + t * 0.8)), 20, 14, mat=EAR_IN,
           profile=lambda th, t: (1.0, 0.25))

# ------------------------------------------------------------------ charms: strings of claws, teeth and beads hanging from the brow
# (v1) hung from both sides of the face, beside the muzzle (v0's from the brow fell inside the muzzle, unseen)
SPOTS = [(s, ang, zz) for s in (-1, 1) for (ang, zz) in ((0.55, 0.5), (0.75, 0.35), (0.95, 0.42), (1.15, 0.28))]
STRINGS = []  # (top, bottom, outward) of each string
for k, (s, ang, zz) in enumerate(SPOTS):
    d_ = Vector((s * math.sin(ang), -math.cos(ang), 0.0))
    loc, n = K.ray_onto(head, Vector((0, 0.05, zz)) + d_ * 3.0, -d_)
    if loc:
        top = loc + n * 0.02
        STRINGS.append((top, top + n * 0.06 + Vector((0, 0, -(0.32 + 0.1 * (k % 3)))), n))


def charm_string(P, top, bot, n):
    """(v2, game build) one solid piece per string: a thick cord, three beads and a claw, so the game mesh keeps it
    (thin separate cords and beads were dropped by the decimate)."""
    d = sd_capsule(P, tuple(top), tuple(bot), 0.016)
    for j in range(3):
        d = np.minimum(d, sd_ellipsoid(P, tuple(top.lerp(bot, 0.3 + 0.25 * j) + n * 0.01), (0.038, 0.038, 0.032)))
    tip = bot + n * 0.04 + Vector((0, 0, -0.16))
    d = smin(d, sd_capsule(P, tuple(bot), tuple(tip), 0.045) + 0.035 * np.clip((bot.z - P[..., 2]) / 0.16, 0, 1), 0.02)  # the claw, tapering
    return d


for k, (top, bot, n) in enumerate(STRINGS):
    lo = Vector((min(top.x, bot.x), min(top.y, bot.y), bot.z)) - Vector((0.12, 0.12, 0.25))
    hi = Vector((max(top.x, bot.x), max(top.y, bot.y), top.z)) + Vector((0.12, 0.12, 0.08))
    K.sdf_mesh("charm_%d" % k, lambda P, t=top, b=bot, n=n: charm_string(P, t, b, n), tuple(lo), tuple(hi), 0.006, CHARM)

# ------------------------------------------------------------------ the back: lacing thong up the nape, a mane tuft
for k in range(6):
    zz = -0.15 - 0.12 * k
    a, n1 = K.ray_onto(head, Vector((-0.08, 3.0, zz)), Vector((0, -1, 0)))
    b, n2 = K.ray_onto(head, Vector((0.08, 3.0, zz - 0.12)), Vector((0, -1, 0)))
    if a and b:
        K.tube("thong", [a + n1 * 0.01, b + n2 * 0.01], 0.014, THONG, res=2)
mane = []
for zz in np.linspace(0.9, -0.2, 12):
    loc, n = K.ray_onto(head, Vector((0, 3.0, zz)), Vector((0, -1, 0)))
    if loc:
        mane.append(loc + n * 0.02)
if len(mane) > 4:
    K.loft("mane", K.path_fn(mane), lambda t: 0.07 * (1 - 0.5 * t), 40, 10, mat=FUR, profile=lambda th, t: (0.6, 1.0 + 0.4 * abs(math.sin(t * 40))))

# (v2) a trophy cord down the back: tin tags and teeth threaded on a thong from the crown to the nape
cord = []
for zz in np.linspace(0.95, -0.35, 14):
    loc, n = K.ray_onto(head, Vector((0.12 * math.sin(zz * 3.0), 3.0, zz)), Vector((0, -1, 0)))
    if loc:
        cord.append((loc + n * 0.03, n))
if len(cord) > 4:
    K.tube("thong", [p for p, n in cord], 0.012, THONG, res=2)
    TIN = K.steel("tag_tin", (0.45, 0.43, 0.4), heat=0.0, rust=0.4, rough=0.45)
    for k, (p, n) in enumerate(cord[1::2]):
        if k % 2 == 0:
            o = K.box("trophy_tag", (0.09, 0.13, 0.03), tuple(p + n * 0.02), (0, 0, 0), TIN, 0.012, 2)
            K.align(o, n)
        else:
            K.loft("tooth", lambda t, p=p, n=n: p + n * 0.03 + Vector((0, 0, -0.13 * t)), lambda t: 0.035 * (1 - t) + 0.006, 10, 10, mat=CHARM)

if K.GAME:
    raise SystemExit(0)

K.stage(head=False)
K.shoot_views("trophy_hunter")
print("ok")

# Endless Shift mask (playtime mask 42, diary/DECISIONS_SKINS.md D42 "oversized but wearable mascot helmet; melted /
# dripping areas; steam from the top and melt zones; tired, heavy expression with dark lenses", plan in
# diary/MASK_PLANS_DROPS.md 42): a theme-park bunny mascot head at the end of a shift that never ends, melting in the heat.
# FRONT = an oversized pastel mint bunny head, heavy half-shut lids over dark lenses, bags under them, a flat tired
# mouth with one buck tooth; the lower face slumped, cheeks and jowls running down into glossy drips past the jaw.
# SIDE = one long ear standing but bent over at the tip, the other melted and drooping down the side of the head.
# BACK = a melt zone on the crown running down the back in drips, the costume's zip flap, a staff lanyard round the
# neck, a name badge pinned on the side of the head. Game: steam off the crown (mist), slow drips (sparks with drip), a slow sag.
# Kept apart from the Carnival Butcher, the Mascot of Ruin (fire, char), the Pale Visitor and the Toxic Harlequin:
# a TIRED face, SAGGING and MELTING like warm wax, long ears.
# Run: python3 tools/blender/mask_endless_shift.py <out dir> [all | 34,front,side,back]   (env RES / SPP)
# Game build: python3 tools/blender/mask_bake.py endless_shift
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
SC = K.setup(421)
RNG = random.Random(42)
BAKE_ONLY = ("melt_gloss", "zip")  # the glossy wax layer and the zip teeth are baked onto the head


def plush(name, col, rough=1.0, gloss=False):
    """Short plush fur, matted (clumped bump); `gloss` = the melted zones: smooth, wet, more saturated."""
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    nz = N.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 3.0; nz.inputs["Detail"].default_value = 5
    L.new(tc.outputs["Object"], nz.inputs["Vector"])
    mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"
    L.new(nz.outputs["Fac"], mx.inputs[0]); mx.inputs[6].default_value = (*col, 1)
    mx.inputs[7].default_value = (col[0] * 0.85, col[1] * 0.9, col[2] * 0.88, 1)
    c, ao = K._ao_mix(N, L, mx.outputs[2], (col[0] * 0.25, col[1] * 0.3, col[2] * 0.3), 0.08)
    L.new(c, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = rough
    if gloss:
        b.inputs["Coat Weight"].default_value = 0.8
        b.inputs["Coat Roughness"].default_value = 0.08
        return m
    b.inputs["Specular IOR Level"].default_value = 0.15
    fz = N.new("ShaderNodeTexNoise"); fz.inputs["Scale"].default_value = 120.0; fz.inputs["Detail"].default_value = 6
    fz.inputs["Distortion"].default_value = 3.0
    L.new(tc.outputs["Object"], fz.inputs["Vector"])
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.7; bump.inputs["Distance"].default_value = 0.008
    L.new(fz.outputs["Fac"], bump.inputs["Height"]); L.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


FUR = plush("mint_fur", (0.36, 0.6, 0.5))
MELT = plush("melt_wax", (0.22, 0.5, 0.4), rough=0.25, gloss=True)
PINK = plush("pink_fur", (0.75, 0.42, 0.45))
LENS = K.simple("dark_lens", (0.012, 0.014, 0.016), 0.08)
TOOTH = K.simple("tooth", (0.85, 0.83, 0.76), 0.4)
CARD = K.simple("badge_card", (0.85, 0.85, 0.82), 0.5)
CARD_RED = K.simple("badge_red", (0.6, 0.06, 0.05), 0.5)
CARD_PHOTO = K.simple("badge_photo", (0.3, 0.35, 0.4), 0.4)
STRAP = K.simple("lanyard", (0.08, 0.12, 0.35), 0.7)
ZIP = K.steel("zip", (0.35, 0.35, 0.37), heat=0.0, rust=0.1, rough=0.3)
EAR_IN = PINK


def sag(x, z):
    """How far the lower face has slumped: nothing above the eyes, most at the jowls, uneven across."""
    return 0.26 * np.clip((0.32 - z) / 0.85, 0, 1) ** 1.6 * (0.75 + 0.25 * np.sin(x * 6.0 + 0.7))


EYES = [(s, s * 0.31, -0.84, 0.47) for s in (-1, 1)]

# drips: (angle round the neck axis from the front, top z, length, radius); the front arc
DRIPS = [(-1.25, -0.2, 0.42, 0.06), (-0.85, -0.3, 0.55, 0.055), (-0.45, -0.36, 0.38, 0.05), (0.1, -0.38, 0.3, 0.045),
         (0.55, -0.33, 0.5, 0.06), (0.95, -0.28, 0.6, 0.065), (1.35, -0.18, 0.36, 0.05)]
# drips down the back of the crown: (x, top z, bottom z, radius)
BACK_DRIPS = [(-0.42, 1.05, 0.45, 0.05), (-0.15, 1.2, 0.3, 0.06), (0.12, 1.22, 0.55, 0.05), (0.38, 1.1, 0.2, 0.065), (0.6, 0.95, 0.5, 0.045)]


def back_y(x, z, off=0.0):
    """The head ellipsoid's back surface y at (x, z)."""
    v = 1.0 - (x / 0.92) ** 2 - ((z - 0.5) / 0.98) ** 2
    return 0.04 + 0.96 * math.sqrt(max(v, 0.0)) + off


def drips_sd(P):
    d = 9.0
    for (a, zt, ln, r) in DRIPS:
        R = 0.68
        px, py = R * math.sin(a), 0.1 - R * math.cos(a)
        top = (px, py, zt); bot = (px * 1.03, 0.1 + (py - 0.1) * 1.03, zt - ln)
        d = smin(d, sd_capsule(P, top, bot, r * 0.75), 0.04)
        d = smin(d, sd_ellipsoid(P, bot, (r * 1.15, r * 1.15, r * 1.5)), 0.04)
    for (x, zt, zb, r) in BACK_DRIPS:
        pts = [(x, back_y(x, z, -0.02), z) for z in np.linspace(zt, zb, 5)]
        for p, q in zip(pts[:-1], pts[1:]):
            d = smin(d, sd_capsule(P, p, q, r * 0.8), 0.03)
        d = smin(d, sd_ellipsoid(P, pts[-1], (r * 1.2, r, r * 1.5)), 0.03)
    return d


def head(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    zw = z + sag(x, z) * (y < 0.3)  # the face slumps (domain warp: features sit lower)
    W = np.stack([x, y, zw], -1)
    d = sd_ellipsoid(P, (0, 0.04, 0.5), (0.92, 0.96, 0.98))  # the big round head (v2 deeper front to back)
    d = smin(d, sd_ellipsoid(W, (0, -0.78, 0.06), (0.36, 0.27, 0.27)), 0.16)  # the muzzle
    for s in (-1, 1):
        d = smin(d, sd_ellipsoid(W, (s * 0.46, -0.58, 0.12), (0.26, 0.22, 0.24)), 0.14)  # cheeks
        d = smin(d, sd_ellipsoid(W, (s * 0.4, -0.3, -0.2), (0.42, 0.5, 0.42)), 0.24)  # jowls
    for s, ex, ey, ez in EYES:
        lid = sd_ellipsoid(P, (ex, ey - 0.03, ez + 0.01), (0.2, 0.14, 0.19))
        zl = ez - 0.0 - 0.09 * (s * x - abs(ex)) / 0.2  # the lid's edge droops toward the outside: tired
        d = smin(d, smax(lid, -(z - zl), 0.02), 0.04)  # heavy upper lids down over half the lens
        d = smin(d, sd_ellipsoid(P, (ex, ey - 0.02, ez - 0.2), (0.15, 0.07, 0.055)), 0.05)  # bags under the eyes
        d = smax(d, -sd_ellipsoid(P, (ex, ey - 0.06, ez - 0.02), (0.16, 0.1, 0.15)), 0.02)  # the lens socket
    th = np.arctan2(x, y - 0.1)
    d = smin(d, sd_capsule(P, (0, 0.1, -0.3), (0, 0.1, -0.9), 0.52 + 0.02 * np.sin(th * 6.0)), 0.35)  # the costume neck (v2 narrower, softer: v1 a box from the side)
    mouth = np.where((np.abs(x) < 0.24) & (y < -0.7), zw + 0.14 + 0.05 * (x / 0.24) ** 2, 9.0)  # a flat, slightly down mouth
    d = groove(d, mouth, 0.022, 0.016, 0.0)
    d = smin(d, drips_sd(P), 0.05)
    # the crown slumped flat and spreading where it melts
    d = smin(d, sd_ellipsoid(P, (0.05, 0.25, 1.28), (0.55, 0.5, 0.14)), 0.12)
    return smax(d, -(z + 0.97), 0.03)


head_o = K.sdf_mesh("head", head, (-1.05, -1.2, -1.0), (1.05, 1.05, 1.5), 0.012, FUR)


def melt_region(P):
    """< 0 where the fur has melted to wax: the slumped lower face and jowls, the crown, every drip."""
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    low = np.maximum(z - (-0.08 + 0.07 * np.sin(x * 9.0) + 0.04 * np.sin(x * 23.0)), y - 0.15)
    crown = (1.12 + 0.05 * np.sin(x * 8.0 + y * 3.0)) - z
    return np.minimum(np.minimum(low, crown), drips_sd(P) - 0.02)


def melt_layer(P):
    h = head(P)
    lay = np.maximum(h - 0.006, -h - 0.004)
    return np.maximum(lay, melt_region(P))


K.sdf_mesh("melt_gloss", melt_layer, (-1.05, -1.2, -1.0), (1.05, 1.05, 1.5), 0.008, MELT)

# the dark lenses under the lids
for s, ex, ey, ez in EYES:
    K.ball("lens", 0.15, (ex, ey - 0.02, ez - 0.02), LENS, (1.0, 0.45, 0.95), 20)

# nose and one buck tooth (placed on the slumped face)
def slumped(x, z0):
    z = z0
    for _ in range(20):
        z = z0 - float(sag(x, z))
    return z


K.ball("nose", 0.075, (0, -1.03, slumped(0, 0.13)), PINK, (1.2, 0.8, 0.8), 14)
zt = slumped(0.0, -0.17)
K.box("tooth", (0.12, 0.05, 0.13), (0.03, -0.99, zt), mat=TOOTH, bev=0.02)


# ------------------------------------------------------------------ the ears
def ear(name, pts, w, mat_out):
    f = K.path_fn(K.smooth_path([Vector(p) for p in pts], 40))
    K.loft(name, f, lambda t: w * (0.6 + 0.6 * math.sin(math.pi * min(t * 1.15, 1.0))) * (1.0 - 0.3 * t), 60, 20, mat=mat_out,
           profile=lambda th, t: (1.0, 0.36))
    return f


# the right ear (-x) stands up but is bent over at the tip
ear("ear", [(-0.34, 0.08, 1.15), (-0.38, 0.06, 1.6), (-0.42, 0.04, 1.95), (-0.5, -0.06, 2.15), (-0.66, -0.2, 2.1), (-0.78, -0.3, 1.95)], 0.25, FUR)  # (v2) wider: v1 read as a hook
ear("ear_inner", [(-0.34, -0.03, 1.3), (-0.38, -0.05, 1.6), (-0.42, -0.07, 1.92), (-0.5, -0.15, 2.08)], 0.13, PINK)
# the left ear (+x) melted: out from the crown and slumped down the side of the head, fused onto it like wax
# (v1's loft standing off the head read as a headphone cable)
side = []
for zz in np.linspace(1.1, 0.0, 9):
    loc, n = K.ray_onto(head_o, Vector((3.0, 0.12 + 0.05 * math.sin(zz * 5.0), zz)), Vector((-1, 0, 0)))
    if loc:
        side.append(loc + n * 0.02)
EAR_PTS = [Vector((0.32, 0.1, 1.2)), Vector((0.62, 0.12, 1.32))] + side
EAR_F = K.path_fn(K.smooth_path(EAR_PTS, 30))


def ear_melt(P):
    """(v2) the ear's root stands off the crown; below that it has spread over the head like wax: a thin layer where
    the old ear lay, wide and wavy-edged (v1's round chain read as a lump)."""
    root = smin(sd_capsule(P, tuple(EAR_PTS[0]), tuple(EAR_PTS[1]), 0.12), sd_capsule(P, tuple(EAR_PTS[1]), tuple(EAR_F(0.25)), 0.1), 0.05)
    d = 9.0
    pts = [EAR_F(t) for t in np.linspace(0.15, 1, 24)]
    for k, (p, q) in enumerate(zip(pts[:-1], pts[1:])):
        t = k / 23
        r = 0.2 * (1.0 - 0.35 * t) + 0.035 * math.sin(t * 13.0)
        d = smin(d, sd_capsule(P, tuple(p), tuple(q), r), 0.06)
    h = head(P)
    layer = np.maximum(d, h - 0.045 - 0.02 * np.clip(-d / 0.15, 0, 1))  # thicker along the ear's old middle
    layer = smin(layer, sd_ellipsoid(P, tuple(pts[-1] + Vector((0.03, 0, -0.12))), (0.08, 0.08, 0.14)), 0.05)  # a drip off its end
    return smin(root, layer, 0.06)


em = K.sdf_mesh("ear_melt", ear_melt, (0.15, -0.35, -0.3), (1.15, 0.55, 1.6), 0.01, MELT)

# ------------------------------------------------------------------ the zip flap down the back, the lanyard and badge
zip_pts = []
for zz in np.linspace(0.95, -0.85, 22):
    loc, n = K.ray_onto(head_o, Vector((0, 3.0, zz)), Vector((0, -1, 0)))
    if loc:
        zip_pts.append((loc, n))
if len(zip_pts) > 4:
    K.tube("zip_flap", [p + n * 0.012 for p, n in zip_pts], 0.035, FUR, res=3)
    for p, n in zip_pts[::1]:
        K.box("zip", (0.06, 0.02, 0.02), tuple(p + n * 0.04), (0, 0, 0), ZIP, 0.004, 1)
loc, n = K.ray_onto(head_o, Vector((-3.0, -0.15, -0.02)), Vector((1, 0, 0)))  # pinned on the side of the head (at the collar the jowls hid it); before the lanyard (it blocks rays)
if loc:
    c = loc + n * 0.04
    o = K.box("badge", (0.4, 0.28, 0.04), tuple(c), (0, 0, 0), CARD, 0.008, 1); K.align(o, n)
    o = K.box("badge_head", (0.36, 0.07, 0.045), tuple(c + Vector((0, 0, 0.09))), (0, 0, 0), CARD_RED, 0.006, 1); K.align(o, n)
    o = K.box("badge_photo", (0.1, 0.11, 0.045), tuple(c + Vector((0, 0.1, -0.03))), (0, 0, 0), CARD_PHOTO, 0.004, 1); K.align(o, n)

ring = []
for a in np.linspace(0, 2 * math.pi, 49):
    d_ = Vector((math.sin(a), -math.cos(a), 0.0))
    zz = -0.66 - 0.05 * max(0.0, math.cos(a))  # a little lower at the front
    loc, n = K.ray_onto(head_o, Vector((0, 0.1, zz)) + d_ * 3.0, -d_)
    if loc:
        ring.append(loc + n * 0.02)
if len(ring) > 10:
    K.loft("lanyard", K.path_fn(ring + ring[:1]), lambda t: 0.045, 96, 6, mat=STRAP, profile=lambda th, t: (1.0, 0.35))
print("STEAM_AT", [0.0, round(1.3 * 0.13 + 0.1, 4), round(0.25 * 0.13 - 0.02, 4)])
print("DRIP_AT", [[round(-0.68 * math.sin(a) * 1.03 * 0.13, 4), round((zt_ - ln) * 0.13 + 0.1, 4), round((0.1 - 0.68 * math.cos(a) * 1.03) * 0.13 - 0.02, 4)]
                  for (a, zt_, ln, r) in DRIPS[1::2]])

if K.GAME:
    raise SystemExit(0)

K.stage(head=False)
K.shoot_views("endless_shift")
print("ok")

# Doctor's Remorse mask (loot mask 35, diary/DECISIONS_SKINS.md C35 "clean white plague doctor base, no hat, red
# medical crosses", plan in diary/MASK_PLANS_DROPS.md 35): the plague doctor's mask kept spotless by a healer who could
# not save them.
# FRONT = a long smooth white beak with a stitched ridge seam, lavender sprigs in the vents at its root, red crosses
# (fxG_) on the beak's sides and the brow, round pale lenses in silver rims (the left one cracked), a black mourning
# ribbon tied round the beak's root. SIDE = the long profile, a white strap with a silver buckle round the brow, the
# cowl's welted seams. BACK = the white cowl to the collar, laced up the neck, a small red cross at the nape.
# Run: python3 tools/blender/mask_doctors_remorse.py <out dir> [all | 34,front,side,back]   (env RES / SPP)
# Game build: python3 tools/blender/mask_bake.py doctors_remorse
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
SC = K.setup(351)
RNG = random.Random(35)
BAKE_ONLY = ("cross",)  # the thin enamel crosses are baked onto the cowl and beak (thin plates would not survive the decimate)


def white_leather(name, col=(0.74, 0.72, 0.67)):
    """Clean white leather: a soft sheen, a faint pebbled grain, barely greyed in the seams."""
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    nz = N.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 5.0; nz.inputs["Detail"].default_value = 4
    L.new(tc.outputs["Object"], nz.inputs["Vector"])
    mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"
    L.new(nz.outputs["Fac"], mx.inputs[0]); mx.inputs[6].default_value = (*col, 1)
    mx.inputs[7].default_value = (col[0] * 0.94, col[1] * 0.93, col[2] * 0.9, 1)
    c, ao = K._ao_mix(N, L, mx.outputs[2], (0.4, 0.38, 0.35), 0.05)
    L.new(c, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.4
    vo = N.new("ShaderNodeTexVoronoi"); vo.inputs["Scale"].default_value = 90.0
    L.new(tc.outputs["Object"], vo.inputs["Vector"])
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.12; bump.inputs["Distance"].default_value = 0.002
    L.new(vo.outputs["Distance"], bump.inputs["Height"]); L.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


def cracked_glass(name):
    """Pale grey-blue glass with a starburst of cracks (voronoi edges) from one corner."""
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    v = N.new("ShaderNodeTexVoronoi"); v.feature = "DISTANCE_TO_EDGE"; v.inputs["Scale"].default_value = 30.0
    L.new(tc.outputs["Object"], v.inputs["Vector"])
    cr = N.new("ShaderNodeMapRange"); cr.inputs["From Min"].default_value = 0.0; cr.inputs["From Max"].default_value = 0.03
    cr.inputs["To Min"].default_value = 1.0; cr.inputs["To Max"].default_value = 0.0
    L.new(v.outputs["Distance"], cr.inputs["Value"])
    mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"
    L.new(cr.outputs["Result"], mx.inputs[0]); mx.inputs[6].default_value = (0.05, 0.065, 0.075, 1); mx.inputs[7].default_value = (0.6, 0.64, 0.66, 1)
    L.new(mx.outputs[2], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.05
    return m


LEATHER = white_leather("white_leather")
STRAP_M = white_leather("strap_leather", (0.66, 0.64, 0.6))
SILVER = K.steel("silver", (0.62, 0.62, 0.64), heat=0.0, rust=0.05, rough=0.18)
GLASS = K.simple("lens_glass", (0.05, 0.065, 0.075), 0.05)
GLASS_CRACK = cracked_glass("lens_glass_cracked")
CROSS = K.glow("fxG_cross", (1.0, 0.08, 0.06), 1.2, base=(0.55, 0.03, 0.03))
RIBBON = K.simple("ribbon_black", (0.012, 0.012, 0.014), 0.3)
THREAD = K.simple("thread", (0.55, 0.53, 0.5), 0.8)
STEM = K.simple("lavender_stem", (0.12, 0.14, 0.07), 0.8)
BUD = K.simple("lavender_bud", (0.28, 0.16, 0.42), 0.8)
DARK = K.simple("vent_dark", (0.01, 0.01, 0.01), 0.9)


# ------------------------------------------------------------------ the cowl
def cowl(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    d = sd_ellipsoid(P, (0, 0.03, 0.36), (0.72, 0.86, 0.82))
    d = smax(d, np.abs(x) - 0.66, 0.12)
    d = smax(d, P @ np.array([0, -0.95, 0.3]) - 0.84, 0.15)  # a flat face
    d = smin(d, sd_capsule(P, (0, 0.08, -0.1), (0, 0.1, -0.92), 0.52), 0.18)
    d = smax(d, -(z + 0.98), 0.03)
    for s in (-1, 1):  # welted seams over the head (raised ridges)
        sd = np.where(z > -0.3, np.abs(s * x - 0.3 + 0.05 * z) - 0.012, 9.0)
        d = smin(d, np.maximum(sd, d - 0.014), 0.008)
    d = groove(d, np.where(y > 0.0, x, 9.0), 0.008, 0.01)  # the lacing seam down the back
    return d


head = K.sdf_mesh("cowl", cowl, (-0.85, -1.0, -1.0), (0.85, 1.0, 1.25), 0.012, LEATHER)


def mantle(P):
    """(v2) a short white leather mantle over the neck down to the collar, flaring a little, with a stitched hem and a
    scalloped edge (v1 read as a bare bulb from the side and back)."""
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    th = np.arctan2(x, y)
    c = sd_capsule(P, (0, 0.08, -0.1), (0, 0.1, -0.92), 0.52)
    flare = 0.06 + 0.1 * np.clip(-(z + 0.3) / 0.65, 0, 1)
    d = smax(c - flare, np.abs(c - flare * 0.5) - flare * 0.5 - 0.025, 0.01)  # a layer standing off the neck
    top = -0.32 + 0.05 * np.cos(th)  # its top edge, higher at the back
    d = smax(d, z - top, 0.02)
    d = smax(d, -(z + 0.97), 0.02)
    d = smax(d, -y - 0.45 + 0.1 * np.clip(-(z + 0.5), 0, 1), 0.03)  # open under the beak, at the front
    return smin(d, np.maximum(np.abs(z - top + 0.02) - 0.02, c - flare - 0.02), 0.01)  # a rolled top edge


mantle_o = K.sdf_mesh("mantle", mantle, (-0.85, -0.7, -1.0), (0.85, 0.9, -0.15), 0.01, LEATHER)

# ------------------------------------------------------------------ the long beak
BASE = Vector((0, -0.8, 0.08))
TIP = Vector((0, -2.05, -0.5))


def beak_c(t):
    return BASE.lerp(TIP, t) + Vector((0, 0, 0.22 * math.sin(math.pi * t * 0.85)))  # arching then curving down


def beak_r(t):
    return 0.32 * (1 - t) ** 0.9 + 0.022


K.loft("beak", beak_c, beak_r, 80, 32, mat=LEATHER, profile=lambda th, t: (0.92, 1.0))
seam = []  # the stitched seam along the ridge
for k in range(46):
    t = 0.04 + 0.9 * k / 45
    c = beak_c(t)
    T = (beak_c(t + 0.01) - c).normalized()
    up = Vector((0, 0, 1)) - T * T.z
    up.normalize()
    seam.append((c + up * beak_r(t) * 1.0, up, T))
K.tube("beak_seam", [p + u * 0.006 for p, u, T in seam], 0.012, LEATHER, res=3)
for p, u, T in seam[1::2]:
    side = T.cross(u).normalized()
    K.tube("stitch", [p + side * 0.03 + u * 0.004, p + u * 0.02, p - side * 0.03 + u * 0.004], 0.006, THREAD, res=2)

# vents at the beak's root with dried lavender poking out
VENTS = []
for s in (-1, 1):
    c = beak_c(0.12)
    T = (beak_c(0.13) - c).normalized()
    side = T.cross(Vector((0, 0, 1))).normalized() * (-s)
    p = c + side * beak_r(0.12) * 0.86 + Vector((0, 0, 0.05))
    VENTS.append((p, side))
    o = K.ball("vent", 0.045, tuple(p), DARK, (1, 1, 0.55), 12)
    K.align(o, side)
    for k in range(6):  # sprigs: a stem with buds stacked along its top
        d = (side * 0.7 + Vector((0, -0.45 + 0.18 * k, 0.5 + 0.2 * RNG.random()))).normalized()
        ln = 0.28 + 0.07 * RNG.random()
        a = p + side * 0.01
        K.tube("lavender_stem", [a, a + d * ln * 0.5 + Vector((0, 0, 0.01)), a + d * ln], 0.009, STEM, res=2)
        for j in range(7):
            K.ball("lavender_bud", 0.026 - 0.002 * j, tuple(a + d * (ln * (0.55 + 0.08 * j))), BUD, (1, 1, 1.4), 6)


# ------------------------------------------------------------------ red crosses: brow, both sides of the beak, nape
def cross_at(loc, n, size):
    """A red cross plate on the surface: K.align points the box's +Z along the normal and keeps its +Y up."""
    for w, h in ((size, size * 0.34), (size * 0.34, size)):
        o = K.box("cross", (w, h, 0.014), tuple(loc + n * 0.005), (0, 0, 0), CROSS, 0.004, 1)
        K.align(o, n)


loc, n = K.ray_onto(head, Vector((0, -2.0, 0.84)), Vector((0, 1, 0)))
if loc:
    cross_at(loc, n, 0.26)
for s in (-1, 1):  # (v2) one on each temple
    loc, n = K.ray_onto(head, Vector((s * 2.0, -0.3, 0.3)), Vector((-s, 0, 0)))
    if loc:
        cross_at(loc, n, 0.2)
beak_o = [o for o in SC.objects if o.name.startswith("beak") and not o.name.startswith("beak_seam")][0]
for s in (-1, 1):
    c = beak_c(0.34)
    loc, n = K.ray_onto(beak_o, c + Vector((s * 1.0, 0, 0.05)), Vector((-s, 0, 0)))
    if loc:
        cross_at(loc, n, 0.17)
loc, n = K.ray_onto(head, Vector((0, 2.0, 0.45)), Vector((0, -1, 0)))
if loc:
    cross_at(loc, n, 0.22)
loc, n = K.ray_onto(mantle_o, Vector((0, 2.0, -0.62)), Vector((0, -1, 0)))
if loc:
    cross_at(loc, n, 0.24)  # (v2) a big red cross on the mantle's back

# ------------------------------------------------------------------ lenses in silver rims, the left (+x) one cracked
for s in (-1, 1):
    loc, n = K.ray_onto(head, Vector((s * 0.27, -2.0, 0.4)), Vector((0, 1, 0)))
    if not loc:
        continue
    nn = (n + Vector((s * 0.15, 0, 0))).normalized()
    K.loft("lens_cup", lambda u, a=loc: a + nn * (-0.03 + 0.1 * u), lambda u: 0.16, 6, 32, mat=LEATHER)
    K.loft("lens_rim", lambda u, a=loc: a + nn * (0.07 + 0.03 * u), lambda u: 0.175 - 0.01 * u, 4, 32, mat=SILVER)
    o = K.ball("lens_glass", 0.145, tuple(loc + nn * 0.085), GLASS_CRACK if s > 0 else GLASS, (1, 1, 0.3), 20)
    K.align(o, nn)

# ------------------------------------------------------------------ the brow strap with a silver buckle
band = []
for a in np.linspace(-2.45, 2.45, 49):
    d_ = Vector((math.sin(a), -math.cos(a), 0.0))
    loc, n = K.ray_onto(head, Vector((0, 0.03, 0.62)) + d_ * 3.0 + Vector((0, 0, 0.1 * math.cos(a))), -d_)
    if loc:
        band.append(loc + n * 0.014)
if len(band) > 10:
    K.loft("brow_strap", K.path_fn(band), lambda t: 0.07, 96, 8, mat=STRAP_M, profile=lambda th, t: (0.4, 1.0))
    mid = band[len(band) // 2]
    K.box("buckle", (0.11, 0.035, 0.1), tuple(mid + Vector((0, 0.02, 0))), (0, 0, 0), SILVER, 0.01, 1)

crown = []  # (v2) a second strap over the crown, brow to nape (v1 read as a bare bulb)
for a in np.linspace(-0.55, 2.6, 41):
    d_ = Vector((0.0, math.sin(a), math.cos(a)))
    loc, n = K.ray_onto(head, Vector((0, 0.03, 0.36)) + d_ * 3.0, -d_)
    if loc:
        crown.append(loc + n * 0.014)
if len(crown) > 10:
    K.loft("crown_strap", K.path_fn(crown), lambda t: 0.07, 80, 8, mat=STRAP_M, profile=lambda th, t: (1.0, 0.4))
    K.box("buckle", (0.1, 0.1, 0.035), tuple(crown[len(crown) // 2] + Vector((0, 0, 0.015))), (0, 0, 0), SILVER, 0.01, 1)


# ------------------------------------------------------------------ the mourning ribbon round the beak's root, a bow on top
ring = []
t0 = 0.06
c0 = beak_c(t0); T0 = (beak_c(t0 + 0.01) - c0).normalized()
B0 = T0.cross(Vector((0, 0, 1))).normalized(); U0 = B0.cross(T0).normalized()
for a in np.linspace(0, 2 * math.pi, 41):
    ring.append(c0 + (B0 * math.cos(a) * 0.92 + U0 * math.sin(a)) * (beak_r(t0) + 0.012))
K.loft("ribbon_band", K.path_fn(ring), lambda t: 0.08, 80, 8, mat=RIBBON, profile=lambda th, t: (1.0, 0.25))
top = c0 + U0 * (beak_r(t0) + 0.02)
for s in (-1, 1):  # two loops and two tails lying back over the cowl
    loop = [top, top + B0 * s * 0.13 + U0 * 0.12 - T0 * 0.03, top + B0 * s * 0.26 + U0 * 0.04, top + B0 * s * 0.13 - U0 * 0.01, top]
    K.loft("ribbon_loop", K.path_fn(K.smooth_path(loop, 20)), lambda t: 0.07, 30, 8, mat=RIBBON, profile=lambda th, t: (1.0, 0.3))
    tail = [top, top + B0 * s * 0.14 - U0 * 0.06 + T0 * 0.14, top + B0 * s * 0.24 - U0 * 0.3 + T0 * 0.24, top + B0 * s * 0.3 - U0 * 0.55 + T0 * 0.3]
    K.loft("ribbon_tail", K.path_fn(K.smooth_path(tail, 16)), lambda t: 0.085 * (1.0 - 0.15 * t), 20, 8, mat=RIBBON, profile=lambda th, t: (1.0, 0.3))
K.ball("ribbon_knot", 0.055, tuple(top + U0 * 0.01), RIBBON, (1.2, 1, 0.8), 10)

# ------------------------------------------------------------------ lacing up the back of the neck
for k in range(6):
    zz = -0.1 - 0.12 * k
    for s in (-1, 1):
        loc, n = K.ray_onto(head, Vector((s * 0.07, 2.0, zz)), Vector((0, -1, 0)))
        if loc:
            K.ball("eyelet", 0.018, tuple(loc + n * 0.005), SILVER, (1, 1, 1), 8)
    a = Vector((-0.07, 0.62, zz)); b = Vector((0.07, 0.62, zz - 0.12))
    K.tube("lace", [a + Vector((0, 0.03, 0)), b + Vector((0, 0.03, 0))], 0.01, STRAP_M, res=1)

if K.GAME:
    raise SystemExit(0)

K.stage(head=False)
K.shoot_views("doctors_remorse")
print("ok")

# Bone Collector mask (loot mask 38, diary/DECISIONS_SKINS.md C38 "full skull with extra bones wired onto it", plan in
# diary/MASK_PLANS_DROPS.md 38): a hunter's trophy skull, bleached clean, other creatures' bones wired on.
# FRONT = a clean bleached human skull, a predator's fanged lower jaw wired under its own like a beard, a fringe of
# finger bones hanging from a wire across the brow (fxB_ = the fringe the game twitches like a rattle), two small
# bird skulls wired at the temples. SIDE = a fan of curved ribs standing up from the crown, wired at the roots, wire
# wound round the cranium. BACK = the rib fan, a dark rag wrap round the neck to the collar bound with twine, a
# necklace of teeth and knuckle bones.
# Run: python3 tools/blender/mask_bone_collector.py <out dir> [all | 34,front,side,back]   (env RES / SPP)
# Game build: python3 tools/blender/mask_bake.py bone_collector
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
SC = K.setup(381)
RNG = random.Random(38)
BAKE_ONLY = ("wire", "twine")  # thin wire and twine wraps are baked onto what they bind


def bleached_bone(name, base=(0.62, 0.56, 0.44), dirt=(0.16, 0.12, 0.07)):
    """Sun-bleached bone: warm white, faint mottling, dirt packed in sutures and pits, porous relief."""
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    mot = N.new("ShaderNodeTexNoise"); mot.inputs["Scale"].default_value = 5.0; mot.inputs["Detail"].default_value = 8
    L.new(tc.outputs["Object"], mot.inputs["Vector"])
    mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"
    L.new(mot.outputs["Fac"], mx.inputs[0])
    mx.inputs[6].default_value = (*base, 1); mx.inputs[7].default_value = (base[0] * 0.8, base[1] * 0.76, base[2] * 0.66, 1)
    col, ao = K._ao_mix(N, L, mx.outputs[2], dirt, 0.07)
    L.new(col, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.7
    pores = N.new("ShaderNodeTexVoronoi"); pores.inputs["Scale"].default_value = 60.0
    L.new(tc.outputs["Object"], pores.inputs["Vector"])
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.35; bump.inputs["Distance"].default_value = 0.003
    L.new(pores.outputs["Distance"], bump.inputs["Height"]); L.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


def rag(name, col=(0.05, 0.04, 0.03)):
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    nz = N.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 6.0; nz.inputs["Detail"].default_value = 8
    L.new(tc.outputs["Object"], nz.inputs["Vector"])
    mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"
    L.new(nz.outputs["Fac"], mx.inputs[0]); mx.inputs[6].default_value = (*col, 1)
    mx.inputs[7].default_value = (col[0] * 2.0, col[1] * 1.9, col[2] * 1.7, 1)
    c, ao = K._ao_mix(N, L, mx.outputs[2], (0.008, 0.006, 0.004), 0.08)
    L.new(c, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.88
    wv = N.new("ShaderNodeTexWave"); wv.inputs["Scale"].default_value = 90.0
    L.new(tc.outputs["Object"], wv.inputs["Vector"])
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.3; bump.inputs["Distance"].default_value = 0.003
    L.new(wv.outputs["Fac"], bump.inputs["Height"]); L.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


BONE = bleached_bone("bone")
OLD_BONE = bleached_bone("trophy_bone", (0.5, 0.43, 0.3), (0.12, 0.08, 0.04))
FRINGE = bleached_bone("fxB_finger_bones", (0.55, 0.48, 0.35))
TOOTH = bleached_bone("tooth", (0.66, 0.6, 0.45), (0.2, 0.14, 0.06))
WIRE = K.steel("wire_rusty", (0.12, 0.07, 0.04), heat=0.0, rust=0.9, rough=0.7)
TWINE = K.simple("twine", (0.3, 0.24, 0.14), 0.9)
RAG = rag("rag")
CORD = K.simple("cord", (0.08, 0.05, 0.03), 0.8)
DARK = K.simple("cavity", (0.008, 0.006, 0.004), 0.95)


def teeth_arc(P, cy, cz, rx, ry, n, h):
    d = np.full(P.shape[:-1], 9.0)
    for i in range(n):
        a = -1.15 + 2.3 * i / (n - 1)
        c = np.array([rx * math.sin(a), cy - ry * math.cos(a), cz])
        w = 0.034 if abs(a) < 0.5 else 0.03
        d = smin(d, sd_ellipsoid(P, c, (w, 0.03, h * (0.9 + 0.2 * ((i * 37) % 5) / 5.0))), 0.006)
    return d


def skull(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    d = sd_ellipsoid(P, (0, 0.05, 0.35), (0.74, 0.9, 0.8))
    d = smax(d, y - 0.88, 0.2)
    d = smin(d, sd_capsule(P, (-0.38, -0.78, 0.44), (0.38, -0.78, 0.44), 0.055), 0.12)
    for s in (-1, 1):
        d = smax(d, -sd_ellipsoid(P, (s * 0.3, -0.92, 0.26), (0.17, 0.32, 0.15)), 0.04)
        d = smin(d, sd_capsule(P, (s * 0.42, -0.78, 0.12), (s * 0.62, -0.38, 0.16), 0.045), 0.06)
        d = smax(d, -sd_ellipsoid(P, (s * 0.72, -0.3, 0.36), (0.12, 0.32, 0.26)), 0.08)
    d = smin(d, sd_ellipsoid(P, (0, -0.74, -0.1), (0.3, 0.24, 0.16)), 0.1)
    for s in (-1, 1):
        d = smax(d, -sd_capsule(P, (s * 0.06, -1.05, -0.04), (s * 0.015, -1.05, 0.14), 0.045), 0.015)
    sag = np.where((z > 0.4) & (y > -0.45) & (np.abs(x) < 0.3), x + 0.03 * np.sin(y * 32.0) + 0.012 * np.sin(y * 77.0), 9.0)
    d = groove(d, sag, 0.01, 0.009, 0.0)
    cor = np.where((z > 0.3) & (np.abs(x) < 0.7), y + 0.2 - 0.25 * (np.abs(x) / 0.7) ** 2 + 0.02 * np.sin(x * 40.0), 9.0)
    d = groove(d, cor, 0.009, 0.008, 0.0)  # the coronal suture
    return smin(d, teeth_arc(P, -0.6, -0.29, 0.25, 0.23, 14, 0.05), 0.012)


head = K.sdf_mesh("skull", skull, (-0.85, -1.15, -0.5), (0.85, 1.0, 1.2), 0.011, BONE)


def mandible(P):
    body = smax(sd_ellipsoid(P, (0, -0.62, -0.4), (0.36, 0.34, 0.12)), -sd_ellipsoid(P, (0, -0.55, -0.34), (0.27, 0.27, 0.2)), 0.03)
    for s in (-1, 1):
        body = smin(body, sd_ellipsoid(P, (s * 0.31, -0.36, -0.22), (0.05, 0.12, 0.24)), 0.06)
    body = smin(body, sd_ellipsoid(P, (0, -0.88, -0.45), (0.09, 0.05, 0.05)), 0.04)
    return smin(body, teeth_arc(P, -0.58, -0.32, 0.24, 0.22, 12, 0.045), 0.01)


jaw = K.sdf_mesh("mandible", mandible, (-0.6, -1.1, -0.7), (0.6, -0.1, 0.05), 0.011, BONE)
for s in (-1, 1):
    K.ball("orbit_dark", 0.15, (s * 0.3, -0.66, 0.26), DARK, (1.0, 1.0, 0.85), 16)
K.ball("nose_dark", 0.08, (0.0, -0.9, 0.04), DARK, (1.0, 0.8, 1.2), 12)


# ------------------------------------------------------------------ the predator's jaw wired under the skull's own, like a beard
def beast_jaw(P):
    """A long canine lower jaw (a U of bone, narrowing to the chin) with two big fangs and a row of shearing teeth."""
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    zz = z + 0.62 - 0.25 * (y + 0.4)  # tilted: the front lower
    q = np.stack([x, y, zz], -1)
    d = 9.0
    for s in (-1, 1):  # the two rami meeting at the chin
        d = smin(d, sd_capsule(q, (s * 0.3, -0.25, 0.0), (s * 0.06, -1.15, 0.0), 0.06), 0.05)
        d = smin(d, sd_capsule(q, (s * 0.3, -0.25, 0.0), (s * 0.36, -0.12, 0.2), 0.05), 0.04)  # rising to the hinge
        d = smin(d, sd_capsule(q, (s * 0.09, -1.08, 0.04), (s * 0.11, -1.1, 0.24), 0.035 * 1.0), 0.02)  # the fang root
        for k in range(5):  # shearing teeth along each side
            t = 0.2 + 0.15 * k
            c = np.array([s * (0.3 - 0.24 * t), -0.25 - 0.9 * t, 0.07])
            d = smin(d, sd_ellipsoid(q, c, (0.022, 0.04, 0.05 - 0.004 * k)), 0.008)
    return d


bj = K.sdf_mesh("beast_jaw", beast_jaw, (-0.5, -1.4, -1.0), (0.5, 0.0, -0.1), 0.008, OLD_BONE)
for s in (-1, 1):  # fangs: long curved cones (lofts) standing up from the chin
    base = Vector((s * 0.105, -1.1, -0.58))  # the fang root's top (the jaw is tilted: z = zz - 0.62 + 0.25 (y + 0.4))
    K.loft("fang", lambda t, b=base, s=s: b + Vector((s * 0.01 * t, -0.04 * t * t, 0.22 * t)), lambda t: 0.035 * (1 - t) ** 0.9 + 0.003, 14, 12, mat=TOOTH)
# wire lashings from the beast jaw's hinges up to the skull's cheekbones
for s in (-1, 1):
    a = Vector((s * 0.36, -0.35, -0.52)); b = Vector((s * 0.6, -0.4, 0.12))
    for k in range(3):
        off = Vector((0, 0.025 * k, 0))
        K.tube("wire", [a + off, a.lerp(b, 0.5) + off + Vector((s * 0.06, 0, 0)), b + off], 0.008, WIRE, res=2)

# ------------------------------------------------------------------ a fan of ribs standing up from the crown
RIB_ROOT = Vector((0, 0.12, 1.08))
RIBS = []
for k in range(7):
    a = -0.75 + 1.5 * k / 6  # spread across, front to back is the curve
    side = Vector((math.sin(a), 0, 0))
    ln = 1.0 - 0.25 * abs(a)  # (v1) much bigger: v0's fan read as a small plume
    ctrl = [RIB_ROOT + Vector((math.sin(a) * 0.08, -0.1, -0.05)), RIB_ROOT + Vector((math.sin(a) * 0.4, 0.0, 0.5 * ln)),
            RIB_ROOT + Vector((math.sin(a) * 0.7, 0.4, 0.85 * ln)), RIB_ROOT + Vector((math.sin(a) * 0.82, 0.95, 0.85 * ln))]
    f = K.path_fn(K.smooth_path(ctrl, 30))
    RIBS.append(f)
    K.loft("rib", f, lambda t: 0.058 * (1.0 - 0.55 * t) + 0.008, 60, 12, mat=OLD_BONE, profile=lambda th, t: (1.0, 0.5))
for k in range(5):  # wire wound round the rib roots
    t = k / 4
    ring = [RIB_ROOT + Vector((0.3 * math.cos(a), 0.18 * math.sin(a), 0.02 + 0.06 * t)) for a in np.linspace(0, 2 * math.pi, 25)]
    K.tube("wire", ring, 0.009, WIRE, res=2)
K.ball("rib_knot", 0.08, tuple(RIB_ROOT + Vector((0, 0, 0.03))), WIRE, (2.6, 1.3, 0.7), 12)

# wire wound round the cranium at the brow and over to the rib fan
brow = []
for a in np.linspace(-2.6, 2.6, 49):
    d_ = Vector((math.sin(a), -math.cos(a), 0.0))
    loc, n = K.ray_onto(head, Vector((0, 0.05, 0.6)) + d_ * 3.0, -d_)
    if loc:
        brow.append(loc + n * 0.012)
if len(brow) > 6:
    for k in range(3):
        K.tube("wire", [p + Vector((0, 0, 0.022 * k)) for p in brow], 0.008, WIRE, res=2)

# ------------------------------------------------------------------ the finger-bone fringe hanging from a wire across the brow
FR = []
for a in np.linspace(-0.62, 0.62, 13):
    d_ = Vector((math.sin(a), -math.cos(a), 0.0))
    loc, n = K.ray_onto(head, Vector((0, 0.05, 0.52)) + d_ * 3.0, -d_)
    if loc:
        FR.append(loc + n * 0.05)
if len(FR) > 4:
    K.tube("fringe_wire", FR, 0.01, WIRE, res=3)
    for i, top in enumerate(FR):
        n_bones = 4 + (i % 2)  # (v2) longer strands hanging down over the orbits
        p = top + Vector((0, -0.01, -0.02))
        for j in range(n_bones):  # phalanges: knobbed little bones end to end, the last a pointed tip
            ln = 0.085 - 0.01 * j
            q = p + Vector((0.006 * math.sin(i * 1.7 + j), -0.008, -ln))
            K.loft("finger", lambda t, a=p, b=q: a.lerp(b, t), lambda t: 0.024 * (1.0 + 0.35 * (abs(t - 0.5) * 2) ** 3) * (0.6 if (j == n_bones - 1 and t > 0.6) else 1.0),
                   10, 10, mat=FRINGE)
            p = q + Vector((0, 0, -0.008))

# ------------------------------------------------------------------ bird skulls wired at the temples, beaks pointing back
def bird_skull(P, c, sgn):
    q = P - np.array(c)
    q = q / 1.8  # (v1) bigger: v0's read as dots
    A = 0.75  # (v2) beaks point forward and 43 degrees outward, so they show in profile from the front (v1's pointed back: round knobs)
    D = np.array([sgn * math.sin(A), -math.cos(A), 0.0]); E = np.array([math.cos(A), sgn * math.sin(A), 0.0])
    q = np.stack([q @ E, q @ D, q[..., 2]], -1)
    cr = sd_ellipsoid(q, (0, 0, 0), (0.085, 0.1, 0.08))
    beak = sd_capsule(q, (0, 0.06, -0.01), (0, 0.28, -0.04), 0.03)
    beak = beak + 0.02 * np.clip(((q[..., 1] - 0.06) / 0.22), 0, 1)  # tapering
    d = smin(cr, beak, 0.04)
    for s in (-1, 1):
        d = smax(d, -sd_ellipsoid(q, (s * 0.07, 0.01, 0.01), (0.04, 0.045, 0.04)), 0.01)  # big orbits
    return d * 1.8


for s in (-1, 1):
    c = (s * 0.84, -0.05, 0.52)
    K.sdf_mesh("bird_skull", lambda P, c=c, s=s: bird_skull(P, c, s), (c[0] - 0.25, c[1] - 0.6, c[2] - 0.25), (c[0] + 0.25, c[1] + 0.25, c[2] + 0.25), 0.007, OLD_BONE)
    K.ball("bird_orbit", 0.055, (c[0] + s * 0.11, c[1] - 0.02, c[2] + 0.02), DARK, (0.8, 1, 1), 8)
    K.tube("wire", [Vector(c) + Vector((-s * 0.06, 0.0, 0.05)), Vector((s * 0.68, -0.25, 0.6))], 0.008, WIRE, res=2)
    K.tube("wire", [Vector(c) + Vector((-s * 0.06, 0.05, -0.04)), Vector((s * 0.68, -0.15, 0.38))], 0.008, WIRE, res=2)


# ------------------------------------------------------------------ (v2) two long bones crossed and wired over the back of the skull
def long_bone(pts, r):
    """A long bone lying along the skull's curve (v2 first try ran a straight chord through the skull: only the knobs showed)."""
    f = K.path_fn(K.smooth_path(pts, 30))
    a = f(0.0); b = f(1.0)
    K.loft("long_bone", f, lambda t: r * (1.0 + 0.9 * max(0.0, abs(t - 0.5) * 2 - 0.75) * 4), 40, 14, mat=OLD_BONE)
    for e in (a, b):  # knobbed ends (two condyles)
        side = (b - a).normalized().cross(Vector((0, 1, 0))).normalized()
        for sg in (-1, 1):
            K.ball("long_bone", r * 1.25, tuple(e + side * sg * r * 0.8), OLD_BONE, (1, 1, 1), 12)


for (a, b) in (((-0.55, 0.8, 0.85), (0.5, 0.92, -0.05)), ((0.55, 0.8, 0.85), (-0.5, 0.92, -0.05))):
    pa = Vector(a); pb = Vector(b)
    pts = []
    for t in np.linspace(0, 1, 9):  # lie the bone on the skull's back
        p = pa.lerp(pb, t)
        d_ = (p - Vector((0, 0.05, 0.35))).normalized()
        loc, n = K.ray_onto(head, Vector((0, 0.05, 0.35)) + d_ * 3.0, -d_)
        if loc:
            pts.append(loc + n * 0.04)
    long_bone(pts, 0.045)
xc = Vector((0, 0.98, 0.42))
for k in range(4):  # wire binding the crossing to the skull
    a = k * math.pi / 4
    K.tube("wire", [xc + Vector((0.12 * math.cos(a), 0.02, 0.12 * math.sin(a))), xc + Vector((-0.12 * math.cos(a), 0.02, -0.12 * math.sin(a)))], 0.009, WIRE, res=2)


# ------------------------------------------------------------------ the rag wrap round the neck, twine, and a necklace
def neck(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    th = np.arctan2(x, y)
    c = sd_capsule(P, (0, 0.12, -0.25), (0, 0.14, -0.94), 0.5)
    wraps = 0.02 * np.abs(np.sin((z * 9.0 + th * 0.6) * math.pi / 2.0)) ** 0.5  # overlapping wound strips
    d = c - wraps
    return smax(d, -(z + 0.97), 0.02)


nk = K.sdf_mesh("rag_wrap", neck, (-0.7, -0.5, -1.0), (0.7, 0.75, -0.1), 0.011, RAG)
for zz in (-0.4, -0.8):
    ring = []
    for a in np.linspace(0, 2 * math.pi, 41):
        d_ = Vector((math.sin(a), math.cos(a), 0))
        loc, n = K.ray_onto(nk, Vector((0, 0.13, zz)) + d_ * 2.0, -d_)
        if loc:
            ring.append(loc + n * 0.006)
    if len(ring) > 10:
        for k in range(3):
            K.tube("twine", [p + Vector((0, 0, 0.016 * k)) for p in ring], 0.008, TWINE, res=2)
neck_ring = []
for a in np.linspace(-2.6, 2.6, 33):  # the necklace hanging at the front, lower in the middle
    d_ = Vector((math.sin(a), math.cos(a), 0))
    zz = -0.62 - 0.18 * (1.0 - abs(abs(a) - math.pi) / math.pi) ** 2
    loc, n = K.ray_onto(nk, Vector((0, 0.13, zz)) + d_ * 2.0, -d_)
    if loc:
        neck_ring.append((loc + n * 0.02, n))
if len(neck_ring) > 8:
    K.tube("cord", [p for p, n in neck_ring], 0.01, CORD, res=3)
    for i, (p, n) in enumerate(neck_ring[::2]):
        if i % 3 == 0:
            K.ball("knuckle", 0.03, tuple(p + n * 0.02), OLD_BONE, (1, 1, 1.3), 10)
        else:
            K.loft("tooth", lambda t, a=p, nn=n: a + nn * 0.01 + Vector((0, 0, -0.07 * t)) + nn * 0.02 * t, lambda t: 0.018 * (1 - t) + 0.002, 8, 8, mat=TOOTH)

if K.GAME:
    raise SystemExit(0)

K.stage(head=False)
K.shoot_views("bone_collector")
print("ok")

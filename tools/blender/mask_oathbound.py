# Oathbound mask (hero mask 48, diary/MASK_PLANS_DROPS.md 48: the model for the Aurelind boss / quest / skill / magic /
# crafting achievement family; the full mask from "The Pallid Crown"): a sworn knight's steel face set in a mail hood
# (base 9, featureless). FRONT = a smooth polished steel face (no features but a faint brow ridge and nose line; v2 calmer) with a
# gold border that glows softly (fxG_), a small heraldic shield on the brow. SIDE = a mail coif round the face to the
# collar (v2 a squarer crown, heavier folds), a padded arming band round the brow, a crest on top: a flat heraldic wyvern of our own standing on a twisted
# cloth torse. BACK = the mail, a tabard-cloth tail hanging at the nape.
# Run: python3 tools/blender/mask_oathbound.py <out dir> [all | 34,front,side,back]   (env RES / SPP)
# Game build: python3 tools/blender/mask_bake.py oathbound
# Dependencies: tools/blender/mask_kit.py.
import os
import sys
import math

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mask_kit as K  # noqa: E402
from mask_kit import np, sd_ellipsoid, sd_capsule, smin, smax, groove  # noqa: E402
from mathutils import Vector  # noqa: E402

GAME_FIT = {"scale": 0.13, "lift": 0.10, "back": -0.02}
SC = K.setup(481)
BAKE_ONLY = ("stitch",)


def mail(name):
    """Riveted mail: a dense field of small rings (voronoi cells as the ring bumps), steel grey, darker in the folds."""
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    vo = N.new("ShaderNodeTexVoronoi"); vo.inputs["Scale"].default_value = 55.0  # (v1) coarser: v0's rings did not show
    L.new(tc.outputs["Object"], vo.inputs["Vector"])
    ring = N.new("ShaderNodeMath"); ring.operation = "PINGPONG"; ring.inputs[1].default_value = 0.25
    L.new(vo.outputs["Distance"], ring.inputs[0])
    nz = N.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 3.0
    L.new(tc.outputs["Object"], nz.inputs["Vector"])
    mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"
    L.new(nz.outputs["Fac"], mx.inputs[0]); mx.inputs[6].default_value = (0.3, 0.3, 0.31, 1); mx.inputs[7].default_value = (0.17, 0.16, 0.15, 1)
    c, ao = K._ao_mix(N, L, mx.outputs[2], (0.03, 0.03, 0.03), 0.06)
    L.new(c, b.inputs["Base Color"])
    b.inputs["Metallic"].default_value = 1.0
    b.inputs["Roughness"].default_value = 0.5
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 1.0; bump.inputs["Distance"].default_value = 0.02
    L.new(ring.outputs[0], bump.inputs["Height"]); L.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


MAIL = mail("mail")
STEEL = K.steel("polished_steel", (0.72, 0.74, 0.78), heat=0.0, rust=0.03, rough=0.3)  # (v1) brushed: v0 mirrored the dark room black
BORDER = K.glow("fxG_border", (1.0, 0.8, 0.45), 1.2, base=(0.6, 0.42, 0.1))
GOLD = K.steel("gold", (0.65, 0.45, 0.12), heat=0.0, rust=0.0, rough=0.22)
BLUE = K.simple("region_blue", (0.05, 0.1, 0.32), 0.85)
WHITE = K.simple("region_white", (0.78, 0.76, 0.7), 0.85)
DARK = K.simple("dark", (0.006, 0.006, 0.007), 0.9)


# ------------------------------------------------------------------ the mail coif: head and neck, an opening for the face
def coif(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    th = np.arctan2(x, y - 0.1)
    # (v2) a squarer crown: a rounded-box head (superellipsoid) not an egg; v1 read as a bulb from the back
    q = np.abs((P - np.array((0, 0.06, 0.42))) / np.array((0.74, 0.86, 0.8)))
    d = ((q[..., 0] ** 3.2 + q[..., 1] ** 3.2 + q[..., 2] ** 3.2) ** (1 / 3.2) - 1.0) * 0.74
    flare = 0.26 * np.clip(-(z + 0.3) / 0.65, 0, 1) ** 1.2  # (v1) the mail spreads over the collar like a short cape (v0 a bulb)
    folds = 0.05 * np.sin(th * 7.0 + 0.6 * np.sin(th * 3.0)) * np.clip(-z - 0.1, 0, 1)  # (v2) heavier folds hanging to the collar
    d = smin(d, sd_capsule(P, (0, 0.1, -0.1), (0, 0.12, -0.92), 0.62) - flare - folds, 0.25)
    d = smax(d, -(z + 0.97), 0.03)
    # the face opening
    op = (np.sqrt((x / 0.5) ** 2 + ((z - 0.18) / 0.62) ** 2) - 1.0) * 0.5
    d = smax(d, -np.maximum(op, y + 0.2), 0.03)
    return d


co = K.sdf_mesh("coif", coif, (-0.95, -1.0, -1.0), (0.95, 1.05, 1.3), 0.011, MAIL)
K.ball("inside_dark", 0.55, (0, -0.1, 0.2), DARK, (0.9, 0.9, 1.1), 20)


# ------------------------------------------------------------------ the steel face
def face_s(P):
    return sd_ellipsoid(P, (0, -0.12, 0.2), (0.56, 0.8, 0.76))


def outline(P):
    x, z = P[..., 0], P[..., 2]
    w = 0.52 - 0.14 * np.clip(-(z - 0.0) / 0.55, 0, 1)
    return (np.sqrt((x / w) ** 2 + ((z - 0.18) / 0.66) ** 2) - 1.0) * 0.5


def face(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    f = face_s(P)
    d = np.abs(f + 0.02) - 0.03
    # (v2) calm: one soft brow ridge and a low nose line blended into the plate; v1's cheekbones, chin and bar nose read tribal
    d = smin(d, np.maximum(sd_ellipsoid(P, (0, -0.84, 0.42), (0.4, 0.1, 0.07)), -f - 0.04), 0.12)
    d = smin(d, np.maximum(sd_capsule(P, (0, -0.88, 0.36), (0, -0.93, 0.06), 0.035), -f - 0.04), 0.12)
    d = smax(d, outline(P), 0.01)
    return smax(d, y + 0.1, 0.01)


fo = K.sdf_mesh("face", face, (-0.65, -1.05, -0.6), (0.65, 0.0, 1.0), 0.007, STEEL)


def border(P):
    f = face_s(P)
    return np.maximum(np.abs(outline(P) + 0.01) - 0.012, np.maximum(np.abs(f - 0.0) - 0.045, P[..., 1] + 0.1))


K.sdf_mesh("border", border, (-0.65, -1.05, -0.6), (0.65, 0.0, 1.0), 0.006, BORDER)

# a small heraldic shield on the brow: blue field, a gold chevron
loc, n = K.ray_onto(fo, Vector((0, -3.0, 0.66)), Vector((0, 1, 0)))
if loc:
    C = np.array(loc + n * 0.02); NN = np.array(n)
    up = (Vector((0, 0, 1)) - n * n.z).normalized(); UP = np.array(up); RT = np.array(n.cross(up).normalized())

    def shield(P):
        q = P - C
        u = q @ RT; v = q @ UP; w = q @ NN
        outer = np.maximum(np.maximum(v - 0.1, np.abs(u) - 0.085), np.where(v < -0.02, np.abs(u) * 1.25 - (v + 0.14), -9.0))
        return np.maximum(outer, np.abs(w) - 0.016)

    def chevron(P):
        q = P - C
        u = q @ RT; v = q @ UP; w = q @ NN
        ch = np.abs(v + 0.02 - (0.06 - np.abs(u) * 0.9)) - 0.016
        outer = np.maximum(np.maximum(v - 0.1, np.abs(u) - 0.085), np.where(v < -0.02, np.abs(u) * 1.25 - (v + 0.14), -9.0))
        return np.maximum(np.maximum(ch, outer + 0.012), np.abs(w - 0.012) - 0.012)

    lo = tuple(C - 0.2); hi = tuple(C + 0.2)
    K.sdf_mesh("shield", shield, lo, hi, 0.004, BLUE)
    K.sdf_mesh("chevron", chevron, lo, hi, 0.004, GOLD)

# ------------------------------------------------------------------ the padded arming band round the brow, over the mail
ring = []
for a in np.linspace(-math.pi, math.pi, 73):
    d_ = Vector((math.sin(a), -math.cos(a), 0.0))
    zz = 0.86 - 0.22 * (1 - math.cos(a)) / 2
    loc, n = K.ray_onto(co, Vector((0, 0.06, zz)) + d_ * 3.0, -d_)
    if loc:
        ring.append(loc + n * 0.035)
if len(ring) > 20:
    K.loft("band", K.path_fn(ring + ring[:1]), lambda t: 0.07, 146, 10, mat=BLUE, profile=lambda th, t: (0.55, 1.0))
    for k in range(0, len(ring), 3):  # gold stitch studs along it
        K.ball("stitch", 0.016, tuple(ring[k] + (ring[k] - Vector((0, 0.06, ring[k].z))).normalized() * 0.04), GOLD, (1, 1, 1), 6)


# ------------------------------------------------------------------ the crest: a twisted torse and a flat wyvern of our own
def torse(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    r = np.hypot(x / 0.3, (y - 0.1) / 0.32)
    tube = np.hypot((r - 1.0) * 0.3, z - 1.2) - 0.06
    return tube


def torse_blue(P):
    th = np.arctan2(P[..., 0], P[..., 1] - 0.1)
    return np.maximum(torse(P), np.sin(th * 6.0 + P[..., 2] * 30.0))


def torse_white(P):
    th = np.arctan2(P[..., 0], P[..., 1] - 0.1)
    return np.maximum(torse(P), -np.sin(th * 6.0 + P[..., 2] * 30.0))


K.sdf_mesh("torse", torse_blue, (-0.45, -0.35, 1.05), (0.45, 0.55, 1.35), 0.006, BLUE)
K.sdf_mesh("torse", torse_white, (-0.45, -0.35, 1.05), (0.45, 0.55, 1.35), 0.006, WHITE)


def cap2(yy, zz, a, b, r):
    ay, az = a; by, bz = b
    py, pz = yy - ay, zz - az
    dy, dz = by - ay, bz - az
    t = np.clip((py * dy + pz * dz) / (dy * dy + dz * dz), 0, 1)
    return np.hypot(py - dy * t, pz - dz * t) - r


def wyvern(P):
    """A flat heraldic wyvern in profile (y forward-back, z up), facing forward (-y), wings raised."""
    x, yy, zz = P[..., 0], P[..., 1], P[..., 2]
    yy = 0.1 + (yy - 0.1) / 1.3; zz = 1.22 + (zz - 1.22) / 1.3  # (v1) 1.3x
    d = cap2(yy, zz, (0.25, 1.28), (0.0, 1.36), 0.075)  # body
    d = np.minimum(d, cap2(yy, zz, (0.0, 1.36), (-0.12, 1.52), 0.055))  # neck
    d = np.minimum(d, cap2(yy, zz, (-0.12, 1.52), (-0.2, 1.62), 0.045))
    d = np.minimum(d, np.hypot((yy + 0.24) / 1.3, zz - 1.63) - 0.045)  # head with a snout
    d = np.minimum(d, cap2(yy, zz, (-0.24, 1.63), (-0.34, 1.6), 0.025))
    d = np.minimum(d, cap2(yy, zz, (-0.2, 1.67), (-0.14, 1.74), 0.014))  # horn
    d = np.minimum(d, cap2(yy, zz, (0.25, 1.28), (0.42, 1.33), 0.045))  # tail, curling up
    d = np.minimum(d, cap2(yy, zz, (0.42, 1.33), (0.5, 1.45), 0.032))
    d = np.minimum(d, cap2(yy, zz, (0.5, 1.45), (0.44, 1.52), 0.022))
    d = np.minimum(d, cap2(yy, zz, (0.08, 1.3), (0.06, 1.22), 0.03))  # legs on the torse
    d = np.minimum(d, cap2(yy, zz, (0.2, 1.28), (0.22, 1.22), 0.03))
    # the wing: a fan from the shoulder up and back with a scalloped edge
    wy, wz = yy - 0.02, zz - 1.42
    ang = np.arctan2(wy, wz)
    rad = np.hypot(wy, wz)
    edge = 0.36 + 0.035 * np.cos(ang * 22.0)
    wing = np.maximum(rad - edge, np.maximum(-ang - 0.15, ang - 1.35))
    d = np.minimum(d, wing)
    return np.maximum(d * 1.3, np.abs(x) - 0.04)


K.sdf_mesh("wyvern", wyvern, (-0.1, -0.55, 1.1), (0.1, 0.85, 2.05), 0.006, GOLD)

# ------------------------------------------------------------------ a tabard-cloth tail hanging at the nape
def tabard(P, edge=0.0):
    """(v1) laid on the mail down the back (v0's loft stood out sideways)."""
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    c = coif(P)
    d = np.maximum(np.abs(c - 0.03) - (0.02 - edge * 0.2), np.abs(x) - (0.2 + 0.03 * np.clip(-(z + 0.3), 0, 1) + edge))  # the gold edge: wider, a little thinner (the blue lies on it)
    d = np.maximum(d, np.maximum(z + 0.2, -0.97 - z))
    return np.maximum(d, -y + 0.2)


K.sdf_mesh("tabard_edge", lambda P: np.maximum(tabard(P, 0.025), -tabard(P)), (-0.4, 0.1, -1.0), (0.4, 1.2, 0.0), 0.007, GOLD)
K.sdf_mesh("tabard", tabard, (-0.4, 0.1, -1.0), (0.4, 1.2, 0.0), 0.007, BLUE)

if K.GAME:
    raise SystemExit(0)

K.stage(head=False)
K.shoot_views("oathbound")
print("ok")

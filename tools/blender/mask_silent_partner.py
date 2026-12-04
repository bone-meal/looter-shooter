# Silent Partner mask (loot mask 40, diary/DECISIONS_SKINS.md C40 "half-mask that looks almost like a normal face until
# it turns", plan in diary/MASK_PLANS_DROPS.md 40): from the front an ordinary man's face; behind, a second face watching.
# FRONT = a lifelike calm face in skin-tone silicone (brows, eyelids round dark eye holes, a real nose, a faint smile),
# the upper face one piece and the jaw a second piece hung just below it (base 10's covered upper face and separate
# jaw; the thin seam at the mouth line is the first clue). SIDE = the face is only a front shell, its edge cut clean in
# front of the ears over a matte black cap, held by two thin straps. BACK = a second face set into the back of the cap
# in pale porcelain, eyes open with a faint light (fxR_: the game blinks them), mouth sewn shut with fine wire.
# Run: python3 tools/blender/mask_silent_partner.py <out dir> [all | 34,front,side,back]   (env RES / SPP)
# Game build: python3 tools/blender/mask_bake.py silent_partner
# Dependencies: tools/blender/mask_kit.py.
import os
import sys
import math

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mask_kit as K  # noqa: E402
from mask_kit import np, sd_ellipsoid, sd_capsule, smin, smax, groove  # noqa: E402
from mathutils import Vector  # noqa: E402

GAME_FIT = {"scale": 0.13, "lift": 0.10, "back": -0.02}
SC = K.setup(401)
BAKE_ONLY = ("stitch", "brow_hair")  # fine wire stitches and brow hairs are baked onto the faces


def skin(name, col=(0.6, 0.43, 0.34)):
    """Silicone skin: warm, subsurface, a faint sheen, fine pores, a little redness on the cheeks and nose."""
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    nz = N.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 4.0; nz.inputs["Detail"].default_value = 5
    L.new(tc.outputs["Object"], nz.inputs["Vector"])
    mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"
    L.new(nz.outputs["Fac"], mx.inputs[0]); mx.inputs[6].default_value = (*col, 1)
    mx.inputs[7].default_value = (col[0] * 1.06, col[1] * 0.9, col[2] * 0.86, 1)
    # (v2) stubble shading over the jaw, chin and upper lip: a grey-blue speckle fading in below the nose
    geo = N.new("ShaderNodeNewGeometry")  # world position: sdf_mesh objects have their origins at their bounds' centres
    sep = N.new("ShaderNodeSeparateXYZ"); L.new(geo.outputs["Position"], sep.inputs["Vector"])
    zr = N.new("ShaderNodeMapRange"); zr.inputs["From Min"].default_value = -0.04; zr.inputs["From Max"].default_value = -0.24
    zr.inputs["To Min"].default_value = 0.0; zr.inputs["To Max"].default_value = 0.8
    L.new(sep.outputs["Z"], zr.inputs["Value"])
    sp = N.new("ShaderNodeTexNoise"); sp.inputs["Scale"].default_value = 120.0
    L.new(geo.outputs["Position"], sp.inputs["Vector"])
    spc = N.new("ShaderNodeMapRange"); spc.inputs["From Min"].default_value = 0.42; spc.inputs["From Max"].default_value = 0.62
    spc.inputs["To Min"].default_value = 0.55; spc.inputs["To Max"].default_value = 1.0  # a solid shadow with coarse speckle in it
    L.new(sp.outputs["Fac"], spc.inputs["Value"])
    spm = N.new("ShaderNodeMath"); spm.operation = "MULTIPLY"
    L.new(zr.outputs["Result"], spm.inputs[0]); L.new(spc.outputs["Result"], spm.inputs[1])
    stb = N.new("ShaderNodeMix"); stb.data_type = "RGBA"
    L.new(spm.outputs[0], stb.inputs[0]); L.new(mx.outputs[2], stb.inputs[6]); stb.inputs[7].default_value = (0.2, 0.19, 0.22, 1)
    c, ao = K._ao_mix(N, L, stb.outputs[2], (col[0] * 0.45, col[1] * 0.3, col[2] * 0.26), 0.05)
    L.new(c, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.42
    b.inputs["Subsurface Weight"].default_value = 0.35
    b.inputs["Subsurface Radius"].default_value = (0.08, 0.035, 0.02)
    pores = N.new("ShaderNodeTexVoronoi"); pores.inputs["Scale"].default_value = 140.0
    L.new(tc.outputs["Object"], pores.inputs["Vector"])
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.08; bump.inputs["Distance"].default_value = 0.001
    L.new(pores.outputs["Distance"], bump.inputs["Height"]); L.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


def porcelain(name, col=(0.78, 0.77, 0.74)):
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    v = N.new("ShaderNodeTexVoronoi"); v.feature = "DISTANCE_TO_EDGE"; v.inputs["Scale"].default_value = 22.0
    L.new(tc.outputs["Object"], v.inputs["Vector"])
    cr = N.new("ShaderNodeMapRange"); cr.inputs["From Min"].default_value = 0.0; cr.inputs["From Max"].default_value = 0.02
    cr.inputs["To Min"].default_value = 0.25; cr.inputs["To Max"].default_value = 0.0
    L.new(v.outputs["Distance"], cr.inputs["Value"])
    mc = N.new("ShaderNodeMix"); mc.data_type = "RGBA"
    L.new(cr.outputs["Result"], mc.inputs[0]); mc.inputs[6].default_value = (*col, 1); mc.inputs[7].default_value = (0.3, 0.28, 0.25, 1)
    c, ao = K._ao_mix(N, L, mc.outputs[2], (0.3, 0.29, 0.27), 0.05)
    L.new(c, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.15
    b.inputs["Coat Weight"].default_value = 0.6
    return m


def cloth(name, col=(0.018, 0.018, 0.02)):
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    wv = N.new("ShaderNodeTexWave"); wv.inputs["Scale"].default_value = 130.0
    L.new(tc.outputs["Object"], wv.inputs["Vector"])
    c, ao = K._ao_mix(N, L, K._const(N, col), (0.004, 0.004, 0.005), 0.08)
    L.new(c, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.9
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.15; bump.inputs["Distance"].default_value = 0.002
    L.new(wv.outputs["Fac"], bump.inputs["Height"]); L.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


SKIN = skin("skin_silicone")
PORC = porcelain("porcelain")
CAP_M = cloth("cap_cloth")
STRAP = K.rubber("strap", (0.03, 0.03, 0.03))
HOLE = K.simple("eye_hole", (0.004, 0.003, 0.003), 0.9)
WIRE = K.steel("stitch_wire", (0.3, 0.3, 0.32), heat=0.0, rust=0.2, rough=0.35)
EYE_LIGHT = K.glow("fxR_partner_eyes", (0.75, 0.9, 1.0), 6.0, base=(0.5, 0.6, 0.7))  # (v2) brighter: v1's hardly showed
BROW = K.simple("brow_hair", (0.08, 0.055, 0.04), 0.8)


# ------------------------------------------------------------------ an ordinary face (front is -y)
def face_sd(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    d = sd_ellipsoid(P, (0, -0.3, 0.15), (0.53, 0.62, 0.85))  # (v1) narrower: v0's face read as a puffy caricature
    for s in (-1, 1):
        d = smin(d, sd_capsule(P, (s * 0.08, -0.885, 0.42), (s * 0.36, -0.81, 0.43), 0.03), 0.14)  # a soft brow ridge, set back (v1-v2's stuck out as a bar)
        d = smax(d, -sd_ellipsoid(P, (s * 0.22, -0.985, 0.27), (0.11, 0.07, 0.07)), 0.07)  # shallow eye sockets
        d = smin(d, sd_ellipsoid(P, (s * 0.22, -0.92, 0.298), (0.095, 0.04, 0.03)), 0.03)  # upper lid (thin)
        q = P - np.array([s * 0.22, -0.95, 0.265])
        d = smax(d, -sd_ellipsoid(q, (0, 0, 0), (0.085, 0.2, 0.036)), 0.008)  # the eye opening, open and level
        d = smin(d, sd_ellipsoid(P, (s * 0.28, -0.84, 0.15), (0.1, 0.08, 0.06)), 0.12)  # cheekbones, subtle and inside the outline
        d = smin(d, sd_ellipsoid(P, (s * 0.07, -1.04, -0.02), (0.05, 0.045, 0.04)), 0.03)  # alae
        d = smax(d, -sd_ellipsoid(P, (s * 0.035, -1.08, -0.048), (0.022, 0.03, 0.014)), 0.006)  # nostrils
    d = smin(d, sd_capsule(P, (0, -0.95, 0.33), (0, -1.12, 0.03), 0.042), 0.05)  # nose bridge
    d = smin(d, sd_ellipsoid(P, (0, -1.115, 0.0), (0.062, 0.058, 0.052)), 0.04)  # nose tip
    d = smin(d, sd_ellipsoid(P, (0, -0.86, -0.2), (0.2, 0.11, 0.15)), 0.1)  # the mouth's muzzle
    d = smin(d, sd_ellipsoid(P, (0, -0.99, -0.165), (0.14, 0.04, 0.028)), 0.02)  # upper lip
    d = smin(d, sd_ellipsoid(P, (0, -0.975, -0.235), (0.12, 0.042, 0.03)), 0.02)  # lower lip
    d = groove(d, np.where((np.abs(x) < 0.025) & (z > -0.15) & (z < -0.06) & (y < -0.9), x, 9.0), 0.008, 0.005, 0.0)  # philtrum
    d = smin(d, sd_ellipsoid(P, (0, -0.9, -0.42), (0.15, 0.12, 0.12)), 0.1)  # chin
    # (v2) fine lines so it is not mannequin-smooth: forehead lines, crow's feet, nasolabial folds
    for k, zz in enumerate((0.56, 0.63, 0.7)):
        d = groove(d, np.where((np.abs(x) < 0.28 - 0.04 * k) & (y < -0.7), z - zz - 0.012 * np.cos(x * 9.0), 9.0), 0.004, 0.004, 0.0)
    for sg in (-1, 1):
        for k in range(3):
            d = groove(d, np.where((sg * x > 0.33) & (sg * x < 0.43) & (y < -0.6), (z - 0.27) - (k - 1) * 0.035 - 0.25 * (sg * x - 0.33), 9.0), 0.003, 0.003, 0.0)
        d = groove(d, np.where((z < 0.0) & (z > -0.24) & (y < -0.7), sg * x - 0.13 - 0.35 * (0.0 - z) * 0.5 - 0.06 * (-z), 9.0), 0.006, 0.006, 0.0)
    return d


def mouth_seam(x):
    """The split between the upper face and the jaw: along the mouth line (a faint smile) then up to the jaw hinge."""
    ax = np.abs(x)
    return -0.2 + 0.035 * np.minimum((ax / 0.14) ** 2, 1.0) + 0.3 * np.maximum(ax - 0.14, 0.0)


def outline(P):
    x, z = P[..., 0], P[..., 2]
    return (np.sqrt((x / 0.5) ** 2 + ((z - 0.14) / 0.76) ** 2) - 1.0) * 0.5  # (v2) inside the face's front, no side walls showing


def shell(P):
    fd = face_sd(P)
    d = np.maximum(fd, -(fd + 0.06))  # a 6 cm silicone shell
    d = np.maximum(d, outline(P))
    return np.maximum(d, P[..., 1] + 0.3)  # in front of the ears


def upper(P):
    return np.maximum(shell(P), mouth_seam(P[..., 0]) + 0.006 - P[..., 2])


def lower(P):
    return np.maximum(shell(P), P[..., 2] - mouth_seam(P[..., 0]) + 0.006)


# ------------------------------------------------------------------ the black cap
def cap(P):
    z = P[..., 2]
    d = sd_ellipsoid(P, (0, 0.05, 0.3), (0.76, 0.9, 0.84))
    d = smin(d, sd_capsule(P, (0, 0.08, -0.25), (0, 0.1, -0.95), 0.52), 0.18)
    return smax(d, -(z + 0.97), 0.03)


cap_o = K.sdf_mesh("cap", cap, (-0.85, -1.0, -1.0), (0.85, 1.05, 1.2), 0.012, CAP_M)
up_o = K.sdf_mesh("face_upper", upper, (-0.7, -1.25, -0.35), (0.7, -0.25, 0.95), 0.007, SKIN)
lo_o = K.sdf_mesh("face_jaw", lower, (-0.7, -1.2, -0.68), (0.7, -0.25, -0.05), 0.007, SKIN)
for s in (-1, 1):
    K.ball("eye_dark", 0.09, (s * 0.22, -0.86, 0.265), HOLE, (1.1, 0.8, 0.5), 16)
    for k in range(26):  # (v2) brows as short hair strokes lying along the brow (v1's single strip read as a stuck-on bar)
        t = k / 25
        x0 = s * (0.09 + 0.27 * t)
        z0 = 0.425 + 0.03 * math.sin(math.pi * t) - 0.02 * t + 0.012 * math.sin(k * 2.3)
        loc, n = K.ray_onto(up_o, Vector((x0, -2.0, z0)), Vector((0, 1, 0)))
        if loc:
            dirn = Vector((s * 1.0, 0, 0.35 - 0.5 * t)).normalized()
            K.tube("brow_hair", [loc + n * 0.002 - dirn * 0.03, loc + n * 0.004 + dirn * 0.03], 0.006 - 0.002 * t, BROW, res=2)
K.ball("mouth_dark", 0.12, (0, -0.87, -0.2), HOLE, (1.0, 0.4, 0.15), 12)  # dark behind the seam


# ------------------------------------------------------------------ the second face in the back of the cap
BS = 0.8
BOFF = (0.0, 0.34, 0.06)  # (v1) further out: v0's back face was buried in the cap


def back_q(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    return np.stack([-x / BS, -(y - BOFF[1]) / BS, (z - BOFF[2]) / BS], -1)


def back_face(P):
    Q = back_q(P)
    fd = face_sd(Q) * BS
    d = np.maximum(fd, -(fd + 0.08))
    d = np.maximum(d, outline(Q) * BS)
    return np.maximum(d, -(P[..., 1] - 0.35))


bf = K.sdf_mesh("back_face", back_face, (-0.55, 0.35, -0.6), (0.55, 1.25, 0.85), 0.006, PORC)
for s in (-1, 1):  # its eyes: a faint light deep in the openings
    ex = -s * 0.22 * BS
    ez = 0.265 * BS + BOFF[2]
    ey = BOFF[1] + 0.9 * BS
    K.ball("partner_eye", 0.075, (ex, ey + 0.02, ez), EYE_LIGHT, (1.1, 0.6, 0.55), 12)
# the mouth sewn shut: cross stitches over the lips
for k in range(7):
    xq = -0.11 + 0.22 * k / 6
    a = Vector((-xq * BS, 0, (-0.15) * BS + BOFF[2]))
    b = Vector((-xq * BS + 0.02, 0, (-0.25) * BS + BOFF[2]))
    pts = []
    for p in (a, a.lerp(b, 0.5), b):
        loc, n = K.ray_onto(bf, Vector((p.x, 2.5, p.z)), Vector((0, -1, 0)))
        if loc:
            pts.append(loc + n * 0.006)
    if len(pts) == 3:
        K.tube("stitch", pts, 0.006, WIRE, res=2)

# two thin straps from the face shell's edges round the back, above and below the back face
for zz, tilt in ((0.62, 0.12), (-0.2, -0.05)):
    pts = []
    for a in np.linspace(-2.0, 2.0, 49):
        d_ = Vector((math.sin(a), math.cos(a), 0.0))
        zt = zz + tilt * math.cos(a) + (0.12 if zz > 0 else -0.28) * max(0.0, math.cos(a)) ** 4
        loc, n = K.ray_onto(cap_o, Vector((0, 0.05, zt)) + d_ * 3.0, -d_)
        if loc and loc.y > -0.32:
            pts.append(loc + n * 0.008)
    if len(pts) > 8:
        K.loft("strap", K.path_fn(pts), lambda t: 0.045, 90, 8, mat=STRAP, profile=lambda th, t: (0.3, 1.0))

if K.GAME:
    raise SystemExit(0)

K.stage(head=False)
K.shoot_views("silent_partner")
print("ok")

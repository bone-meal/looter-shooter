# Ivory Wraith mask (loot mask 33, diary/DECISIONS_SKINS.md C33 "pure white featureless mask with faint blue internal
# veins", plan in diary/MASK_PLANS_DROPS.md 33): a smooth ivory face with nothing on it but cold blue veins under its
# glaze, crowned with curved tusks over a grey shroud.
# FRONT = a featureless oval face of soft planes (brow ridge, long nose ridge, hollowed cheeks, small chin; no eyes, no
# mouth), thin branching blue veins (fxG_) from the brow's centre and the temples. SIDE = the face plate's thick edge,
# three curved tusks from each temple sweeping back and up. BACK = the tusks curving round behind like an open crown,
# the shroud's layered, tattered hem down to the collar.
# Run: python3 tools/blender/mask_ivory_wraith.py <out dir> [all | 34,front,side,back]   (env RES / SPP)
# Game build: python3 tools/blender/mask_bake.py ivory_wraith
# Dependencies: tools/blender/mask_kit.py.
import os
import sys
import math
import random

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mask_kit as K  # noqa: E402
from mask_kit import np, sd_ellipsoid, sd_capsule, smin, smax  # noqa: E402
from mathutils import Vector  # noqa: E402

GAME_FIT = {"scale": 0.13, "lift": 0.10, "back": -0.02}
SC = K.setup(331)
RNG = random.Random(33)


# ------------------------------------------------------------------ materials
def ivory(name, col=(0.8, 0.74, 0.6), aged=(0.45, 0.35, 0.19), rough=0.2, crackle=True):
    """Polished ivory under a glaze: warm off-white, yellowed in the recesses (AO), a fine crackle of dark lines."""
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    nz = N.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 4.0; nz.inputs["Detail"].default_value = 6
    L.new(tc.outputs["Object"], nz.inputs["Vector"])
    mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"
    L.new(nz.outputs["Fac"], mx.inputs[0])
    mx.inputs[6].default_value = (col[0] * 1.05, col[1] * 1.05, col[2] * 1.05, 1)
    mx.inputs[7].default_value = (col[0] * 0.9, col[1] * 0.86, col[2] * 0.78, 1)
    base = mx.outputs[2]
    if crackle:
        v = N.new("ShaderNodeTexVoronoi"); v.feature = "DISTANCE_TO_EDGE"; v.inputs["Scale"].default_value = 26.0
        L.new(tc.outputs["Object"], v.inputs["Vector"])
        cr = N.new("ShaderNodeMapRange"); cr.inputs["From Min"].default_value = 0.0; cr.inputs["From Max"].default_value = 0.025
        cr.inputs["To Min"].default_value = 1.0; cr.inputs["To Max"].default_value = 0.0
        L.new(v.outputs["Distance"], cr.inputs["Value"])
        cm = N.new("ShaderNodeMath"); cm.operation = "MULTIPLY"; cm.inputs[1].default_value = 0.35
        L.new(cr.outputs["Result"], cm.inputs[0])
        mc = N.new("ShaderNodeMix"); mc.data_type = "RGBA"
        L.new(cm.outputs[0], mc.inputs[0]); L.new(base, mc.inputs[6]); mc.inputs[7].default_value = (*aged, 1)
        base = mc.outputs[2]
        bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.08; bump.inputs["Distance"].default_value = 0.002
        L.new(cr.outputs["Result"], bump.inputs["Height"]); bump.invert = True
        L.new(bump.outputs["Normal"], b.inputs["Normal"])
    c, ao = K._ao_mix(N, L, base, aged, 0.08)
    L.new(c, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = rough
    b.inputs["Subsurface Weight"].default_value = 0.15
    b.inputs["Subsurface Radius"].default_value = (0.06, 0.04, 0.025)
    return m


def linen(name, col=(0.15, 0.15, 0.145)):
    """Worn grey linen: a fine weave in the relief, darker in the folds, lighter worn patches."""
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    nz = N.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 5.0; nz.inputs["Detail"].default_value = 8
    L.new(tc.outputs["Object"], nz.inputs["Vector"])
    mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"
    L.new(nz.outputs["Fac"], mx.inputs[0]); mx.inputs[6].default_value = (col[0] * 1.3, col[1] * 1.3, col[2] * 1.3, 1)
    mx.inputs[7].default_value = (col[0] * 0.55, col[1] * 0.55, col[2] * 0.55, 1)
    c, ao = K._ao_mix(N, L, mx.outputs[2], (0.015, 0.015, 0.016), 0.1)
    L.new(c, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.95
    wv = N.new("ShaderNodeTexWave"); wv.inputs["Scale"].default_value = 110.0; wv.wave_type = "BANDS"
    L.new(tc.outputs["Object"], wv.inputs["Vector"])
    wv2 = N.new("ShaderNodeTexWave"); wv2.inputs["Scale"].default_value = 110.0; wv2.bands_direction = "Y"
    L.new(tc.outputs["Object"], wv2.inputs["Vector"])
    h = N.new("ShaderNodeMath"); h.operation = "MULTIPLY"
    L.new(wv.outputs["Fac"], h.inputs[0]); L.new(wv2.outputs["Fac"], h.inputs[1])
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.3; bump.inputs["Distance"].default_value = 0.003
    L.new(h.outputs[0], bump.inputs["Height"]); L.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


IVORY = ivory("face_ivory")
TUSK = ivory("tusk_ivory", (0.74, 0.66, 0.48), (0.4, 0.3, 0.15), 0.3, crackle=False)
VEIN = K.glow("fxG_vein", (0.25, 0.5, 1.0), 0.7, base=(0.2, 0.32, 0.55))
SHROUD = linen("shroud_linen", (0.085, 0.085, 0.085))


# ------------------------------------------------------------------ the shroud: a solid hood with two layered, tattered mantles
OPEN_C = np.array([0.0, -0.9, 0.12])
OPEN_R = (0.6, 0.86)


def hood_core(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    d = sd_ellipsoid(P, (0, 0.02, 0.22), (0.74, 0.92, 0.88))
    d = smin(d, sd_capsule(P, (0, 0.1, 0.55), (0, 0.32, 1.04), 0.32), 0.3)  # a soft peak leaning back
    d = smin(d, sd_capsule(P, (0, 0.08, -0.4), (0, 0.12, -0.95), 0.56), 0.2)
    th = np.arctan2(x, y)
    d = d + 0.03 * np.sin(th * 7.0 + 0.4 * np.sin(z * 3.0)) * np.clip((0.7 - z) * 1.2, 0, 1)  # drapery falling in long folds
    return d


def recess(P):
    q = (P - OPEN_C) / np.array([OPEN_R[0], 1.0, OPEN_R[1]])
    rad = np.sqrt(q[..., 0] ** 2 + q[..., 2] ** 2)
    return np.maximum((rad - 1.0) * 0.56, P[..., 1] + 0.5)


def hem(th, base, amp, seed, w=0.34):
    """(v2) a torn hem of separate strips: each strip its own length (a hash of its index), a rounded ragged tip, and a
    slit cut up between neighbours (v1's even tongues read as scales)."""
    u = (th + math.pi) / w
    k = np.floor(u)
    f = u - k
    ln = np.mod(np.sin(k * 12.9898 + seed * 78.233) * 43758.5453, 1.0)  # 0..1 per strip
    edge = np.abs(f - 0.5) * 2.0
    tip = base - amp * (0.35 + 0.65 * ln) * (1.0 - edge ** 3)
    tip = tip + 0.03 * np.sin(th * 41.0 + seed)  # frayed
    return np.where(edge > 0.86, base + 0.12, tip)  # the slit between strips


def shroud(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    core = hood_core(P)
    th = np.arctan2(x, y)
    m1 = smax(core - 0.04, hem(th, -0.55, 0.42, 0.3, 0.3) - z, 0.008)  # the lower mantle layer
    m2 = smax(core - 0.075, hem(th, -0.12, 0.42, 1.9, 0.42) - z, 0.008)  # the upper one, shorter
    d = np.minimum(core, np.minimum(m1, m2))
    rec = recess(P)
    d = smax(d, -rec, 0.03)
    rim = np.sqrt(core ** 2 + rec ** 2) - 0.05  # a rolled edge round the face opening
    d = smin(d, rim, 0.03)
    return smax(d, -(z + 0.97), 0.02)


hood = K.sdf_mesh("shroud", shroud, (-1.05, -1.1, -1.0), (1.05, 1.15, 1.6), 0.011, SHROUD)


# ------------------------------------------------------------------ the ivory face plate
def face_sd(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    d = sd_ellipsoid(P, (0, -0.8, 0.12), (0.54, 0.4, 0.8))
    d = smin(d, sd_capsule(P, (-0.3, -1.08, 0.38), (0.3, -1.08, 0.38), 0.06), 0.12)  # the brow ridge
    d = smin(d, sd_capsule(P, (0, -1.13, 0.34), (0, -1.21, -0.04), 0.055), 0.09)  # the long nose ridge
    for s in (-1, 1):
        d = smax(d, -sd_ellipsoid(P, (s * 0.2, -1.17, 0.21), (0.15, 0.12, 0.085)), 0.08)  # shallow sockets (closed, smooth)
        d = smax(d, -sd_ellipsoid(P, (s * 0.33, -1.16, -0.18), (0.13, 0.14, 0.2)), 0.12)  # hollowed cheek planes
    d = smin(d, sd_ellipsoid(P, (0, -1.0, -0.52), (0.14, 0.12, 0.1)), 0.1)  # a small chin
    return smax(d, y + 0.48, 0.02)  # a plate: cut off behind


face = K.sdf_mesh("face_plate", face_sd, (-0.62, -1.3, -0.75), (0.62, -0.4, 0.98), 0.006, IVORY)


# ------------------------------------------------------------------ blue veins under the glaze, branching from the brow and temples
def onto_face(x, z):
    loc, n = K.ray_onto(face, Vector((x, -2.0, z)), Vector((0, 1, 0)))
    return (loc, n) if loc and loc.y < -0.62 else (None, None)


def vein(x, z, ang, length, r, depth=0):
    pts = []
    bend = 0.0
    for i in range(int(length / 0.02)):
        loc, n = onto_face(x, z)
        if not loc:
            break
        pts.append(loc + n * 0.002)
        bend = 0.7 * bend + RNG.uniform(-0.12, 0.12)  # a slowly turning wander, not straight cracks
        ang += bend
        x += 0.02 * math.cos(ang); z += 0.02 * math.sin(ang)
        if depth < 2 and i > 4 and RNG.random() < 0.09:
            vein(x, z, ang + RNG.choice((-1, 1)) * RNG.uniform(0.5, 0.9), length * 0.45, r * 0.7, depth + 1)
    if len(pts) > 2:
        K.tube("vein", pts, r, VEIN, res=3, taper=lambda t: 1.0 - 0.75 * t)


for (x0, z0, ang, ln) in ((0.0, 0.62, -1.6, 0.5), (-0.12, 0.7, -2.4, 0.45), (0.14, 0.68, -0.8, 0.45), (0.0, 0.5, -0.3, 0.4),
                          (0.0, 0.5, -2.85, 0.4), (-0.3, 0.55, -2.0, 0.5), (0.32, 0.55, -1.1, 0.5)):
    vein(x0, z0, ang, ln, 0.0055)  # from the brow out across the forehead and down
for s in (-1, 1):
    for ang in (-1.4, -1.8, -1.0):  # from each temple down over the cheek
        a = ang if s > 0 else math.pi - ang
        vein(s * 0.4, 0.3, a, 0.55, 0.005)
    vein(s * 0.15, -0.3, -1.2 if s > 0 else math.pi + 1.2, 0.3, 0.004)  # a few round the chin


# ------------------------------------------------------------------ tusks: three from each temple, sweeping back and up
def clear_of_hood(p, need):
    """Push a point out along the hood's gradient until it stands `need` clear of the shroud's core."""
    for _ in range(12):
        P = np.array([[p.x, p.y, p.z]])
        d = float(hood_core(P)[0])
        if d >= need:
            break
        e = 1e-3
        g = np.array([float(hood_core(P + np.array([[e, 0, 0]]))[0]) - d, float(hood_core(P + np.array([[0, e, 0]]))[0]) - d,
                      float(hood_core(P + np.array([[0, 0, e]]))[0]) - d]) / e
        g = g / (np.linalg.norm(g) + 1e-9)
        p = p + Vector(g.tolist()) * (need - d)
    return p


def ptloft(name, f, radius, rings, segs, mat):
    """A tube along f(t) with a parallel-transported frame (K.loft flips its frame where the path runs near vertical,
    which left a ring seam across the upright tusks)."""
    verts, faces = [], []
    T0 = (f(1e-3) - f(0.0)).normalized()
    B = T0.cross(Vector((1, 0, 0)) if abs(T0.x) < 0.9 else Vector((0, 1, 0))).normalized()
    prevT = T0
    for i in range(rings):
        t = i / (rings - 1)
        c = f(t)
        T = (f(min(1, t + 1e-3)) - f(max(0, t - 1e-3))).normalized()
        B = (B - T * B.dot(T)).normalized()  # carry the frame along without twisting
        U = T.cross(B).normalized()
        r = radius(t)
        for j in range(segs):
            th = 2 * math.pi * j / segs
            verts.append(tuple(c + B * (math.cos(th) * r) + U * (math.sin(th) * r)))
        prevT = T
    for i in range(rings - 1):
        for j in range(segs):
            q = i * segs + j; w = i * segs + (j + 1) % segs
            faces.append((q, w, w + segs, q + segs))
    ci = len(verts); verts.append(tuple(f(1.0)))
    for j in range(segs):
        q = (rings - 1) * segs + j; w = (rings - 1) * segs + (j + 1) % segs
        faces.append((q, w, ci))
    o = K.mesh_obj(name, verts, faces, mat)
    me = o.data  # make the normals point out whatever the winding came out as
    import bmesh
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    return o


def tusk(ctrl, r0, rings=90):
    raw = K.smooth_path([Vector(c) for c in ctrl], 40)
    n = len(raw)
    pts = [clear_of_hood(Vector(q), (0.04 + r0 * (1.0 - 0.9 * (i / (n - 1)) ** 1.3)) * min(1.0, i / 8.0)) if i > 0 else Vector(q)
           for i, q in enumerate(raw)]  # (v2) eased out of the shroud over the first points (v1's sudden push made knobbly roots)
    pts = K.smooth_path(pts, 60)
    f = K.path_fn(pts)
    ptloft("tusk", f, lambda t: r0 * (1.0 - 0.9 * t ** 1.3) * (1.0 + 0.22 * math.exp(-(t / 0.07) ** 2)) * (1.0 + 0.04 * math.sin(t * 70.0) * (1 - t)),
           rings, 20, TUSK)  # a flared root growing out of the shroud


for s in (-1, 1):  # (v2) rising from the shroud above the face and fanning up and back like a crown (v1 wrapped round the
    # face like legs)
    tusk([(s * 0.2, -0.6, 0.9), (s * 0.27, -0.45, 1.38), (s * 0.25, -0.02, 1.72), (s * 0.15, 0.5, 1.88), (s * 0.1, 0.95, 1.72)], 0.095, 120)
    tusk([(s * 0.42, -0.55, 0.72), (s * 0.58, -0.35, 1.18), (s * 0.6, 0.1, 1.5), (s * 0.46, 0.58, 1.66), (s * 0.3, 1.02, 1.5)], 0.088, 120)
    tusk([(s * 0.55, -0.48, 0.48), (s * 0.82, -0.22, 0.85), (s * 0.86, 0.22, 1.12), (s * 0.72, 0.65, 1.22), (s * 0.5, 1.0, 1.12)], 0.075, 120)


if K.GAME:
    raise SystemExit(0)

K.stage(head=False)
K.shoot_views("ivory_wraith")
print("ok")

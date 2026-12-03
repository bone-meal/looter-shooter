# Vagabond mask (loot mask 28, diary/DECISIONS_SKINS.md C28 "worn leather hockey mask with stitched repairs", plan in
# diary/MASK_PLANS_DROPS.md 28): a goalie mask a wanderer sewed for himself out of leather and kept mending.
# FRONT = the goalie-mask form in worn brown leather panels (a centre seam saddle-stitched down the middle), punched
# vent holes and almond eyes, two PATCHES of other leather sewn on with big crude stitches (a dark one on the left
# cheek, an oxblood one on the right brow), a SPLIT up the right jaw laced shut with a leather thong.
# SIDE = the leather's thickness at the rolled edge, two leather straps with iron buckles, the wrap behind.
# BACK = a faded scarf wound round the head and neck, knotted at the nape with two frayed tails; the straps over it.
# Run: python3 tools/blender/mask_vagabond.py <out dir> [all | 34,front,side,back]   (env RES / SPP)
# Game build: python3 tools/blender/mask_bake.py vagabond
# Dependencies: tools/blender/mask_kit.py.
import os
import sys
import math

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mask_kit as K  # noqa: E402
from mask_kit import np, sd_ellipsoid, sd_capsule, smin, smax, groove  # noqa: E402
from mathutils import Vector  # noqa: E402

GAME_FIT = {"scale": 0.13, "lift": 0.10, "back": -0.02}
SC = K.setup(281)


def leather(name, col=(0.11, 0.06, 0.035), wear=(0.23, 0.15, 0.09)):
    """Worn leather: mottled, rubbed lighter on the high points and edges (pointiness), dark and greasy in the hollows,
    a fine grain and scuffs."""
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    nz = N.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 5.0; nz.inputs["Detail"].default_value = 8
    L.new(tc.outputs["Object"], nz.inputs["Vector"])
    mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"
    L.new(nz.outputs["Fac"], mx.inputs[0]); mx.inputs[6].default_value = (*col, 1)
    mx.inputs[7].default_value = (col[0] * 0.6, col[1] * 0.55, col[2] * 0.5, 1)
    geo = N.new("ShaderNodeNewGeometry")
    ed = N.new("ShaderNodeMapRange"); ed.inputs["From Min"].default_value = 0.52; ed.inputs["From Max"].default_value = 0.6
    L.new(geo.outputs["Pointiness"], ed.inputs["Value"])
    mw = N.new("ShaderNodeMix"); mw.data_type = "RGBA"
    L.new(ed.outputs["Result"], mw.inputs[0]); L.new(mx.outputs[2], mw.inputs[6]); mw.inputs[7].default_value = (*wear, 1)
    sc = N.new("ShaderNodeTexNoise"); sc.inputs["Scale"].default_value = 30.0; sc.inputs["Detail"].default_value = 12
    mp = N.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = (1, 1, 7)
    L.new(tc.outputs["Object"], mp.inputs["Vector"]); L.new(mp.outputs["Vector"], sc.inputs["Vector"])
    scm = N.new("ShaderNodeMapRange"); scm.inputs["From Min"].default_value = 0.68; scm.inputs["From Max"].default_value = 0.74
    scm.inputs["To Max"].default_value = 0.6
    L.new(sc.outputs["Fac"], scm.inputs["Value"])
    ms = N.new("ShaderNodeMix"); ms.data_type = "RGBA"
    L.new(scm.outputs["Result"], ms.inputs[0]); L.new(mw.outputs[2], ms.inputs[6]); ms.inputs[7].default_value = (*wear, 1)
    c, ao = K._ao_mix(N, L, ms.outputs[2], (col[0] * 0.2, col[1] * 0.16, col[2] * 0.12), 0.05)
    L.new(c, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.72
    vo = N.new("ShaderNodeTexVoronoi"); vo.inputs["Scale"].default_value = 90.0
    L.new(tc.outputs["Object"], vo.inputs["Vector"])
    h = N.new("ShaderNodeMath"); h.operation = "ADD"
    L.new(vo.outputs["Distance"], h.inputs[0]); L.new(scm.outputs["Result"], h.inputs[1])
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.22; bump.inputs["Distance"].default_value = 0.003
    L.new(h.outputs[0], bump.inputs["Height"]); L.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


def cloth(name, col, stripe=None):
    """A faded woven scarf: a coarse weave, optional darker stripes along it, dust in the folds."""
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    base = K._const(N, col)
    if stripe:
        w = N.new("ShaderNodeTexWave"); w.wave_type = "BANDS"; w.bands_direction = "Z"
        w.inputs["Scale"].default_value = 7.0; w.inputs["Distortion"].default_value = 2.0
        L.new(tc.outputs["Object"], w.inputs["Vector"])
        st = N.new("ShaderNodeMapRange"); st.inputs["From Min"].default_value = 0.78; st.inputs["From Max"].default_value = 0.84
        L.new(w.outputs["Fac"], st.inputs["Value"])
        mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"
        L.new(st.outputs["Result"], mx.inputs[0]); mx.inputs[6].default_value = (*col, 1); mx.inputs[7].default_value = (*stripe, 1)
        base = mx.outputs[2]
    c, ao = K._ao_mix(N, L, base, (col[0] * 0.3, col[1] * 0.3, col[2] * 0.3), 0.07)
    L.new(c, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.95
    wv = N.new("ShaderNodeTexNoise"); wv.inputs["Scale"].default_value = 170.0; wv.inputs["Detail"].default_value = 2
    L.new(tc.outputs["Object"], wv.inputs["Vector"])
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.3; bump.inputs["Distance"].default_value = 0.003
    L.new(wv.outputs["Fac"], bump.inputs["Height"]); L.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


LEATHER = leather("leather")
PATCH_DARK = leather("patch_dark", (0.06, 0.04, 0.03), (0.14, 0.1, 0.07))
PATCH_RED = leather("patch_oxblood", (0.17, 0.035, 0.03), (0.3, 0.1, 0.07))
STRAP_M = leather("strap_leather", (0.09, 0.05, 0.03), (0.2, 0.12, 0.07))
SCARF = cloth("scarf", (0.09, 0.085, 0.045))  # (v1b) faded olive, no stripes (pinstripes read as pyjamas; rust read as skin under the warm lights)
THREAD = K.simple("thread", (0.62, 0.55, 0.4), 0.8)
THONG = K.simple("thong", (0.28, 0.17, 0.09), 0.7)
IRON = K.steel("iron", (0.1, 0.1, 0.1), heat=0.0, rust=0.7, rough=0.6)
DARK = K.simple("dark", (0.01, 0.008, 0.006), 0.95)

FACE_C, FACE_R = (0, -0.18, 0.28), (0.62, 0.82, 0.86)
PATCHES = [((-0.33, 0.02), 0.18, 0.13, 0.35, PATCH_DARK), ((0.27, 0.66), 0.15, 0.1, -0.25, PATCH_RED)]  # (centre x z, half w h, tilt)
SPLIT = ((0.44, -0.08), (0.2, -0.5))  # the split up the right jaw, laced shut


def face_out(P):
    return sd_ellipsoid(P, FACE_C, FACE_R)


def outline(P):
    """The mask's outline from the front (positive outside): an oval tapering to the chin."""
    x, z = P[..., 0], P[..., 2]
    w = 0.56 - 0.16 * np.clip(-(z - 0.05) / 0.55, 0, 1)
    return (np.sqrt((x / w) ** 2 + ((z - 0.24) / 0.8) ** 2) - 1.0) * 0.5


def patch2d(P, c, hw, hh, tilt):
    """A rounded patch outline in the front plane (negative inside), with slightly wavy hand-cut edges."""
    x, z = P[..., 0] - c[0], P[..., 2] - c[1]
    u = x * math.cos(tilt) + z * math.sin(tilt)
    v = -x * math.sin(tilt) + z * math.cos(tilt)
    qx, qz = np.abs(u) - hw + 0.04, np.abs(v) - hh + 0.04
    d = np.hypot(np.maximum(qx, 0), np.maximum(qz, 0)) + np.minimum(np.maximum(qx, qz), 0) - 0.04
    return d + 0.006 * np.sin(np.arctan2(v, u) * 9.0)


def seg2(P, a, b):
    x, z = P[..., 0], P[..., 2]
    ex, ez = b[0] - a[0], b[1] - a[1]
    t = np.clip(((x - a[0]) * ex + (z - a[1]) * ez) / (ex * ex + ez * ez), 0, 1)
    return np.hypot(x - a[0] - t * ex, z - a[1] - t * ez), t


def shell(P):
    fo = face_out(P)
    d = np.maximum(fo, -(fo + 0.07))  # leather over a stiff core, 0.07 thick
    d = np.maximum(d, outline(P))
    d = np.maximum(d, P[..., 1] + 0.12)
    rim = np.sqrt(outline(P) ** 2 + (fo + 0.035) ** 2) - 0.04
    d = smin(d, np.maximum(rim, P[..., 1] + 0.1), 0.02)  # the rolled edge
    d = smin(d, sd_capsule(P, (0, -0.99, 0.62), (0, -0.82, 1.0), 0.035), 0.06)  # forehead ridge
    for s in (-1, 1):
        d = smin(d, np.maximum(sd_ellipsoid(P, (s * 0.21, -0.92, 0.42), (0.17, 0.2, 0.1)), fo - 0.03), 0.04)  # brows
    d = smin(d, sd_ellipsoid(P, (0, -1.0, 0.2), (0.07, 0.1, 0.13)), 0.05)  # nose
    d = smin(d, sd_ellipsoid(P, (0, -0.84, -0.4), (0.1, 0.05, 0.06)), 0.05)  # chin
    d = groove(d, np.where(P[..., 1] < -0.5, P[..., 0], 9.0), 0.012, 0.012)  # the centre seam between the two halves
    for s in (-1, 1):  # panel seams round the cheeks
        d = groove(d, np.where(P[..., 1] < -0.4, np.hypot(P[..., 0] - s * 0.62, P[..., 2] + 0.05) - 0.36, 9.0), 0.008, 0.01)
    return d


def holes(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    h = 9.0
    for s in (-1, 1):
        q0 = (x - s * 0.21) * math.cos(0.15 * s) - (z - 0.36) * math.sin(0.15 * s)
        q1 = (x - s * 0.21) * math.sin(0.15 * s) + (z - 0.36) * math.cos(0.15 * s)
        h = np.minimum(h, np.sqrt((q0 / 0.12) ** 2 + (q1 / 0.06) ** 2) * 0.06 - 0.06)  # almond eyes
    vents = [(xx, zz) for xx in (-0.12, 0.12) for zz in (0.74, 0.86)]
    vents += [(s * 0.22, 0.12 - 0.08 * k) for s in (-1, 1) for k in range(3) if not (s < 0)]  # (the left cheek's are under the patch)
    vents += [(xx, zz) for xx in (-0.08, 0.0, 0.08) for zz in (-0.14, -0.24)]
    for vx, vz in vents:
        h = np.minimum(h, np.sqrt((x - vx) ** 2 + (z - vz) ** 2) - 0.022)
    return np.maximum(h, np.abs(y + 0.8) - 0.5)


def mask(P):
    fo = face_out(P)
    d = shell(P)
    d = smax(d, -holes(P), 0.006)
    g, t = seg2(P, *SPLIT)  # the split, a narrow tear through the leather
    d = smax(d, -np.maximum(g - 0.012 * np.sin(np.pi * t) - 0.003, P[..., 1] + 0.5), 0.004)
    return d


def patch_body(P, c, hw, hh, tilt):
    fo = face_out(P)
    return np.maximum(patch2d(P, c, hw, hh, tilt), np.maximum(fo - 0.014, -(fo + 0.004)))  # sewn on, standing 1.4 cm proud


m_obj = K.sdf_mesh("mask", mask, (-0.72, -1.15, -0.62), (0.72, 0.0, 1.1), 0.008, LEATHER)
for i, (c, hw, hh, tilt, mat) in enumerate(PATCHES):
    K.sdf_mesh("patch", lambda P, c=c, hw=hw, hh=hh, tilt=tilt: np.maximum(patch_body(P, c, hw, hh, tilt), P[..., 1] + 0.5),
               (c[0] - 0.25, -1.15, c[1] - 0.25), (c[0] + 0.25, -0.5, c[1] + 0.25), 0.006, mat)


def on_mask(x, z, lift=0.004):
    ok, loc, n, j = m_obj.ray_cast(Vector((x, -2.5, z)), Vector((0, 1, 0)))
    return (loc + n * lift, n) if ok else (None, None)


# crude stitches round each patch: short thread bars across the patch's edge
for c, hw, hh, tilt, mat in PATCHES:
    n_st = 16
    for k in range(n_st):
        a = 2 * math.pi * k / n_st
        u, v = (hw - 0.012) * math.cos(a), (hh - 0.012) * math.sin(a)
        px = c[0] + u * math.cos(tilt) - v * math.sin(tilt); pz = c[1] + u * math.sin(tilt) + v * math.cos(tilt)
        o = Vector((px - c[0], 0, pz - c[1])).normalized()
        p0, n0 = on_mask(px - o.x * 0.025, pz - o.z * 0.025, 0.016)
        p1, n1 = on_mask(px + o.x * 0.03, pz + o.z * 0.03, 0.006)
        if p0 and p1:
            K.tube("stitch", [p0, p1], 0.007, THREAD, res=2)
# saddle stitches either side of the centre seam
for zz in np.linspace(-0.4, 0.95, 26):
    for s in (-1, 1):
        p, n = on_mask(s * 0.022, zz)
        if p:
            K.tube("stitch", [p + Vector((0, 0, 0.012)), p - Vector((0, 0, 0.012))], 0.006, THREAD, res=2)
# the split laced shut with a leather thong: a zigzag through punched holes either side
a, b = Vector((SPLIT[0][0], 0, SPLIT[0][1])), Vector((SPLIT[1][0], 0, SPLIT[1][1]))
side = (b - a).cross(Vector((0, 1, 0))).normalized()
lace = []
for k in range(7):
    f = (k + 0.5) / 7
    q = a.lerp(b, f) + side * (0.035 if k % 2 else -0.035)
    p, n = on_mask(q.x, q.z, 0.01)
    if p:
        lace.append(p)
if len(lace) > 2:
    K.tube("thong", lace, 0.012, THONG, res=3)
    K.tube("thong", [lace[-1], lace[-1] + Vector((0.02, -0.03, -0.1)), lace[-1] + Vector((0.035, -0.02, -0.2))], 0.011, THONG, res=3)


# ------------------------------------------------------------------ the scarf wound round the head and neck behind it
def scarf(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    th = np.arctan2(x, y)
    head = sd_ellipsoid(P, (0, 0.08, 0.36), (0.72, 0.86, 0.84))
    turn = (z + 0.35 * th) * 1.3  # (v2) a few loose turns (v1's many even turns read as a mummy's bandage)
    frac = turn - np.floor(turn)
    folds = 0.012 * np.sin(z * 17.0 + x * 4.0) + 0.008 * np.sin(th * 8.0 + z * 5.0)
    drape = 0.03 * np.sin(th * 3.0 + z * 2.5) * np.sin(z * 4.0 - th) + 0.02 * np.sin(th * 5.0 - z * 6.0)  # loose cloth sagging
    outer = head - (0.06 + folds + drape + 0.018 * frac ** 2)
    neck = sd_capsule(P, (0, 0.1, -0.1), (0, 0.1, -0.9), 0.52 + 0.02 * np.sin(z * 15.0 + th * 3.0))
    outer = smin(outer, neck, 0.18)
    outer = smin(outer, sd_ellipsoid(P, (0, 0.86, -0.08), (0.14, 0.13, 0.12)), 0.06)  # the knot at the nape (v2: bigger)
    for s in (-1, 1):
        outer = smin(outer, sd_ellipsoid(P, (s * 0.15, 0.84, -0.04), (0.12, 0.08, 0.09)), 0.05)  # its two loops
    cut = y + 0.3 - 0.1 * np.clip(z - 0.9, 0, 1)
    d = smax(outer, -cut, 0.08)  # only behind the mask
    d = smin(d, np.hypot(np.maximum(outer + 0.02, -0.2), cut) - 0.045, 0.03)  # (v2) a rolled hem framing the mask, like a hood's edge
    return smax(d, -(z + 0.97), 0.03)


scarf_o = K.sdf_mesh("scarf", scarf, (-1.0, -0.55, -1.02), (1.0, 1.15, 1.3), 0.011, SCARF)
for s in (-1, 1):  # two frayed tails from the knot
    K.loft("scarf_tail", lambda t, s=s: Vector((s * (0.05 + 0.15 * t), 0.88 + 0.1 * t - 0.06 * t * t, -0.12 - 0.62 * t)),
           lambda t: 0.1 * (1 - 0.3 * t) + 0.01, 28, 10, mat=SCARF, profile=lambda th, t: (1.0, 0.3))
    for k in range(5):  # fringe threads at the tail's end
        e = Vector((s * (0.2 - 0.06 + 0.03 * k), 0.92, -0.74))
        K.tube("fringe", [e, e + Vector((0.004 * k, 0.01, -0.08 - 0.01 * k))], 0.007, SCARF, res=2)

# two leather straps from the mask's sides round the scarf, with iron buckles
STUDS = {}
for s in (-1, 1):
    for zz in (0.6, 0.05):
        ok, loc, n, j = m_obj.ray_cast(Vector((s * 2.0, -0.45, zz)), Vector((-s, 0, 0)))
        if ok:
            K.bolt(loc, n, 0.028, IRON)
            STUDS[(s, zz)] = loc + n * 0.01
for zz, tilt in ((0.6, 0.3), (0.05, -0.12)):
    pts = []
    for a_ in np.linspace(-1.0, 1.0, 41):
        ang = a_ * 1.95
        dirn = Vector((math.sin(ang), math.cos(ang), tilt * math.cos(ang) * 0.6)).normalized()
        ok, loc, n, j = scarf_o.ray_cast(Vector((0, 0.05, zz)) + dirn * 3.0, -dirn)
        if ok and loc.y > -0.4:
            pts.append(loc + n * 0.004)
    if (-1, zz) in STUDS and (1, zz) in STUDS:
        sa, sb = (STUDS[(-1, zz)], STUDS[(1, zz)]) if pts and pts[0].x < 0 else (STUDS[(1, zz)], STUDS[(-1, zz)])
        pts = [sa] + pts + [sb]
    if len(pts) > 5:
        K.loft("strap", K.path_fn(pts), lambda t: 0.1, 80, 8, mat=STRAP_M, profile=lambda th, t: (0.25, 1.0))  # (v2) wider
        mid = pts[len(pts) // 2]
        K.box("buckle", (0.13, 0.035, 0.11), tuple(mid + Vector((0, 0.02, 0))), (0, 0, 0), IRON, 0.008, 1)
K.ball("mask_inside", 0.6, (0, -0.15, 0.25), DARK, (1.0, 0.85, 1.25), 24)  # darkness behind the eye holes

if K.GAME:
    raise SystemExit(0)

K.stage(head=False)
K.shoot_views("vagabond")
print("ok")

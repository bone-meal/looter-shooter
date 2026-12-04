# Asphalt King mask (loot mask 36, diary/DECISIONS_SKINS.md C36 "hockey mask painted like cracked road", plan in
# diary/MASK_PLANS_DROPS.md 36): a goalie mask surfaced like an old road, crowned with traffic cones.
# FRONT = the base-1 goalie shell in dark asphalt (stone chips in the tar), a yellow double centre line down from the
# brow over the nose to the chin, white edge lines round the rim, cracks (weeds in two), a pothole in the left cheek with
# a tar patch beside it, two cat's-eye road studs on the brow (fxG_). SIDE = the rim, black rubber straps, a hi-vis
# orange hood with two silver reflective bands (fxG_). BACK = a crown of five small traffic cones round the hood's top.
# Run: python3 tools/blender/mask_asphalt_king.py <out dir> [all | 34,front,side,back]   (env RES / SPP)
# Game build: python3 tools/blender/mask_bake.py asphalt_king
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
SC = K.setup(361)
RNG = random.Random(36)
BAKE_ONLY = ("line_", "patch", "band")  # thin painted lines, the tar patch and the hood's bands are baked onto what they lie on


def asphalt(name):
    """Old asphalt: dark grey tar with lighter stone chips (voronoi cells), rough, a little greyed and dusty on top."""
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    v = N.new("ShaderNodeTexVoronoi"); v.inputs["Scale"].default_value = 70.0
    L.new(tc.outputs["Object"], v.inputs["Vector"])
    chip = N.new("ShaderNodeMapRange"); chip.inputs["From Min"].default_value = 0.55; chip.inputs["From Max"].default_value = 0.8
    L.new(v.outputs["Color"], chip.inputs["Value"])  # a share of the cells are stone chips
    mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"
    L.new(chip.outputs["Result"], mx.inputs[0]); mx.inputs[6].default_value = (0.075, 0.075, 0.078, 1); mx.inputs[7].default_value = (0.3, 0.29, 0.27, 1)  # (v2) lighter: v1 read black
    dust = N.new("ShaderNodeTexNoise"); dust.inputs["Scale"].default_value = 5.0
    L.new(tc.outputs["Object"], dust.inputs["Vector"])
    md = N.new("ShaderNodeMix"); md.data_type = "RGBA"
    L.new(dust.outputs["Fac"], md.inputs[0]); L.new(mx.outputs[2], md.inputs[6]); md.inputs[7].default_value = (0.16, 0.155, 0.15, 1)
    md.inputs[0].default_value = 0.35
    c, ao = K._ao_mix(N, L, md.outputs[2], (0.01, 0.01, 0.01), 0.04)
    L.new(c, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.92
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.5; bump.inputs["Distance"].default_value = 0.004
    L.new(v.outputs["Distance"], bump.inputs["Height"]); L.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


def road_paint(name, col):
    """Road paint, worn: the colour broken by noise down to the asphalt where traffic wore it off."""
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    nz = N.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 30.0; nz.inputs["Detail"].default_value = 6
    L.new(tc.outputs["Object"], nz.inputs["Vector"])
    w = N.new("ShaderNodeMapRange"); w.inputs["From Min"].default_value = 0.24; w.inputs["From Max"].default_value = 0.3  # less worn off
    L.new(nz.outputs["Fac"], w.inputs["Value"])
    mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"
    L.new(w.outputs["Result"], mx.inputs[0]); mx.inputs[6].default_value = (0.05, 0.05, 0.05, 1); mx.inputs[7].default_value = (*col, 1)
    L.new(mx.outputs[2], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.75
    return m


def hivis(name, col=(0.8, 0.22, 0.02)):
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    nz = N.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 4.0; nz.inputs["Detail"].default_value = 5
    L.new(tc.outputs["Object"], nz.inputs["Vector"])
    mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"
    L.new(nz.outputs["Fac"], mx.inputs[0]); mx.inputs[6].default_value = (*col, 1)
    mx.inputs[7].default_value = (col[0] * 0.6, col[1] * 0.55, col[2] * 0.5, 1)  # grime
    c, ao = K._ao_mix(N, L, mx.outputs[2], (0.08, 0.03, 0.01), 0.08)
    L.new(c, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.85
    wv = N.new("ShaderNodeTexWave"); wv.inputs["Scale"].default_value = 140.0
    L.new(tc.outputs["Object"], wv.inputs["Vector"])
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.2; bump.inputs["Distance"].default_value = 0.002
    L.new(wv.outputs["Fac"], bump.inputs["Height"]); L.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


ASPHALT = asphalt("asphalt")
YELLOW = road_paint("line_yellow_paint", (0.95, 0.68, 0.05))
WHITE = road_paint("line_white_paint", (0.88, 0.88, 0.84))
TAR = K.simple("tar_patch", (0.012, 0.012, 0.013), 0.3)
HOOD_M = hivis("work_hood", (0.035, 0.035, 0.038))  # (v1) charcoal: an orange hood under orange cones read as a pumpkin
TAPE = hivis("hivis_tape", (0.8, 0.22, 0.02))
BAND = K.glow("fxG_reflective", (0.9, 0.95, 1.0), 0.6, base=(0.55, 0.57, 0.6))
CATSEYE = K.glow("fxG_catseye", (1.0, 0.85, 0.5), 1.5, base=(0.7, 0.55, 0.2))
STUD_BODY = K.steel("stud_body", (0.25, 0.25, 0.26), heat=0.0, rust=0.2, rough=0.5)
STRAP = K.rubber("strap_rubber", (0.03, 0.03, 0.03))
STEEL = K.steel("steel", (0.25, 0.25, 0.25), heat=0.0, rust=0.35)
CONE = K.simple("cone_orange", (0.85, 0.2, 0.02), 0.55)
CONE_W = K.simple("cone_white", (0.8, 0.8, 0.78), 0.5)
CONE_BASE = K.simple("cone_base", (0.03, 0.03, 0.03), 0.7)
WEED = K.simple("weed", (0.12, 0.22, 0.04), 0.7)
DARK = K.simple("hood_inside", (0.008, 0.008, 0.009), 0.95)

FACE_C, FACE_R = (0, -0.18, 0.28), (0.62, 0.82, 0.86)
POTHOLE = (0.3, 0.02, 0.1)  # (x, z, r) on the wearer's left cheek (+x)
CRACKS = [[(-0.05, 0.95), (-0.12, 0.7), (-0.08, 0.5), (-0.2, 0.35)], [(0.42, 0.62), (0.3, 0.45), (0.33, 0.12)],
          [(-0.45, 0.2), (-0.28, 0.05), (-0.3, -0.2), (-0.15, -0.38)], [(0.1, -0.45), (0.18, -0.25), (0.3, -0.08)],
          [(-0.38, 0.75), (-0.25, 0.62)], [(0.2, 0.85), (0.28, 0.7)]]


def face_out(P):
    return sd_ellipsoid(P, FACE_C, FACE_R)


def outline(P):
    x, z = P[..., 0], P[..., 2]
    w = 0.56 - 0.16 * np.clip(-(z - 0.05) / 0.55, 0, 1)
    return (np.sqrt((x / w) ** 2 + ((z - 0.24) / 0.8) ** 2) - 1.0) * 0.5


def seg2(P, a, b):
    q = np.stack([P[..., 0], P[..., 2]], -1)
    a = np.array(a); b = np.array(b)
    ab = b - a
    t = np.clip(((q - a) @ ab) / (ab @ ab), 0, 1)
    return np.linalg.norm(q - (a + t[..., None] * ab), axis=-1)


def crack_d(P):
    d = 9.0
    for c in CRACKS:
        for a, b in zip(c[:-1], c[1:]):
            d = np.minimum(d, seg2(P, a, b))
    return d


def shell(P):
    fo = face_out(P)
    d = np.maximum(fo, -(fo + 0.06))
    d = np.maximum(d, outline(P))
    d = np.maximum(d, P[..., 1] + 0.12)
    rim = np.sqrt(outline(P) ** 2 + (fo + 0.03) ** 2) - 0.035
    d = smin(d, np.maximum(rim, P[..., 1] + 0.1), 0.02)
    d = smin(d, sd_capsule(P, (0, -0.99, 0.62), (0, -0.82, 1.0), 0.04), 0.06)
    for s in (-1, 1):
        d = smin(d, np.maximum(sd_ellipsoid(P, (s * 0.21, -0.92, 0.42), (0.17, 0.2, 0.1)), fo - 0.03), 0.04)
    d = smin(d, sd_ellipsoid(P, (0, -1.0, 0.2), (0.07, 0.1, 0.13)), 0.05)
    d = smin(d, sd_ellipsoid(P, (0, -0.84, -0.4), (0.1, 0.05, 0.06)), 0.05)
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    h = 9.0
    for s in (-1, 1):
        q = np.stack([(x - s * 0.21) * math.cos(0.15 * s) - (z - 0.36) * math.sin(0.15 * s), (x - s * 0.21) * math.sin(0.15 * s) + (z - 0.36) * math.cos(0.15 * s)], -1)
        h = np.minimum(h, np.sqrt((q[..., 0] / 0.12) ** 2 + (q[..., 1] / 0.06) ** 2) * 0.06 - 0.06)
    for vx, vz in [(xx, zz) for xx in (-0.09, 0.0, 0.09) for zz in (-0.12, -0.22)]:
        h = np.minimum(h, np.sqrt((x - vx) ** 2 + (z - vz) ** 2) - 0.022)
    d = smax(d, -np.maximum(h, np.abs(y + 0.8) - 0.5), 0.006)
    # cracks: a narrow V-groove cut in from the surface, with a ragged edge
    cd = crack_d(P) - 0.009 - 0.004 * np.sin(x * 90.0 + z * 70.0)
    d = smax(d, -np.maximum(cd, -(fo + 0.028)), 0.004)
    # the pothole: a ragged bowl broken out of the left cheek, its floor showing the grey base course
    px, pz, pr = POTHOLE
    rr = np.sqrt((x - px) ** 2 + (z - pz) ** 2)
    ang = np.arctan2(z - pz, x - px)
    hole = rr - pr * (1.0 + 0.18 * np.sin(ang * 5.0) + 0.1 * np.sin(ang * 11.0))
    d = smax(d, -np.maximum(hole, -(fo + 0.035)), 0.01)
    return d


m_obj = K.sdf_mesh("mask", shell, (-0.72, -1.15, -0.62), (0.72, 0.0, 1.1), 0.008, ASPHALT)


# ------------------------------------------------------------------ painted lines (thin layers lying on the shell)
def paint_layer(P, region):
    fo = face_out(P)
    return np.maximum(np.maximum(region, np.maximum(fo - 0.004, -(fo + 0.012))), P[..., 1] + 0.45)


def centre_lines(P):
    x, z = P[..., 0], P[..., 2]
    d = 9.0
    for s in (-1, 1):
        d = np.minimum(d, np.abs(x - s * 0.05) - 0.025)  # (v2) wider
    d = np.maximum(d, np.maximum(z - 1.02, -0.5 - z))
    d = np.maximum(d, -(crack_d(P) - 0.014))  # broken where the cracks cross
    return d


def edge_lines(P):
    o = outline(P)
    return np.maximum(np.abs(o + 0.04) - 0.016, -(crack_d(P) - 0.014))


K.sdf_mesh("line_centre", lambda P: np.maximum(paint_layer(P, centre_lines(P)), -face_out(P) - 0.0 if False else paint_layer(P, centre_lines(P))),
           (-0.14, -1.15, -0.55), (0.14, -0.5, 1.08), 0.004, YELLOW)
K.sdf_mesh("line_edge", lambda P: paint_layer(P, edge_lines(P)), (-0.62, -1.12, -0.6), (0.62, -0.3, 1.08), 0.004, WHITE)
# a black tar patch beside the pothole
K.sdf_mesh("patch_tar", lambda P: paint_layer(P, np.maximum(np.abs(P[..., 0] - 0.12) - 0.1, np.abs(P[..., 2] + 0.22) - 0.07)),
           (-0.05, -1.12, -0.35), (0.3, -0.5, -0.1), 0.004, TAR)

# grey base course in the pothole's floor, with loose chips
for k in range(10):
    a = RNG.uniform(0, 2 * math.pi); rr = RNG.uniform(0, POTHOLE[2] * 0.7)
    x0 = POTHOLE[0] + rr * math.cos(a); z0 = POTHOLE[1] + rr * math.sin(a)
    loc, n = K.ray_onto(m_obj, Vector((x0, -2.0, z0)), Vector((0, 1, 0)))
    if loc:
        K.ball("chip", RNG.uniform(0.012, 0.02), tuple(loc + n * 0.006), ASPHALT, (1.2, 0.9, 1.0), 8)

# weeds growing out of two cracks
for (x0, z0) in ((-0.12, 0.7), (-0.3, -0.2), (0.3, 0.12)):
    loc, n = K.ray_onto(m_obj, Vector((x0, -2.0, z0)), Vector((0, 1, 0)))
    if not loc:
        continue
    for k in range(6):
        d = (n + Vector((RNG.uniform(-0.6, 0.6), RNG.uniform(-0.2, 0.2), RNG.uniform(0.2, 0.9)))).normalized()
        ln = RNG.uniform(0.06, 0.12)
        tip = loc + d * ln + Vector((0, 0, -0.02))
        K.loft("weed", lambda t, a=loc, b=tip, dd=d: a.lerp(b, t) + Vector((0, 0, 0.015 * math.sin(t * math.pi))), lambda t: 0.012 * (1 - t) + 0.001, 6, 6,
               mat=WEED, profile=lambda th, t: (1.0, 0.3))

# cat's-eye road studs on the brow
CATS = []
for x0 in (-0.2, 0.2):
    loc, n = K.ray_onto(m_obj, Vector((x0, -2.0, 0.78)), Vector((0, 1, 0)))
    if loc:
        b = K.box("stud_body", (0.1, 0.05, 0.03), tuple(loc + n * 0.012), (0, 0, 0), STUD_BODY, 0.01, 2)
        K.align(b, n)
        for s in (-1, 1):
            e = K.box("catseye", (0.025, 0.02, 0.022), tuple(loc + n * 0.02 + Vector((s * 0.026, 0, 0))), (0, 0, 0), CATSEYE, 0.004, 1)
            K.align(e, n)
        CATS.append(loc)


# ------------------------------------------------------------------ the hi-vis hood with reflective bands
def hood(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    th = np.arctan2(x, y)
    head = sd_ellipsoid(P, (0, 0.08, 0.36), (0.76, 0.9, 0.84))
    folds = 0.014 * np.sin(th * 5.0 + z * 2.0 + 0.7 * np.sin(th * 3.0)) * np.clip(0.9 - z, 0, 1) + 0.008 * np.sin(th * 11.0 - z * 4.0)  # soft, irregular (v0 ribbed)
    outer = head - (0.09 + folds)
    d = smin(outer, sd_capsule(P, (0, 0.1, -0.1), (0, 0.1, -0.92), 0.56 + 0.015 * np.sin(th * 9)), 0.15)  # solid, to the collar
    d = smax(d, -(z + 0.95), 0.03)
    w = 0.68 - 0.12 * np.clip(-(z - 0.05) / 0.55, 0, 1)
    open_ = (np.sqrt((x / w) ** 2 + ((z - 0.24) / 0.95) ** 2) - 1.0) * 0.5
    open_ = np.maximum(open_, -(z + 0.4))
    d = smax(d, -np.maximum(-open_, y + 0.2), 0.03)
    roll = np.sqrt(np.maximum(open_, -0.2) ** 2 + outer ** 2) - 0.04
    d = smin(d, np.maximum(roll, y + 0.2), 0.02)
    for s in (-1, 1):
        d = groove(d, np.where(y > -0.45, s * x - 0.17, 9.0), 0.012, 0.014, 0.004)
    return d


hood_o = K.sdf_mesh("hood", hood, (-1.0, -0.85, -1.0), (1.0, 1.25, 1.35), 0.012, HOOD_M)
K.ball("hood_inside", 0.62, (0, -0.1, 0.25), DARK, (1.0, 0.9, 1.25), 24)


def band_ring(zc, tilt, w=0.07):
    pts = []
    for a in np.linspace(-2.0, 2.0, 61):
        d_ = Vector((math.sin(a), math.cos(a), 0.0))
        loc, n = K.ray_onto(hood_o, Vector((0, 0.08, zc + tilt * math.cos(a))) + d_ * 3.0, -d_)
        if loc and loc.y > -0.42:
            pts.append(loc + n * 0.006)
    if len(pts) > 8:
        K.loft("band_tape", K.path_fn(pts), lambda t: w * 1.5, 120, 8, mat=TAPE, profile=lambda th, t: (0.1, 1.0))  # flat hi-vis tape
        n_pts = []
        for p in pts:
            q = p - Vector((0, 0.08, p.z))
            n_pts.append(p + q.normalized() * 0.014)
        K.loft("band_reflective", K.path_fn(n_pts), lambda t: w * 0.5, 120, 8, mat=BAND, profile=lambda th, t: (0.12, 1.0))  # its silver middle stripe


band_ring(0.62, 0.15)
band_ring(-0.25, -0.05)

# straps from studs on the mask's sides round the hood
STUDS = {}
for s in (-1, 1):
    for zz in (0.62, 0.05):
        loc, n = K.ray_onto(m_obj, Vector((s * 2.0, -0.45, zz)), Vector((-s, 0, 0)))
        if loc:
            K.bolt(loc, n, 0.03, STEEL)
            STUDS[(s, zz)] = loc + n * 0.01
for zz, tilt in ((0.4, 0.3), (0.05, -0.12)):
    pts = []
    for a in np.linspace(-1.0, 1.0, 41):
        ang = a * 1.95
        dirn = Vector((math.sin(ang), math.cos(ang), tilt * math.cos(ang) * 0.6)).normalized()
        loc, n = K.ray_onto(hood_o, Vector((0, 0.05, zz)) + dirn * 3.0, -dirn)
        if loc and loc.y > -0.4:
            pts.append(loc + n * 0.004)
    key = 0.62 if zz > 0.2 else 0.05
    if (-1, key) in STUDS and (1, key) in STUDS:
        sa, sb = (STUDS[(-1, key)], STUDS[(1, key)]) if pts and pts[0].x < 0 else (STUDS[(1, key)], STUDS[(-1, key)])
        pts = [sa] + pts + [sb]
    if len(pts) > 5:
        K.loft("strap", K.path_fn(pts), lambda t: 0.075, 80, 8, mat=STRAP, profile=lambda th, t: (0.35, 1.0))


# ------------------------------------------------------------------ the crown of five traffic cones
def cone(base, n, h=0.32, r=0.1):
    n = n.normalized()
    K.loft("cone_base", lambda t: base + n * (0.025 * t - 0.01), lambda t: r * 1.45, 3, 4, mat=CONE_BASE, profile=lambda th, t: (1.0, 1.0))
    for (t0, t1, mat) in ((0.0, 0.3, CONE), (0.3, 0.45, CONE_W), (0.45, 0.62, CONE), (0.62, 0.74, CONE_W), (0.74, 1.0, CONE)):
        K.loft("cone", lambda t, t0=t0, t1=t1: base + n * (0.02 + h * (t0 + (t1 - t0) * t)),
               lambda t, t0=t0, t1=t1: r * (1.0 - 0.82 * (t0 + (t1 - t0) * t)) + 0.006, 4, 20, mat=mat)


for k in range(5):  # (v1) a ring round the crown, one cone at the front (v0's row read as a mohawk)
    th = 2 * math.pi * k / 5
    d_ = Vector((math.sin(th) * math.sin(0.6), -math.cos(th) * math.sin(0.6), math.cos(0.6)))
    loc, n = K.ray_onto(hood_o, Vector((0, 0.1, 0.42)) + d_ * 3.0, -d_)
    if loc:
        tilt = (n * 0.35 + Vector((0, 0, 1.0))).normalized()  # upright, leaning out a little
        cone(loc, tilt, 0.4, 0.12)


if K.GAME:
    raise SystemExit(0)

K.stage(head=False)
K.shoot_views("asphalt_king")
print("ok")

# Phantom Protocol mask (loot mask 37, diary/DECISIONS_SKINS.md C37 "smooth black Payday with animated circuit
# patterns", plan in diary/MASK_PLANS_DROPS.md 37): a smooth black glass face with circuitry under its surface.
# FRONT = the base-2 heister face in gloss black, circuit traces (fxG_) in right angles and 45-degree bends from the
# brow and temples over the cheeks, ending in pads and small chips; dark eye holes with lit rims (fxR_); a glitch band
# across the eyes (fxB_ = the slice the game jumps sideways). SIDE = traces wrapping onto a matte black techwear hood.
# BACK = the hood's seams lit as traces, a ribbed data cable plugged into a socket at the nape.
# Run: python3 tools/blender/mask_phantom_protocol.py <out dir> [all | 34,front,side,back]   (env RES / SPP)
# Game build: python3 tools/blender/mask_bake.py phantom_protocol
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
SC = K.setup(371)
RNG = random.Random(37)
BAKE_ONLY = ("trace", "pad", "chip")  # thin traces, pads and chips baked onto the face and hood


def black_glass(name, base=(0.006, 0.007, 0.009)):
    """Gloss black glass over a matte under-layer: a clear coat with mirror highlights."""
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    c, ao = K._ao_mix(N, L, K._const(N, base), (0.002, 0.002, 0.003), 0.05)
    L.new(c, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.35
    b.inputs["Coat Weight"].default_value = 1.0
    b.inputs["Coat Roughness"].default_value = 0.03
    return m


def techwear(name, col=(0.02, 0.021, 0.024)):
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    wv = N.new("ShaderNodeTexWave"); wv.inputs["Scale"].default_value = 120.0; wv.bands_direction = "DIAGONAL"
    L.new(tc.outputs["Object"], wv.inputs["Vector"])
    c, ao = K._ao_mix(N, L, K._const(N, col), (0.004, 0.004, 0.005), 0.08)
    L.new(c, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.7
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.15; bump.inputs["Distance"].default_value = 0.002
    L.new(wv.outputs["Fac"], bump.inputs["Height"]); L.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


GLASS = black_glass("black_glass")
GLITCH = black_glass("fxB_glitch_glass")  # the band across the eyes: same look, the part that jumps
HOOD_M = techwear("techwear")
TRACE = K.glow("fxG_trace", (0.2, 0.85, 1.0), 1.6, base=(0.06, 0.25, 0.3))
CHIP = K.simple("chip_body", (0.02, 0.02, 0.022), 0.3)
RIM = K.glow("fxR_eye_rim", (0.6, 0.95, 1.0), 2.5, base=(0.2, 0.35, 0.4))
HOLE = K.simple("eye_hole", (0.003, 0.003, 0.004), 0.9)
METAL = K.steel("socket_metal", (0.2, 0.2, 0.22), heat=0.0, rust=0.0, rough=0.25)
CABLE = K.rubber("cable", (0.02, 0.02, 0.02))

EYES = [(s * 0.28, -0.97, 0.27) for s in (-1, 1)]
BAND_Z = (0.17, 0.36)  # the glitch slice's bottom and top


def face(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    d = sd_ellipsoid(P, (0, 0.02, 0.2), (0.8, 0.94, 0.84))
    d = smax(d, y - 0.86, 0.2)
    d = smin(d, sd_ellipsoid(P, (0, -0.36, -0.28), (0.6, 0.64, 0.52)), 0.25)
    d = smin(d, sd_ellipsoid(P, (0, -0.8, -0.5), (0.21, 0.16, 0.16)), 0.14)
    d = smax(d, -y - 1.0, 0.16)
    for s in (-1, 1):
        d = smin(d, sd_capsule(P, (s * 0.08, -0.975, 0.43), (s * 0.42, -0.86, 0.45), 0.032), 0.08)  # level, calm brows
        d = smin(d, sd_ellipsoid(P, (s * 0.45, -0.76, 0.05), (0.21, 0.16, 0.12)), 0.1)
        q = P - np.array(EYES[0 if s < 0 else 1])
        d = smax(d, -sd_ellipsoid(q, (0, 0, 0), (0.12, 0.3, 0.045)), 0.01)  # narrow level eye holes
    d = smin(d, sd_capsule(P, (0, -0.98, 0.33), (0, -1.1, 0.07), 0.045), 0.05)
    d = smin(d, sd_ellipsoid(P, (0, -0.9, -0.2), (0.27, 0.12, 0.16)), 0.12)
    d = groove(d, np.where((np.abs(x) < 0.14) & (y < -0.85), z + 0.2, 9.0), 0.01, 0.006, 0.0)  # a flat closed mouth line
    d = smin(d, sd_capsule(P, (0, 0.1, -0.5), (0, 0.12, -0.95), 0.5), 0.2)
    d = smax(d, -(z + 0.97), 0.03)
    edge = np.where(y < 0.2, y - (-0.42 + 0.22 * np.clip((0.55 - z) / 1.3, 0.0, 1.0)), 9.0)
    return groove(d, edge, 0.014, 0.014, -0.022)


def band(P):
    """The glitch slice: the front of the face between BAND_Z, a hair inside so the two parts don't overlap."""
    z, y = P[..., 2], P[..., 1]
    slab = np.maximum(BAND_Z[0] + 0.004 - z, z - BAND_Z[1] + 0.004)
    return np.maximum(np.maximum(face(P), slab), y + 0.62)


def plate(P):
    """(v1) only the face plate is glass, cut off behind the rim (v0 glassed the whole head: a black light bulb)."""
    return smax(face(P), P[..., 1] + 0.2 - 0.25 * np.clip(-(P[..., 2] + 0.2), 0, 1), 0.02)


def face_cut(P):
    z, y = P[..., 2], P[..., 1]
    slab = np.maximum(BAND_Z[0] - z, z - BAND_Z[1])
    return np.maximum(plate(P), -np.maximum(slab, y + 0.62))


face_o = K.sdf_mesh("face", face_cut, (-0.95, -1.25, -1.0), (0.95, 1.1, 1.2), 0.011, GLASS)
band_o = K.sdf_mesh("glitch_band", band, (-0.9, -1.25, 0.1), (0.9, -0.55, 0.42), 0.006, GLITCH)
for e in EYES:
    K.ball("eye_dark", 0.1, (e[0], -0.85, e[2]), HOLE, (1.25, 1.0, 0.45), 16)
    ring = [Vector((e[0] + 0.125 * math.cos(a), -0.965 + 0.02 * math.cos(a) ** 2, e[2] + 0.048 * math.sin(a))) for a in np.linspace(0, 2 * math.pi, 33)]
    K.tube("eye_rim", ring, 0.009, RIM, res=3)


# ------------------------------------------------------------------ circuit traces: right angles and 45s, pads and chips
def on_face(x, z):
    best = None
    for o in (face_o, band_o):
        loc, n = K.ray_onto(o, Vector((x, -2.0, z)), Vector((0, 1, 0)))
        if loc and (best is None or loc.y < best[0].y):
            best = (loc, n)
    return best if best and best[0].y < -0.5 else (None, None)


def near_eye(x, z):
    return any(abs(x - e[0]) < 0.17 and abs(z - e[2]) < 0.09 for e in EYES)


DIRS = [(0, -1), (0.7071, -0.7071), (1, 0), (0.7071, 0.7071), (0, 1), (-0.7071, 0.7071), (-1, 0), (-0.7071, -0.7071)]


def bus(x, z, di, steps, lanes=3, gap=0.034):
    """(v1) a bus of parallel traces following one route of 45-degree turns (v0's single random traces read as sticks)."""
    route = []
    d = di
    for i in range(steps):
        route.append(d)
        if i > 2 and RNG.random() < 0.2:
            d2 = (d + RNG.choice((-1, 1))) % 8
            if DIRS[d2][1] <= 0.5:
                d = d2
    for lane in range(lanes):
        off = (lane - (lanes - 1) / 2) * gap
        px, pz = DIRS[(di + 2) % 8]
        lx, lz = x + px * off, z + pz * off
        pts = []
        for i, dd in enumerate(route):
            if near_eye(lx, lz):
                break
            loc, n = on_face(lx, lz)
            if loc is None:
                break
            pts.append(loc + n * 0.003)
            step = 0.03 * (1.0 + (0.4 if dd % 2 else 0.0) * (lane - (lanes - 1) / 2) * 0.0)
            lx += DIRS[dd][0] * step; lz += DIRS[dd][1] * step
        if len(pts) > 2:
            K.tube("trace", pts, 0.0065, TRACE, res=3)
            K.ball("pad", 0.019, tuple(pts[-1]), TRACE, (1, 0.35, 1), 10)
            K.ball("pad", 0.012, tuple(pts[0]), TRACE, (1, 0.35, 1), 8)


for (x0, z0, di, st, ln) in ((0.0, 0.8, 0, 9, 3), (-0.2, 0.76, 7, 12, 3), (0.2, 0.76, 1, 12, 3), (-0.42, 0.62, 0, 10, 2),
                             (0.42, 0.62, 0, 10, 2), (-0.55, 0.4, 0, 18, 3), (0.55, 0.4, 0, 18, 3), (-0.36, 0.12, 1, 10, 2),
                             (0.36, 0.12, 7, 10, 2), (-0.16, 0.1, 0, 10, 2), (0.16, 0.1, 0, 10, 2), (0.0, -0.3, 0, 6, 3),
                             (-0.2, -0.24, 1, 10, 2), (0.2, -0.24, 7, 10, 2), (-0.5, -0.05, 1, 12, 2), (0.5, -0.05, 7, 12, 2),
                             (-0.1, -0.42, 0, 5, 2), (0.1, -0.42, 0, 5, 2)):  # (v2) the chin and jaw too
    bus(x0, z0, di, st, ln)
for (x0, z0, w, h) in ((-0.22, 0.6, 0.08, 0.06), (0.3, -0.02, 0.07, 0.07), (-0.34, -0.12, 0.06, 0.05), (0.0, 0.0, 0.05, 0.04)):
    loc, n = on_face(x0, z0)
    if loc:
        c = K.box("chip", (w, h, 0.016), tuple(loc + n * 0.006), (0, 0, 0), CHIP, 0.004, 1)
        K.align(c, n)
        for k in range(4):  # little legs either side
            for sg in (-1, 1):
                leg = K.box("pad", (0.008, 0.006, 0.01), tuple(loc + n * 0.004 + Vector((sg * (w * 0.5 + 0.008), 0, -h * 0.4 + h * 0.27 * k))), (0, 0, 0), TRACE, 0.0, 1)
                K.align(leg, n)


# ------------------------------------------------------------------ the techwear hood behind the face plate
def hood(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    th = np.arctan2(x, y)
    head = sd_ellipsoid(P, (0, 0.12, 0.3), (0.86, 0.93, 0.9))
    folds = 0.012 * np.sin(th * 5.0 + z * 2.0) * np.clip(0.8 - z, 0, 1)
    d = head - folds
    d = smin(d, sd_capsule(P, (0, 0.12, -0.2), (0, 0.12, -0.95), 0.56), 0.18)
    d = smax(d, -(z + 0.96), 0.03)
    d = smax(d, -0.3 + 0.12 * np.clip(z - 0.6, 0, 1) - y, 0.04)  # open at the front, behind the plate's rim (v1: the sign kept only the front)
    for s in (-1, 1):  # panel seams: over the crown and down the sides behind the ears
        d = groove(d, np.where(y > -0.36, s * x - 0.2, 9.0), 0.01, 0.012, 0.004)
        d = groove(d, np.where(z > -0.6, y - 0.25 + 0.15 * z, -9.0) * (s * x > 0.3), 0.008, 0.01, 0.003)
    return d


hood_o = K.sdf_mesh("hood", hood, (-1.0, -0.6, -1.0), (1.0, 1.1, 1.25), 0.012, HOOD_M)


def seam_trace(fn, n_pts=40):
    pts = []
    for i in range(n_pts):
        o, dvec = fn(i / (n_pts - 1))
        loc, n = K.ray_onto(hood_o, o, dvec)
        if loc:
            pts.append(loc + n * 0.004)
    if len(pts) > 3:
        K.tube("trace", pts, 0.007, TRACE, res=3)


for s in (-1, 1):  # traces run along both crown seams from the temples to the nape
    seam_trace(lambda t, s=s: (Vector((s * 0.215, -0.3 + 1.6 * t, 3.0)), Vector((0, 0, -1))) if t < 0.55 else
               (Vector((s * 0.215, 3.0, 1.0 - 2.2 * (t - 0.55))), Vector((0, -1, 0))))

# the data socket at the nape and its ribbed cable down to the collar
loc, n = K.ray_onto(hood_o, Vector((0, 2.0, -0.2)), Vector((0, -1, 0)))
if loc:
    s_ = K.box("socket", (0.2, 0.14, 0.05), tuple(loc + n * 0.02), (0, 0, 0), METAL, 0.012, 2)
    K.align(s_, n)
    K.loft("plug", lambda t: loc + n * (0.04 + 0.08 * t), lambda t: 0.06 - 0.01 * t, 6, 16, mat=METAL)
    K.ball("socket_led", 0.012, tuple(loc + n * 0.05 + Vector((0.07, 0, 0.04))), TRACE, (1, 1, 1), 8)
    cab = [loc + n * 0.12, loc + n * 0.2 + Vector((0.05, 0, -0.1)), loc + n * 0.14 + Vector((0.14, 0, -0.32)), loc - n * 0.04 + Vector((0.18, 0, -0.46))]  # (v2) loops back into the hood (v1 hung like a tail)
    K.loft("cable", K.path_fn(K.smooth_path(cab, 30)), lambda t: 0.04 * (1.0 + 0.12 * math.sin(t * 2 * math.pi * 18)), 160, 12, mat=CABLE)

if K.GAME:
    raise SystemExit(0)

K.stage(head=False)
K.shoot_views("phantom_protocol")
print("ok")

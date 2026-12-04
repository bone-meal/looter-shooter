# Razor Maw mask (loot mask 34, diary/DECISIONS_SKINS.md C34 "animalistic with exposed metal teeth that occasionally
# grind", plan in diary/MASK_PLANS_DROPS.md 34): a scarred, hairless scavenger's head (a hyena-like beast of our own)
# whose lips were cut away to bare a bolted steel jaw of razor teeth.
# FRONT = a short heavy muzzle with a flat dark nose, a steel bar of serrated teeth bolted under it, a steel lower jaw
# (fxB_ = the part the game grinds side to side) a little open, small deep-set eyes with a faint red light (fxR_),
# scars and crude stitches. SIDE = the jaw's hinge bracket and a short ram up the cheek, short torn ears, heavy jowls.
# BACK = the hide to the collar, a ridge of steel studs down the back of the head, a stitched seam.
# Run: python3 tools/blender/mask_razor_maw.py <out dir> [all | 34,front,side,back]   (env RES / SPP)
# Game build: python3 tools/blender/mask_bake.py razor_maw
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
SC = K.setup(341)
RNG = random.Random(34)


def hide(name, col=(0.15, 0.125, 0.105)):
    """Leathery hairless hide: grey-brown, a wrinkled grain (voronoi + noise relief), darker in the creases, mottled."""
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    v = N.new("ShaderNodeTexVoronoi"); v.inputs["Scale"].default_value = 45.0
    L.new(tc.outputs["Object"], v.inputs["Vector"])
    wr = N.new("ShaderNodeTexNoise"); wr.inputs["Scale"].default_value = 9.0; wr.inputs["Detail"].default_value = 8
    L.new(tc.outputs["Object"], wr.inputs["Vector"])
    hh = N.new("ShaderNodeMath"); hh.operation = "MULTIPLY_ADD"; hh.inputs[1].default_value = 0.5
    L.new(v.outputs["Distance"], hh.inputs[0]); L.new(wr.outputs["Fac"], hh.inputs[2])
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.45; bump.inputs["Distance"].default_value = 0.005
    L.new(hh.outputs[0], bump.inputs["Height"]); L.new(bump.outputs["Normal"], b.inputs["Normal"])
    mot = N.new("ShaderNodeTexNoise"); mot.inputs["Scale"].default_value = 3.0; mot.inputs["Detail"].default_value = 5
    L.new(tc.outputs["Object"], mot.inputs["Vector"])
    mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"
    L.new(mot.outputs["Fac"], mx.inputs[0])
    mx.inputs[6].default_value = (col[0] * 0.7, col[1] * 0.68, col[2] * 0.68, 1)
    mx.inputs[7].default_value = (col[0] * 1.3, col[1] * 1.2, col[2] * 1.15, 1)
    c, ao = K._ao_mix(N, L, mx.outputs[2], (0.025, 0.018, 0.015), 0.07)
    L.new(c, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.62
    return m


HIDE = hide("hide", (0.085, 0.075, 0.066))
NOSE = K.simple("nose_pad", (0.02, 0.018, 0.018), 0.35)
GUM = K.simple("gum", (0.085, 0.018, 0.02), 0.5)
THROAT = K.simple("throat_dark", (0.03, 0.006, 0.008), 0.6)
STEEL = K.steel("jaw_steel", base=(0.34, 0.345, 0.36), heat=0.25, rust=0.35, rough=0.3)
JAW = K.steel("fxB_jaw", base=(0.34, 0.345, 0.36), heat=0.25, rust=0.35, rough=0.3)  # the lower jaw: the part that grinds
THREAD = K.simple("thread", (0.04, 0.03, 0.02), 0.8)
EYE = K.glow("fxR_eye", (1.0, 0.12, 0.05), 3.0, base=(0.12, 0.01, 0.0))
EYE_DARK = K.simple("eye_dark", (0.004, 0.003, 0.003), 0.15)

M0 = np.array([0.0, -0.55, 0.22]); M1 = np.array([0.0, -1.42, 0.06])  # the heavy muzzle's axis (v2 longer: v1 read as a pig)
R0 = (0.3, 0.27); R1 = (0.17, 0.17)  # (v2) narrower and blunter, deep to the end (v1 read as a bear)


def along(P, a, b):
    ax = b - a
    return np.clip(((P - a) @ ax) / (ax @ ax), 0.0, 1.0)


def wedge(P, a, b, r0, r1, p=3.0):
    t = along(P, a, b)
    c = a + (b - a) * t[..., None]
    rx = r0[0] + (r1[0] - r0[0]) * t
    rz = r0[1] + (r1[1] - r0[1]) * t
    q = P - c
    se = (np.abs(q[..., 0] / rx) ** p + np.abs(q[..., 2] / rz) ** p) ** (1.0 / p)
    d = (se - 1.0) * np.minimum(rx, rz)
    ax = (b - a) / np.linalg.norm(b - a)
    d = np.maximum(d, -((P - a) @ ax) - 0.05)
    return np.maximum(d, (P - b) @ ax - 0.03)


def head(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    d = sd_ellipsoid(P, (0, 0.08, 0.22), (0.72, 0.88, 0.76))  # a skull sloping back from the brow
    d = smax(d, y - 0.86, 0.2)
    d = smin(d, wedge(P, M0, M1, R0, R1), 0.16)  # short, broad muzzle
    d = smin(d, sd_ellipsoid(P, (0, -1.43, 0.13), (0.15, 0.08, 0.11)), 0.04)  # the big flat nose pad on the blunt end
    for s in (-1, 1):
        d = smax(d, -sd_ellipsoid(P, (s * 0.06, -1.51, 0.12), (0.034, 0.04, 0.026)), 0.01)  # nostrils
        d = smin(d, sd_capsule(P, (s * 0.08, -0.8, 0.47), (s * 0.46, -0.62, 0.5), 0.085), 0.1)  # heavy brow, low over the eyes
        d = smax(d, -sd_ellipsoid(P, (s * 0.3, -0.8, 0.38), (0.11, 0.08, 0.065)), 0.035)  # small deep-set eyes
        d = smin(d, sd_ellipsoid(P, (s * 0.47, -0.32, -0.15), (0.27, 0.3, 0.3)), 0.16)  # heavy jowls, back from the teeth
    d = d + 0.008 * np.sin(z * 55.0 + 2.0 * np.sin(x * 9.0)) * np.clip((-0.6 - y) * 3.0, 0, 1) * (z > 0.0)  # wrinkles over the muzzle
    # scars: a raked groove over the brow and one down the right cheek
    d = groove(d, np.where((z > 0.4) & (y < -0.3), (x * 0.5 + (z - 0.62)) * 1.0, -9.0), 0.012, 0.018)
    d = groove(d, np.where((x < -0.25) & (y < -0.3) & (z > -0.3), (z - 0.3 + 0.9 * (x + 0.25)) * 0.8, -9.0), 0.01, 0.016)
    for k in range(9):  # (v2) a sagittal crest from the brow back over the skull (v1's skull was a smooth dome)
        a0 = -0.55 + 0.27 * k; a1 = a0 + 0.27
        r = 0.06 if k < 6 else 0.06 - 0.012 * (k - 5)
        p0 = (0.0, 0.08 + 0.86 * math.sin(a0), 0.22 + 0.74 * math.cos(a0))
        p1 = (0.0, 0.08 + 0.86 * math.sin(a1), 0.22 + 0.74 * math.cos(a1))
        d = smin(d, sd_capsule(P, p0, p1, r), 0.06)
    d = smin(d, sd_capsule(P, (0, 0.62, 0.0), (0, 0.6, -0.7), 0.075), 0.12)  # a ridge down the nape where a mane would grow
    d = smin(d, sd_capsule(P, (0, 0.1, -0.35), (0, 0.12, -0.95), 0.52), 0.2)  # neck to the collar
    d = groove(d, np.where(y > 0.2, x, 9.0), 0.008, 0.01)  # the stitched seam down the back
    return smax(d, -(z + 0.97), 0.03)


face = K.sdf_mesh("head", head, (-0.95, -1.45, -1.0), (0.95, 1.0, 1.15), 0.011, HIDE)

# ------------------------------------------------------------------ the jaw: a horseshoe of steel teeth above, the steel lower jaw below
Y0, D, WX = -0.5, 0.86, 0.26


def shoe(u, z, wx=WX, dd=D):
    """A point on the horseshoe (u -1..1, 0 = the front)."""
    return Vector((wx * math.sin(u * math.pi / 2), Y0 - dd * math.cos(u * math.pi / 2), z))


K.ball("throat", 0.3, (0, -0.92, -0.22), THROAT, (0.9, 1.6, 0.5), 16)  # dark inside between the jaws
gum = [shoe(u, -0.045) for u in np.linspace(-1, 1, 41)]
K.tube("gum", gum, 0.036, GUM, res=4)  # the gums the lips were cut back to
bar = [shoe(u, -0.075, WX * 1.02, D * 1.01) for u in np.linspace(-1, 1, 41)]
K.loft("tooth_bar", K.path_fn(bar), lambda t: 0.04, 80, 12, mat=STEEL, profile=lambda th, t: (0.6, 1.0))
for u in np.linspace(-0.9, 0.9, 7):  # bolts along the bar
    p = shoe(u, -0.07, WX * 1.02 + 0.03, D * 1.01 + 0.03)
    n = (p - Vector((0, Y0, p.z))).normalized()
    K.bolt(p, n, 0.016, STEEL)


def tooth(base, n_out, down, h, w, mat):
    """A flat serrated blade tooth (triangle) standing from `base` along `down`, its flat facing `n_out`."""
    down = down.normalized()
    side = n_out.cross(down).normalized()
    K.loft("tooth", lambda t: base + down * (h * t), lambda t: w * (1.0 - t) ** 1.1 + 0.002, 8, 8, mat=mat,
           profile=lambda th, t: (1.0, 0.28))


N_TEETH = 13


def saw_band(P, z_root, h, up, n, phase, half_t=0.024, span=0.93, shrink=1.0):
    """(v2) a row of teeth as ONE solid serrated band round the horseshoe (v1's separate thin teeth were eaten by the
    game mesh's decimate): its root edge at z_root, tooth tips h away (down for the upper row, up for the lower)."""
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    wx, dd = WX * shrink, D * shrink
    qx = x / wx; qy = -(y - Y0) / dd
    rho = np.sqrt(qx ** 2 + qy ** 2)
    a = np.arctan2(qx, np.maximum(qy, -0.2))  # 0 = the front
    u = a / (math.pi / 2)
    rad = (rho - 1.0) * (wx * np.abs(np.sin(a)) + dd * np.abs(np.cos(a)))
    k = u * (n - 1) / (2 * span) + 0.5 + phase
    saw = np.abs(k - np.floor(k) - 0.5) * 2.0  # 1 at a tooth's middle, 0 between teeth
    hh = h * np.where(np.abs(u) < 0.5, 1.0, 0.75)
    if up:
        edge = z_root + hh * saw
        dz = np.maximum(z_root - z, z - edge)
    else:
        edge = z_root - hh * saw
        dz = np.maximum(z - z_root, edge - z)
    d = np.maximum(np.abs(rad) - half_t, dz)
    d = np.maximum(d, np.abs(u) - span)
    return np.maximum(d, -(qy + 0.05))


K.sdf_mesh("teeth_upper", lambda P: saw_band(P, -0.07, 0.16, False, N_TEETH, 0.0, 0.026, 0.93, 0.99),
           (-0.4, -1.45, -0.32), (0.4, -0.35, -0.02), 0.005, STEEL)


# the steel lower jaw: a horseshoe mandible, arms back to the hinge, its teeth standing up between the upper ones
JZ = -0.44
mand = [shoe(u, JZ, WX * 1.0, D * 0.97) for u in np.linspace(-1, 1, 41)]
for s in (-1, 1):  # the arms back to the hinges
    arm = [shoe(s, JZ, WX, D * 0.97) + Vector((s * 0.06 * k, 0.07 * k, 0.03 * k)) for k in range(1, 4)]
    if s < 0:
        mand = list(reversed(arm)) + mand
    else:
        mand = mand + arm
K.loft("mandible", K.path_fn(K.smooth_path(mand, 80)), lambda t: 0.06, 160, 12, mat=JAW, profile=lambda th, t: (0.55, 1.0))
K.sdf_mesh("teeth_lower", lambda P: saw_band(P, JZ + 0.02, 0.15, True, N_TEETH, 0.5, 0.024, 0.9, 0.96),
           (-0.4, -1.42, -0.5), (0.4, -0.35, -0.2), 0.005, JAW)
K.box("chin_plate", (0.22, 0.05, 0.1), tuple(shoe(0, JZ - 0.02, WX, D * 0.97 + 0.04)), (0, 0, 0), JAW, 0.012)
for sx in (-0.07, 0.07):
    K.bolt(shoe(0, JZ - 0.02, WX, D * 0.97 + 0.07) + Vector((sx, 0, 0)), Vector((0, -1, 0)), 0.015, JAW)

# hinge brackets on the jowls and a short ram up each cheek
for s in (-1, 1):
    hp = shoe(s, JZ, WX, D * 0.97) + Vector((s * 0.2, 0.22, 0.1))
    loc, n = K.ray_onto(face, hp + Vector((s * 1.0, 0, 0)), Vector((-s, 0, 0)))
    c = loc if loc else hp
    K.box("hinge_bracket", (0.06, 0.2, 0.16), tuple(c + Vector((s * 0.025, 0, 0))), (0, 0, 0), STEEL, 0.015)
    K.cyl("hinge_pin", 0.035, 0.1, tuple(c + Vector((s * 0.05, 0, 0))), (0, math.pi / 2, 0), STEEL, 16, bev=0.01)
    for dz in (-0.05, 0.05):
        K.bolt(c + Vector((s * 0.058, 0.06, dz)), Vector((s, 0, 0)), 0.014, STEEL)
    top = c + Vector((s * 0.02, 0.12, 0.42))
    tl, tn = K.ray_onto(face, top + Vector((s * 1.0, 0, 0)), Vector((-s, 0, 0)))
    if tl:
        top = tl + Vector((s * 0.06, 0, 0))
    K.tube("ram_cyl", [c + Vector((s * 0.07, 0.02, 0.06)), c.lerp(top, 0.6) + Vector((s * 0.07, 0, 0))], 0.04, STEEL, res=4)
    K.tube("ram_rod", [c.lerp(top, 0.55) + Vector((s * 0.07, 0, 0)), top], 0.018, STEEL, res=4)
    K.box("ram_mount", (0.06, 0.1, 0.08), tuple(top), (0, 0, 0), STEEL, 0.012)

# small deep-set eyes with a faint red light
for s in (-1, 1):
    K.ball("eye_dark", 0.07, (s * 0.3, -0.76, 0.38), EYE_DARK, (1.2, 0.8, 0.9), 16)
    K.ball("eye", 0.022, (s * 0.3, -0.83, 0.375), EYE, (1.3, 0.6, 0.8), 12)


# ------------------------------------------------------------------ crude stitches across the scars and down the back seam
def stitches(pts_fn, n, span=0.035):
    for i in range(n):
        p, nn, tg = pts_fn(i / max(1, n - 1))
        if p is None:
            continue
        side = nn.cross(tg).normalized()
        a = p + side * span + tg * 0.012; b = p - side * span - tg * 0.012
        K.tube("stitch", [a + nn * 0.004, p + nn * 0.012, b + nn * 0.004], 0.0075, THREAD, res=2)


def on_line(a, b, dirn):
    def f(t):
        q = a.lerp(b, t)
        loc, n = K.ray_onto(face, q - dirn * 1.5, dirn)
        return (loc, n, (b - a).normalized()) if loc else (None, None, None)
    return f


stitches(on_line(Vector((-0.42, -0.6, 0.88)), Vector((0.3, -0.9, 0.5)), Vector((0, 1, -0.5)).normalized()), 9)
stitches(on_line(Vector((-0.3, -0.95, 0.27)), Vector((-0.6, -0.6, -0.05)), Vector((0.6, 1, 0)).normalized()), 6)
stitches(on_line(Vector((0, 0.6, 0.95)), Vector((0, 0.75, -0.7)), Vector((0, -1, 0))), 16, 0.03)

# a ridge of steel studs down the back of the head
for k in range(7):
    a = 0.35 + 0.28 * k
    dirn = Vector((0, math.sin(a), math.cos(a)))
    loc, n = K.ray_onto(face, Vector((0.0, 0.08, 0.22)) + dirn * 2.0 + Vector((0.0, 0, 0)), -dirn)  # along the crest
    if loc:
        h = 0.17 - 0.012 * k
        K.loft("stud", lambda t, l=loc, n=n, h=h: l + n * (h * t - 0.01), lambda t: 0.065 * (1 - t) ** 1.2 + 0.005, 8, 12, mat=STEEL)

# short torn round ears
for s in (-1, 1):
    base = Vector((s * 0.55, 0.12, 0.66))
    tip = base + Vector((s * 0.34, 0.14, 0.36))  # (v2) out to the sides and up, a scavenger's, not a bear's
    K.loft("ear", lambda t, a=base, b=tip: a.lerp(b, t), lambda t: 0.2 * math.sin(math.pi * min(1.0, 0.15 + 0.85 * t)) ** 0.8 * (1.0 - 0.35 * t) + 0.01,
           20, 14, mat=HIDE, profile=lambda th, t: (0.32, 1.0))

if K.GAME:
    raise SystemExit(0)

K.stage(head=False)
K.shoot_views("razor_maw")
print("ok")

# Time Thief mask (playtime mask 41, diary/DECISIONS_SKINS.md D41 "plague doctor variant with clockwork; brass gears
# behind the lenses; brass sparks fall from the eyes", plan in diary/MASK_PLANS_DROPS.md 41): a clockmaker's plague mask.
# FRONT = a long oxblood leather beak with brass bands, its middle an open brass cage with gears inside; two big clear
# lenses in brass bezels with a gear train behind each (the big lens gears are fxB_ and turn, the two sides
# counter-rotating: fx spin "mirror"); a clock dial on the brow (numerals fxG_). SIDE = the caged beak, escapement and
# balance wheels on the temples, brass rivets along the welted seams. BACK = a big brass winding key out of the back of
# the cowl, lacing to the collar with a pendulum bob hanging on it.
# Run: python3 tools/blender/mask_time_thief.py <out dir> [all | 34,front,side,back]   (env RES / SPP)
# Game build: python3 tools/blender/mask_bake.py time_thief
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
SC = K.setup(411)
RNG = random.Random(41)
BAKE_ONLY = ("numeral", "hand", "rivet")  # small dial marks and rivets are baked onto the dial and cowl


def leather(name, col=(0.085, 0.018, 0.016)):  # (v2) darker: v1 at 0.2 read salmon
    """Dark oiled oxblood leather: a soft sheen, a faint pebbled grain, darker in the seams."""
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    nz = N.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 5.0; nz.inputs["Detail"].default_value = 4
    L.new(tc.outputs["Object"], nz.inputs["Vector"])
    mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"
    L.new(nz.outputs["Fac"], mx.inputs[0]); mx.inputs[6].default_value = (*col, 1)
    mx.inputs[7].default_value = (col[0] * 1.25, col[1] * 1.15, col[2] * 1.1, 1)
    c, ao = K._ao_mix(N, L, mx.outputs[2], (0.04, 0.012, 0.01), 0.05)
    L.new(c, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.42
    vo = N.new("ShaderNodeTexVoronoi"); vo.inputs["Scale"].default_value = 90.0
    L.new(tc.outputs["Object"], vo.inputs["Vector"])
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.12; bump.inputs["Distance"].default_value = 0.002
    L.new(vo.outputs["Distance"], bump.inputs["Height"]); L.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


LEATHER = leather("oxblood_leather")
BRASS = K.steel("brass", (0.55, 0.4, 0.15), heat=0.0, rust=0.35, rough=0.3)
GEAR = K.steel("fxB_lens_gear", (0.6, 0.45, 0.17), heat=0.0, rust=0.2, rough=0.25)
STEEL = K.steel("blued_steel", (0.08, 0.1, 0.16), heat=0.2, rust=0.1, rough=0.3)
GLASS = K.simple("glass_clear", (0.9, 0.92, 0.95), 0.02, trans=1.0)  # left out of the game mesh (mask_bake skips "glass")
DIAL = K.simple("ivory_dial", (0.78, 0.71, 0.55), 0.35)
NUMERAL = K.glow("fxG_numerals", (1.0, 0.75, 0.35), 1.0, base=(0.06, 0.04, 0.02))
DARK = K.simple("dark", (0.01, 0.01, 0.01), 0.9)
CORD = K.simple("lace", (0.2, 0.12, 0.06), 0.85)


# ------------------------------------------------------------------ the cowl (the plague base)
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


# ------------------------------------------------------------------ gears
def frame(n):
    n = Vector(n).normalized()
    e1 = n.cross(Vector((0, 0, 1)))
    if e1.length < 1e-3:
        e1 = n.cross(Vector((0, 1, 0)))
    e1.normalize()
    return n, e1, n.cross(e1).normalized()


def gear(name, c, n, r, teeth, th, mat, spokes=5, res=0.005):
    """A spoked brass gear: a toothed rim, windows between the spokes, a hub."""
    n, e1, e2 = frame(n)
    C = np.array(c); N_ = np.array(n); E1 = np.array(e1); E2 = np.array(e2)

    def f(P):
        q = P - C
        u, v, w = q @ E1, q @ E2, q @ N_
        rho = np.hypot(u, v); ang = np.arctan2(v, u)
        tooth = np.clip(np.cos(teeth * ang) * 2.5, -1, 1) * 0.5 + 0.5
        d = np.maximum(rho - r * (1.0 + 0.13 * tooth), np.abs(w) - th)
        band = np.maximum(rho - 0.76 * r, 0.3 * r - rho)
        spk = rho * np.abs(np.sin(spokes * ang / 2)) - 0.075 * r
        d = np.maximum(d, -np.maximum(band, -spk))
        return np.maximum(d, -(rho - 0.08 * r))
    R = r * 1.2 + th
    return K.sdf_mesh(name, f, (c[0] - R, c[1] - R, c[2] - R), (c[0] + R, c[1] + R, c[2] + R), res, mat)


# ------------------------------------------------------------------ the long beak: leather root and tip, a brass cage between
BASE = Vector((0, -0.8, 0.08))
TIP = Vector((0, -2.0, -0.48))
CAGE = (0.3, 0.6)


def beak_c(t):
    return BASE.lerp(TIP, t) + Vector((0, 0, 0.2 * math.sin(math.pi * t * 0.85)))


def beak_r(t):
    return 0.32 * (1 - t) ** 0.9 + 0.024


def beak_frame(t):
    c = beak_c(t)
    T = (beak_c(min(t + 0.01, 1.0)) - beak_c(max(t - 0.01, 0.0))).normalized()
    up = (Vector((0, 0, 1)) - T * T.z).normalized()
    return c, T, up, T.cross(up).normalized()


for (a, b) in ((0.0, CAGE[0]), (CAGE[1], 1.0)):
    K.loft("beak", lambda t, a=a, b=b: beak_c(a + (b - a) * t), lambda t, a=a, b=b: beak_r(a + (b - a) * t), 40, 32, mat=LEATHER,
           profile=lambda th, t: (0.92, 1.0))
for t in (0.12, CAGE[0], CAGE[1], 0.8):  # brass bands
    c, T, up, sd = beak_frame(t)
    ring = [c + (sd * math.cos(a) * 0.92 + up * math.sin(a)) * (beak_r(t) + 0.012) for a in np.linspace(0, 2 * math.pi, 33)]
    K.tube("beak_band", ring, 0.028 if t in CAGE else 0.018, BRASS, res=4)
for k in range(8):  # the cage's ribs
    a = k * math.pi / 4
    pts = []
    for t in np.linspace(CAGE[0], CAGE[1], 10):
        c, T, up, sd = beak_frame(t)
        pts.append(c + (sd * math.cos(a) * 0.92 + up * math.sin(a)) * beak_r(t))
    K.tube("beak_rib", pts, 0.014, BRASS, res=3)
ax = [beak_c(t) for t in np.linspace(CAGE[0] - 0.02, CAGE[1] + 0.02, 8)]
K.tube("beak_axle", ax, 0.02, STEEL, res=3)
for j, t in enumerate((0.36, 0.45, 0.54)):  # gears inside the cage, on the axle and off it
    c, T, up, sd = beak_frame(t)
    off = up * (0.04 if j % 2 else -0.03)
    gear("beak_gear", tuple(c + off), T, beak_r(t) * 0.7, 14 + 2 * j, 0.012, BRASS, spokes=4, res=0.006)

# (v2) a toothed brass gear ring round the crown, standing proud (v1 was the plague cowl's plain bulb from the side);
# cast before the dial and lenses (they blocked its rays: a gap at the front)
ring = []
for a in np.linspace(0, 2 * math.pi, 73):
    d_ = Vector((math.sin(a), -math.cos(a), 0.0))
    loc, n = K.ray_onto(head, Vector((0, 0.03, 0.98 - 0.1 * math.cos(a))) + d_ * 3.0, -d_)
    if loc:
        ring.append((loc, n))
if len(ring) > 20:
    K.loft("crown_ring", K.path_fn([p + n * 0.012 for p, n in ring] + [ring[0][0] + ring[0][1] * 0.012]), lambda t: 0.08, 144, 8, mat=BRASS, profile=lambda th, t: (0.45, 1.0))
    for k, (p, n) in enumerate(ring[:-1]):
        if k % 2 == 0:
            o = K.box("crown_tooth", (0.05, 0.07, 0.05), tuple(p + n * 0.06), (0, 0, 0), BRASS, 0.006, 1)
            K.align(o, n)

# ------------------------------------------------------------------ lenses: bezels, dark backs, a gear train behind clear glass
LENS = []
for s in (-1, 1):
    loc, n = K.ray_onto(head, Vector((s * 0.3, -2.0, 0.42)), Vector((0, 1, 0)))
    if not loc:
        continue
    nn = (n + Vector((s * 0.15, 0, 0))).normalized()
    K.loft("lens_cup", lambda u, a=loc: a + nn * (-0.03 + 0.1 * u), lambda u: 0.21, 6, 32, mat=BRASS, cap=False)  # (v2) bigger lenses: v1 read as small dark holes
    K.loft("lens_bezel", lambda u, a=loc: a + nn * (0.07 + 0.035 * u), lambda u: 0.245 - 0.02 * u, 4, 32, mat=BRASS, cap=False)
    back = K.cyl("lens_back", 0.205, 0.01, tuple(loc + nn * 0.0), (0, 0, 0), DARK, 32)
    K.align(back, nn)
    _, e1, e2 = frame(nn)
    for k, a in enumerate((0.6, 2.4, 4.3)):  # small fixed gears round the rim, behind the big one
        gear("lens_small_gear", tuple(loc + nn * 0.015 + (e1 * math.cos(a) + e2 * math.sin(a)) * 0.135), nn, 0.06, 10, 0.008, BRASS, spokes=3)
    gc = loc + nn * 0.04
    gear("lens_gear", tuple(gc), nn, 0.16, 22, 0.012, GEAR, spokes=5)
    K.ball("lens_gear_hub", 0.022, tuple(gc + nn * 0.01), GEAR, (1, 1, 0.6), 10)
    g = K.ball("glass_lens", 0.205, tuple(loc + nn * 0.09), GLASS, (1, 1, 0.25), 24)
    K.align(g, nn)
    LENS.append((s, gc, nn))

# ------------------------------------------------------------------ the clock dial on the brow
loc, n = K.ray_onto(head, Vector((0, -2.0, 0.8)), Vector((0, 1, 0)))
if loc:
    o = K.cyl("dial", 0.17, 0.03, tuple(loc + n * 0.012), (0, 0, 0), DIAL, 40)
    K.align(o, n)
    _, e1, e2 = frame(n)
    up = (Vector((0, 0, 1)) - n * n.z).normalized(); rt = n.cross(up).normalized() * -1
    ringp = [loc + n * 0.03 + (rt * math.cos(a) + up * math.sin(a)) * 0.175 for a in np.linspace(0, 2 * math.pi, 41)]
    K.tube("dial_bezel", ringp, 0.022, BRASS, res=4)
    for k in range(12):
        a = math.pi / 2 - k * math.pi / 6
        dirn = rt * math.cos(a) + up * math.sin(a)
        p = loc + n * 0.03 + dirn * 0.135
        w = 0.016 if k % 3 else 0.026
        bx = K.box("numeral", (w, 0.045, 0.012), tuple(p), (0, 0, 0), NUMERAL, 0.003, 1)
        bx.rotation_euler = n.to_track_quat("Z", "Y").to_euler()
        bx.rotation_euler.rotate_axis("Z", -(k * math.pi / 6))
    for ang, ln, w in ((math.radians(-10), 0.11, 0.022), (math.radians(105), 0.075, 0.028)):  # the hands at ten to two... ish
        dirn = rt * math.cos(math.pi / 2 - ang) + up * math.sin(math.pi / 2 - ang)
        K.tube("hand", [loc + n * 0.035, loc + n * 0.035 + dirn * ln], w * 0.5, DARK, res=2, taper=lambda t: 1.0 - 0.6 * t)
    K.ball("dial_pin", 0.02, tuple(loc + n * 0.04), BRASS, (1, 1, 0.6), 10)

# ------------------------------------------------------------------ escapement and balance wheels on the temples
for s in (-1, 1):
    loc, n = K.ray_onto(head, Vector((s * 2.0, -0.15, 0.35)), Vector((-s, 0, 0)))
    if not loc:
        continue
    _, e1, e2 = frame(n)
    pl = K.cyl("temple_plate", 0.27, 0.03,  # (v2) bigger: v1's wheels were small
                tuple(loc + n * 0.01), (0, 0, 0), BRASS, 32)
    K.align(pl, n)
    gear("temple_wheel", tuple(loc + n * 0.05 + e2 * 0.08 + e1 * 0.05), n, 0.16, 15, 0.014, BRASS, spokes=4)
    gear("temple_balance", tuple(loc + n * 0.075 - e2 * 0.1 - e1 * 0.08), n, 0.12, 0, 0.012, STEEL, spokes=3)
    for k in range(5):  # screws round the plate
        a = k * 2 * math.pi / 5 + 0.3
        K.ball("rivet", 0.018, tuple(loc + n * 0.03 + (e1 * math.cos(a) + e2 * math.sin(a)) * 0.235), BRASS, (1, 1, 0.6), 8)

# brass rivets along the welted seams
for s in (-1, 1):
    for a in np.linspace(-0.4, 2.7, 15):
        dy, dz = -math.cos(a), math.sin(a)
        xx = s * 0.3
        loc, n = K.ray_onto(head, Vector((xx, 0.03 + 3 * dy, 0.36 + 3 * dz)), Vector((0, -dy, -dz)))
        if loc:
            K.ball("rivet", 0.02, tuple(loc + n * 0.01), BRASS, (1, 1, 0.6), 8)

# ------------------------------------------------------------------ the winding key out of the back of the cowl
loc, n = K.ray_onto(head, Vector((0, 2.0, 0.42)), Vector((0, -1, 0)))
if loc:
    nb = Vector((0, 0.94, 0.34)).normalized()
    K.loft("key_shaft", lambda t: loc + nb * (-0.05 + 0.33 * t), lambda t: 0.045, 8, 16, mat=BRASS)
    K.loft("key_collar", lambda t: loc + nb * (0.0 + 0.05 * t), lambda t: 0.08, 3, 20, mat=BRASS)
    K.loft("key_collar", lambda t: loc + nb * (0.22 + 0.04 * t), lambda t: 0.06, 3, 20, mat=BRASS)
    up = (Vector((0, 0, 1)) - nb * nb.z).normalized()
    KC = np.array(loc + nb * 0.28); NB = np.array(nb); UP = np.array(up)

    def key_bow(P):
        q = P - KC
        a = q @ NB; b = q @ UP; x = P[..., 0]
        d = 9.0
        for (aa, bb) in ((0.12, 0.13), (0.12, -0.13), (0.26, 0.0)):
            d = smin(d, np.hypot(a - aa, b - bb) - 0.12, 0.05)
        for (aa, bb) in ((0.12, 0.13), (0.12, -0.13), (0.26, 0.0)):
            d = smax(d, -(np.hypot(a - aa, b - bb) - 0.055), 0.02)
        d = smin(d, np.maximum(np.abs(b) - 0.05, np.maximum(-a, a - 0.12)), 0.03)  # the neck into the shaft
        return smax(d, np.abs(x) - 0.03, 0.015)
    c = loc + nb * 0.42
    K.sdf_mesh("key_bow", key_bow, (-0.1, c.y - 0.35, c.z - 0.4), (0.1, c.y + 0.35, c.z + 0.4), 0.007, BRASS)

# ------------------------------------------------------------------ a pendulum bob hanging at the nape (cast before the laces: they block rays)
top, n1 = K.ray_onto(head, Vector((0, 2.0, -0.4)), Vector((0, -1, 0)))
bot, n2 = K.ray_onto(head, Vector((0, 2.0, -0.78)), Vector((0, -1, 0)))
if top and bot:
    a = top + n1 * 0.05; b = bot + n2 * 0.08
    K.tube("pendulum_rod", [a, b], 0.012, BRASS, res=3)
    o = K.cyl("pendulum_bob", 0.1, 0.03, tuple(b), (0, 0, 0), BRASS, 32)
    K.align(o, n2)
    K.ball("pendulum_pivot", 0.03, tuple(a), BRASS, (1, 1, 1), 10)


# ------------------------------------------------------------------ lacing up the back of the neck
for k in range(6):
    zz = -0.1 - 0.12 * k
    for s in (-1, 1):
        loc, n = K.ray_onto(head, Vector((s * 0.07, 2.0, zz)), Vector((0, -1, 0)))
        if loc:
            K.ball("eyelet", 0.018, tuple(loc + n * 0.005), BRASS, (1, 1, 1), 8)
    a = Vector((-0.07, 0.62, zz)); b = Vector((0.07, 0.62, zz - 0.12))
    K.tube("lace", [a + Vector((0, 0.03, 0)), b + Vector((0, 0.03, 0))], 0.01, CORD, res=1)
for s, gc, nn in LENS:  # where the spin goes in the game (sculpt -> game: x flipped, y = z*0.13+0.1, z = y*0.13-0.02)
    if s > 0:
        print("SPIN_AT", [round(-gc.x * 0.13, 4), round(gc.z * 0.13 + 0.1, 4), round(gc.y * 0.13 - 0.02, 4)],
              "AXIS", [round(-nn.x, 4), round(nn.z, 4), round(nn.y, 4)])
    print("EYE_BOTTOM", s, [round(-gc.x * 0.13, 4), round((gc.z - 0.2) * 0.13 + 0.1, 4), round(gc.y * 0.13 - 0.02, 4)])

if K.GAME:
    raise SystemExit(0)

K.stage(head=False)
K.shoot_views("time_thief")
print("ok")

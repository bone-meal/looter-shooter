# Breath of the Deep mask (loot mask 32, diary/DECISIONS_SKINS.md C32 "gas mask with water bubbling inside the lenses",
# plan in diary/MASK_PLANS_DROPS.md 32): a salvaged diver's respirator dragged up off the sea floor.
# FRONT = a rubber face piece, two big round lenses in heavy verdigris brass rims, each lens half full of water (teal
# water = fxG_, bubbles in it), a short brass valve snout with a round grille, barnacles and limpets on the brass and
# the chin. SIDE = one corrugated hose from the snout to a dented brass canister at the left cheek, the head harness.
# BACK = the rubber hood to the collar, the harness straps meeting at a round pad, kelp tangled in them and trailing
# down, a small starfish on the pad.
# Run: python3 tools/blender/mask_breath_of_the_deep.py <out dir> [all | 34,front,side,back]   (env RES / SPP)
# Game build: python3 tools/blender/mask_bake.py breath_of_the_deep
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
SC = K.setup(321)
RNG = random.Random(32)


# ------------------------------------------------------------------ materials
def sea_rubber(name, col=(0.07, 0.085, 0.075)):
    """Sea-worn rubber: faded grey-green, mottled, salt-white crust packed in the creases (AO pulls toward salt)."""
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    nz = N.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 6.0; nz.inputs["Detail"].default_value = 8
    L.new(tc.outputs["Object"], nz.inputs["Vector"])
    mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"
    L.new(nz.outputs["Fac"], mx.inputs[0])
    mx.inputs[6].default_value = (col[0] * 0.7, col[1] * 0.7, col[2] * 0.7, 1)
    mx.inputs[7].default_value = (col[0] * 1.35, col[1] * 1.3, col[2] * 1.25, 1)
    c, ao = K._ao_mix(N, L, mx.outputs[2], (0.3, 0.31, 0.28), 0.05)
    L.new(c, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.86
    fine = N.new("ShaderNodeTexNoise"); fine.inputs["Scale"].default_value = 55.0
    L.new(tc.outputs["Object"], fine.inputs["Vector"])
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.15
    L.new(fine.outputs["Fac"], bump.inputs["Height"]); L.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


def verdigris_brass(name):
    """Brass gone green: verdigris crust (non-metal, rough) over the brass by noise and in the recesses, the brass
    rubbed bright on the edges (pointiness)."""
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    nz = N.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 9.0; nz.inputs["Detail"].default_value = 10
    nz.inputs["Roughness"].default_value = 0.65
    L.new(tc.outputs["Object"], nz.inputs["Vector"])
    ao = N.new("ShaderNodeAmbientOcclusion"); ao.inputs["Distance"].default_value = 0.06
    inv = N.new("ShaderNodeMath"); inv.operation = "SUBTRACT"; inv.inputs[0].default_value = 1.0
    L.new(ao.outputs["AO"], inv.inputs[1])
    add = N.new("ShaderNodeMath"); add.operation = "ADD"
    L.new(nz.outputs["Fac"], add.inputs[0]); L.new(inv.outputs[0], add.inputs[1])
    geo = N.new("ShaderNodeNewGeometry")
    edge = N.new("ShaderNodeMapRange"); edge.inputs["From Min"].default_value = 0.52; edge.inputs["From Max"].default_value = 0.6
    L.new(geo.outputs["Pointiness"], edge.inputs["Value"])
    sub = N.new("ShaderNodeMath"); sub.operation = "SUBTRACT"
    L.new(add.outputs[0], sub.inputs[0]); L.new(edge.outputs["Result"], sub.inputs[1])
    green = N.new("ShaderNodeMapRange"); green.inputs["From Min"].default_value = 0.48; green.inputs["From Max"].default_value = 0.6
    L.new(sub.outputs[0], green.inputs["Value"])
    vg = N.new("ShaderNodeTexNoise"); vg.inputs["Scale"].default_value = 30.0
    L.new(tc.outputs["Object"], vg.inputs["Vector"])
    vcol = N.new("ShaderNodeMix"); vcol.data_type = "RGBA"
    L.new(vg.outputs["Fac"], vcol.inputs[0]); vcol.inputs[6].default_value = (0.08, 0.3, 0.22, 1); vcol.inputs[7].default_value = (0.2, 0.45, 0.36, 1)
    mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"
    L.new(green.outputs["Result"], mx.inputs[0]); mx.inputs[6].default_value = (0.5, 0.34, 0.11, 1)
    L.new(vcol.outputs[2], mx.inputs[7])
    L.new(mx.outputs[2], b.inputs["Base Color"])
    met = N.new("ShaderNodeMapRange"); met.inputs["To Min"].default_value = 1.0; met.inputs["To Max"].default_value = 0.0
    L.new(green.outputs["Result"], met.inputs["Value"]); L.new(met.outputs["Result"], b.inputs["Metallic"])
    rr = N.new("ShaderNodeMapRange"); rr.inputs["To Min"].default_value = 0.3; rr.inputs["To Max"].default_value = 0.9
    L.new(green.outputs["Result"], rr.inputs["Value"]); L.new(rr.outputs["Result"], b.inputs["Roughness"])
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.4; bump.inputs["Distance"].default_value = 0.004
    L.new(green.outputs["Result"], bump.inputs["Height"]); L.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


def crusty(name, col, rough=0.95, scale=80.0, strength=0.6):
    m = K.simple(name, col, rough)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    nz = N.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = scale; nz.inputs["Detail"].default_value = 6
    L.new(tc.outputs["Object"], nz.inputs["Vector"])
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = strength
    L.new(nz.outputs["Fac"], bump.inputs["Height"]); L.new(bump.outputs["Normal"], b.inputs["Normal"])
    c, ao = K._ao_mix(N, L, K._const(N, col), (col[0] * 0.35, col[1] * 0.35, col[2] * 0.3), 0.03)
    L.new(c, b.inputs["Base Color"])
    return m


RUB = sea_rubber("sea_rubber", (0.045, 0.056, 0.05))
FACE_RUB = sea_rubber("face_rubber", (0.045, 0.055, 0.05))
BRASS = verdigris_brass("verdigris_brass")
BARN = crusty("barnacle", (0.58, 0.56, 0.49))
LIMPET = crusty("limpet", (0.42, 0.36, 0.28), 0.8, 40.0, 0.3)
HOLE = K.simple("barnacle_hole", (0.02, 0.025, 0.02), 0.9)
KELP = K.simple("kelp", (0.028, 0.026, 0.008), 0.55)  # (v2) darker: 0.05 read pale gold in the game sky
STAR = crusty("starfish", (0.55, 0.16, 0.05), 0.8, 120.0, 0.8)
GLASS = K.simple("lens_glass", (0.012, 0.022, 0.024), 0.06)
WATER = K.glow("fxG_water", (0.12, 0.7, 0.6), 1.4, base=(0.02, 0.13, 0.12))
BUBBLE = K.simple("bubble", (0.55, 0.8, 0.78), 0.04)
DARK = K.simple("grille_dark", (0.008, 0.01, 0.01), 0.9)

LENS_C = [(s * 0.27, -0.8, 0.3) for s in (-1, 1)]


# ------------------------------------------------------------------ the rubber hood and the face piece
def hood(P):
    """The diver's rubber hood: a squared skull, a wide neck down to the collar with a few slack folds."""
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    d = sd_ellipsoid(P, (0, 0.05, 0.36), (0.72, 0.86, 0.8))
    d = smax(d, np.abs(x) - 0.66, 0.12)
    d = smax(d, y - 0.86, 0.15)
    neck = sd_capsule(P, (0, 0.05, -0.1), (0, 0.1, -0.92), 0.52 + 0.03 * (-(z + 0.1)))
    th = np.arctan2(x, y)
    neck = neck + 0.03 * np.sin(th * 7.0 + z * 4.0) * np.clip(-(z + 0.2) * 1.5, 0, 1)  # slack folds
    d = smin(d, neck, 0.18)
    seam = np.where(y > -0.3, np.abs(x) - 0.012, 9.0)  # a moulded seam ridge front to back over the crown
    d = smin(d, np.maximum(seam, d - 0.012), 0.008)
    for s in (-1, 1):  # side seams from the crown down behind the ears
        sd = np.where(z > -0.5, np.abs(y - 0.18 + 0.12 * z) - 0.012, 9.0)
        d = smin(d, np.maximum(np.maximum(sd, d - 0.012), -s * x), 0.008)
    return smax(d, -(z + 0.96), 0.03)


def facepiece(P):
    """The face piece pressed over the hood (proud 0.045, a rolled sealing lip), lens holes, a muzzle for the valve."""
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    d = hood(P) - 0.045
    fy = np.maximum(-(y - 0.15), 0.05)
    u = x / fy; v = (z - 0.16) / fy
    region = (np.sqrt((u / 0.8) ** 2 + (v / 0.97) ** 2) - 1.0) * 0.55
    seal = d
    d = smax(d, region, 0.03)
    d = smin(d, np.sqrt(region ** 2 + seal ** 2) - 0.03, 0.02)
    muz = smax(sd_ellipsoid(P, (0, -0.84, -0.14), (0.24, 0.25, 0.22)), P @ np.array([0, -0.85, -0.53]) - 0.86, 0.03)
    d = smin(d, muz, 0.1)
    for c in LENS_C:
        d = smax(d, -sd_ellipsoid(P, c, (0.17, 0.4, 0.16)), 0.015)
    return d


head = K.sdf_mesh("hood", hood, (-0.8, -1.0, -1.0), (0.8, 1.0, 1.2), 0.012, RUB)
face = K.sdf_mesh("facepiece", facepiece, (-0.8, -1.25, -0.65), (0.8, 0.1, 0.9), 0.01, FACE_RUB)


# ------------------------------------------------------------------ lenses: half full of water, brass rims
def lens_sd(P, c):
    return sd_ellipsoid(P, (c[0], -0.86, c[2]), (0.168, 0.05, 0.158))


def waterline(x, c):
    return c[2] - 0.015 + 0.007 * np.sin((x - c[0]) * 38.0) + 0.012 * np.cos((x - c[0]) * 9.0)  # a meniscus rising at the rim


for c in LENS_C:
    K.sdf_mesh("lens_water", lambda P, c=c: np.maximum(lens_sd(P, c), P[..., 2] - waterline(P[..., 0], c)),
               (c[0] - 0.2, -0.95, c[2] - 0.2), (c[0] + 0.2, -0.78, c[2] + 0.2), 0.005, WATER)
    K.sdf_mesh("lens_glass", lambda P, c=c: np.maximum(lens_sd(P, c), waterline(P[..., 0], c) - P[..., 2]),
               (c[0] - 0.2, -0.95, c[2] - 0.2), (c[0] + 0.2, -0.78, c[2] + 0.2), 0.005, GLASS)
    ctr = Vector((c[0], -0.86, c[2]))
    ring = [ctr + Vector((0.18 * math.cos(a), -0.02, 0.17 * math.sin(a))) for a in np.linspace(0, 2 * math.pi, 41)]
    K.tube("lens_rim", ring, 0.04, BRASS, res=4)
    for a in np.linspace(0, 2 * math.pi, 9)[:-1]:
        K.bolt(ctr + Vector((0.19 * math.cos(a), -0.065, 0.18 * math.sin(a))), Vector((0, -1, 0)), 0.016, BRASS)
    for i in range(9):  # bubbles in the water, smaller near the bottom where they start
        bx = c[0] + RNG.uniform(-0.11, 0.11)
        bz = c[2] - 0.13 + RNG.uniform(0.0, 0.11)
        r = 0.009 + 0.012 * RNG.random()
        yy = -0.86 - 0.05 * math.sqrt(max(0.0, 1 - ((bx - c[0]) / 0.168) ** 2 - ((bz - c[2]) / 0.158) ** 2)) - 0.002
        K.ball("bubble", r, (bx, yy, bz), BUBBLE, (1, 0.5, 1), 10)

# ------------------------------------------------------------------ the brass valve snout
vloc, vn = K.ray_onto(face, Vector((0, -2.0, -0.16)), Vector((0, 1, 0)))
SNOUT_OUT = Vector((0, -1, -0.3)).normalized()
SNOUT_TIP = Vector((0, -1.05, -0.2))
if vloc:
    K.loft("snout", lambda t, a=vloc: a + SNOUT_OUT * (-0.03 + 0.16 * t), lambda t: 0.14 - 0.02 * t + 0.016 * (0.45 < t < 0.58) + 0.02 * (t < 0.12), 20, 32, mat=BRASS)
    SNOUT_TIP = vloc + SNOUT_OUT * 0.17
    K.loft("snout_grille", lambda t: SNOUT_TIP + SNOUT_OUT * (0.002 * t), lambda t: 0.1, 2, 32, mat=DARK)
    up = Vector((0, 0, 1)); side = SNOUT_OUT.cross(up).normalized(); up2 = side.cross(SNOUT_OUT).normalized()
    for k in range(4):  # a cross of brass bars over the grille
        a = k * math.pi / 2 + math.pi / 4
        e = side * math.cos(a) + up2 * math.sin(a)
        K.tube("snout_bar", [SNOUT_TIP + SNOUT_OUT * 0.008, SNOUT_TIP + SNOUT_OUT * 0.008 + e * 0.105], 0.014, BRASS, res=2)
    K.ball("snout_hub", 0.022, SNOUT_TIP + SNOUT_OUT * 0.012, BRASS, (1, 1, 1), 10)
else:
    print("SNOUT: ray missed")

# ------------------------------------------------------------------ the canister at the left cheek (+x) and its hose
CAN_A = Vector((0.7, -0.38, -0.2)); CAN_AX = Vector((0.12, -0.25, -1.0)).normalized(); CAN_L = 0.48


def can_r(t):
    dent = 0.018 * math.exp(-((t - 0.55) / 0.12) ** 2)  # a dent part way down
    rib = 0.012 if (t < 0.07 or t > 0.93) else 0.0
    return 0.14 + rib - dent


K.loft("canister", lambda t: CAN_A + CAN_AX * (CAN_L * t), can_r, 50, 32, mat=BRASS)
K.loft("can_cap", lambda t: CAN_A + CAN_AX * (CAN_L + 0.03 * t), lambda t: 0.13 - 0.04 * t, 4, 32, mat=BRASS)
K.loft("can_neck", lambda t: CAN_A - CAN_AX * (0.06 * t), lambda t: 0.07, 4, 24, mat=BRASS)
for f in (0.25, 0.72):  # clamp straps to the hood
    c = CAN_A + CAN_AX * (CAN_L * f)
    K.loft("can_clamp", lambda t, c=c: c + CAN_AX * (0.04 * t), lambda t: 0.148, 3, 32, mat=RUB)
    K.tube("can_strap", [c + Vector((-0.12, 0.08, 0.0)), c + Vector((-0.3, 0.3, 0.02))], 0.025, RUB, res=2)
hose_ctrl = [SNOUT_TIP + Vector((0.08, 0.06, -0.02)), Vector((0.3, -0.95, -0.45)), Vector((0.62, -0.85, -0.62)),
             Vector((0.95, -0.5, -0.4)), Vector((0.88, -0.45, 0.0)), CAN_A - CAN_AX * 0.06]
hf = K.path_fn(K.smooth_path(hose_ctrl, 60))
K.loft("hose", hf, lambda t: 0.055 * (1.0 + 0.14 * math.sin(t * 2 * math.pi * 26)), 320, 14, mat=RUB)
for t in (0.0, 1.0):
    K.loft("hose_collar", lambda u, t=t: hf(abs(t - 0.04 * u)), lambda u: 0.067, 4, 16, mat=BRASS)


# ------------------------------------------------------------------ harness straps to a back pad
PAD = Vector((0, 0.86, 0.22))


def strap(a_pt, b_pt, w=0.1, lift=0.012, n=30):
    mid = Vector((0, 0.05, 0.3))
    pts = []
    for i in range(n):
        p = a_pt.lerp(b_pt, i / (n - 1))
        dirn = (p - mid).normalized()
        loc, nn = K.ray_onto(head, mid + dirn * 3.0, -dirn)
        if loc:
            pts.append(loc + nn * lift)
    if len(pts) > 2:
        K.loft("strap", K.path_fn(pts), lambda t: w, len(pts) * 2, 8, mat=FACE_RUB, profile=lambda th, t: (1.0, 0.16))
    return pts


STRAPS = []
STRAPS.append(strap(Vector((0, -0.45, 0.95)), PAD + Vector((0, 0, 0.1))))
for s in (-1, 1):
    STRAPS.append(strap(Vector((s * 0.6, -0.4, 0.55)), PAD + Vector((s * 0.1, 0, 0.05))))
    STRAPS.append(strap(Vector((s * 0.64, -0.36, -0.02)), PAD + Vector((s * 0.1, 0, -0.08))))
for pts in STRAPS[1:]:
    if len(pts) > 6:
        K.box("buckle", (0.035, 0.085, 0.07), tuple(pts[4]), (0, 0, 0), BRASS, 0.008, 1)
ploc, pn = K.ray_onto(head, PAD + Vector((0, 2.0, 0)), Vector((0, -1, 0)))
PADC = (ploc or PAD) + Vector((0, 0.03, 0))
K.cyl("pad", 0.2, 0.04, tuple(PADC), (math.pi / 2, 0, 0), FACE_RUB, 32, bev=0.012)


# ------------------------------------------------------------------ a starfish on the pad
def starfish(P):
    q = P - np.array(PADC + Vector((0.02, 0.035, -0.01)))
    a, b, h = q[..., 0], q[..., 2], q[..., 1]
    r = np.sqrt(a ** 2 + b ** 2)
    th = np.arctan2(b, a) + 0.4
    R = 0.05 + 0.12 * ((0.5 + 0.5 * np.cos(th * 5.0)) ** 2.5)
    d = r - R
    hh = 0.028 * np.clip(1.0 - r / 0.17, 0.25, 1.0)
    return smax(d, np.abs(h) - hh, 0.01)


K.sdf_mesh("starfish", starfish, tuple(PADC + Vector((-0.22, -0.02, -0.22))), tuple(PADC + Vector((0.22, 0.1, 0.22))), 0.004, STAR)


# ------------------------------------------------------------------ kelp tangled in the straps, trailing down the back
def kelp(start, drift, n=30, w=0.05):
    mid = Vector((0, 0.08, start.z))
    pts = []
    for i in range(n):
        t = i / (n - 1)
        p = start + Vector((drift * t + 0.06 * math.sin(t * 9.0 + start.x * 7), 0, -1.15 * t))
        dirn = Vector((p.x, p.y - 0.08, 0)).normalized() if abs(p.x) + abs(p.y) > 1e-3 else Vector((0, 1, 0))
        o = Vector((0, 0.08, p.z)) + dirn * 3.0
        loc, nn = K.ray_onto(head, o, -dirn)
        if loc:
            pts.append(loc + nn * (0.028 + 0.02 * t))
    if len(pts) > 3:
        K.loft("kelp", K.path_fn(pts), lambda t: w * (1.0 - 0.5 * t) * (1.0 + 0.25 * math.sin(t * 40.0)), len(pts) * 3, 10,
               mat=KELP, profile=lambda th, t: (1.0, 0.12 + 0.05 * math.sin(th * 3.0 + t * 30.0)))


for sx, dr, w in ((-0.14, -0.12, 0.07), (0.05, 0.08, 0.08), (0.2, 0.2, 0.06), (-0.3, -0.18, 0.055), (0.38, 0.1, 0.055),
                  (-0.48, -0.1, 0.065), (0.52, 0.12, 0.06), (0.0, 0.0, 0.09), (-0.22, 0.25, 0.05), (0.3, -0.25, 0.05)):
    kelp(Vector((sx, 0.86, 0.32 - abs(sx) * 0.3 + (0.25 if abs(sx) < 0.05 and w > 0.085 else 0.0))), dr, w=w)


side_pts = [Vector((0.66, -0.3, 0.5 - 0.95 * t)) + Vector((0.04 * math.sin(t * 8.0), 0.06 * math.sin(t * 5.0), 0)) for t in np.linspace(0, 1, 24)]
fixed = []
for p in side_pts:  # kept just off the hood's side
    loc, nn = K.ray_onto(head, Vector((2.0, p.y, p.z)), Vector((-1, 0, 0)))
    if loc:
        fixed.append(Vector((max(loc.x + 0.03, p.x * 0.0 + loc.x + 0.03), p.y, p.z)))
if len(fixed) > 3:
    K.loft("kelp", K.path_fn(fixed), lambda t: 0.06 * (1.0 - 0.45 * t) * (1.0 + 0.25 * math.sin(t * 40.0)), 70, 10, mat=KELP,
           profile=lambda th, t: (0.12 + 0.05 * math.sin(th * 3.0 + t * 30.0), 1.0))


# ------------------------------------------------------------------ barnacles and limpets on the brass and the chin
def barnacle(loc, n, r, h):
    n = n.normalized()
    K.loft("barnacle", lambda t: loc + n * (h * t - 0.004), lambda t: r * (1.0 - 0.45 * t) * (1.0 + 0.12 * math.sin(t * 20)), 6, 10, mat=BARN)
    K.loft("barnacle_hole", lambda t: loc + n * (h - 0.004 + 0.003 * t), lambda t: r * 0.3, 2, 8, mat=HOLE)


def limpet(loc, n, r):
    o = K.ball("limpet", r, loc + n.normalized() * (r * 0.15), LIMPET, (1, 1, 0.45), 12)
    K.align(o, n)


targets = [o for o in SC.objects if o.name.startswith(("lens_rim", "snout", "canister", "facepiece", "hood"))]
spots = []
for c in LENS_C:  # on the lower and outer parts of each rim
    for a in (-2.4, -1.9, -1.2, -0.7, 3.0 if c[0] > 0 else 0.1):
        spots.append((Vector((c[0] + 0.2 * math.cos(a), -1.6, c[2] + 0.19 * math.sin(a))), Vector((0, 1, 0))))
for k in range(14):  # round the snout and over the chin
    a = RNG.uniform(0, 2 * math.pi); rr = RNG.uniform(0.1, 0.24)
    spots.append((Vector((rr * math.cos(a), -1.6, -0.22 + rr * math.sin(a) * 0.8)), Vector((0, 1, 0.15))))
for k in range(26):  # (v2) clusters over the back and lower sides of the hood (v1's back was a plain hood in straps)
    a = RNG.uniform(-2.2, 2.2); zz = RNG.uniform(-0.75, 0.35)
    if RNG.random() < 0.5:
        a = RNG.uniform(-0.6, 0.6); zz = RNG.uniform(-0.8, -0.2)  # thickest low on the back of the neck
    dirn = Vector((math.sin(a), math.cos(a), 0))
    spots.append((Vector((0, 0.08, zz)) + dirn * 2.0, -dirn))
for k in range(6):  # down the canister
    t = RNG.uniform(0.2, 0.9)
    p = CAN_A + CAN_AX * (CAN_L * t)
    spots.append((p + Vector((0.4, -0.5, 0)), Vector((-0.4, 0.5, 0))))
for i, (o, dvec) in enumerate(spots):
    best = None
    for tgt in targets:
        loc, n = K.ray_onto(tgt, o, dvec)
        if loc and (best is None or (loc - o).length < (best[0] - o).length):
            best = (loc, n)
    if not best:
        continue
    loc, n = best
    if i % 4 == 3:
        limpet(loc, n, RNG.uniform(0.025, 0.035))
    else:
        r = RNG.uniform(0.03, 0.055)
        barnacle(loc, n, r, r * RNG.uniform(1.0, 1.5))
        if RNG.random() < 0.5:  # a small one beside it
            side = n.cross(Vector((0, 0, 1))).normalized() if abs(n.z) < 0.9 else Vector((1, 0, 0))
            barnacle(loc + side * r * 1.6, n, r * 0.55, r * 0.7)

if K.GAME:
    raise SystemExit(0)

K.stage(head=False)
K.shoot_views("breath_of_the_deep")
print("ok")

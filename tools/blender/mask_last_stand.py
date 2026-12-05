# Last Stand mask (hero mask 46, diary/MASK_PLANS_DROPS.md 46: the model for the island round / perk / mystery box /
# boards / power-up achievement family; the full mask from "Round Fifty"): a goalie mask (base 1, hockey) scavenged and
# patched through a long siege. FRONT = a cracked, chipped white shell with chalk TALLY MARKS in fives across the brow
# and cheeks, two rough BOARDS nailed across the chin and the right cheek, bent nails, a crack wired shut, a torn cloth
# strip tied round the brow. SIDE = the boards standing proud, a small oil LANTERN hung at the left temple on a wire
# hook (glass fxG_ flickering, the lantern fxB_ swinging), rope round the head. BACK = rope binding the mask over a dark
# knit hood to the collar, the cloth strip's knot and tails, a canvas pouch tied on.
# Run: python3 tools/blender/mask_last_stand.py <out dir> [all | 34,front,side,back]   (env RES / SPP)
# Game build: python3 tools/blender/mask_bake.py last_stand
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
SC = K.setup(461)
RNG = random.Random(46)
BAKE_ONLY = ("chalk", "wire", "nail")


def fibreglass(name):
    """Painted white fibreglass, grimy, chipped to grey glass fibre in patches, scuffed."""
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    ch = N.new("ShaderNodeTexNoise"); ch.inputs["Scale"].default_value = 9.0; ch.inputs["Detail"].default_value = 8
    ch.inputs["Roughness"].default_value = 0.7
    L.new(tc.outputs["Object"], ch.inputs["Vector"])
    cr = N.new("ShaderNodeValToRGB"); cr.color_ramp.elements[0].position = 0.6; cr.color_ramp.elements[1].position = 0.64
    L.new(ch.outputs["Fac"], cr.inputs["Fac"])
    mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"
    L.new(cr.outputs["Color"], mx.inputs[0]); mx.inputs[6].default_value = (0.74, 0.72, 0.66, 1); mx.inputs[7].default_value = (0.32, 0.31, 0.28, 1)
    c, ao = K._ao_mix(N, L, mx.outputs[2], (0.12, 0.1, 0.07), 0.06)
    L.new(c, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.45
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.3; bump.inputs["Distance"].default_value = 0.004
    L.new(cr.outputs["Color"], bump.inputs["Height"]); L.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


def knit(name, col):
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    wv = N.new("ShaderNodeTexWave"); wv.wave_type = "BANDS"; wv.bands_direction = "X"
    wv.inputs["Scale"].default_value = 16.0; wv.inputs["Distortion"].default_value = 0.8
    L.new(tc.outputs["Object"], wv.inputs["Vector"])
    nz = N.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 160.0; nz.inputs["Detail"].default_value = 6
    L.new(tc.outputs["Object"], nz.inputs["Vector"])
    mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"
    L.new(nz.outputs["Fac"], mx.inputs[0]); mx.inputs[6].default_value = (*col, 1)
    mx.inputs[7].default_value = (col[0] * 1.5, col[1] * 1.5, col[2] * 1.5, 1)
    c, ao = K._ao_mix(N, L, mx.outputs[2], (0.005, 0.005, 0.006), 0.06)
    L.new(c, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.95
    add = N.new("ShaderNodeMath"); add.operation = "ADD"
    L.new(wv.outputs["Fac"], add.inputs[0]); L.new(nz.outputs["Fac"], add.inputs[1])
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 1.0; bump.inputs["Distance"].default_value = 0.02
    L.new(add.outputs[0], bump.inputs["Height"]); L.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


def wood(name):
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    wv = N.new("ShaderNodeTexWave"); wv.wave_type = "BANDS"; wv.bands_direction = "Y"
    wv.inputs["Scale"].default_value = 6.0; wv.inputs["Distortion"].default_value = 6.0; wv.inputs["Detail"].default_value = 4
    L.new(tc.outputs["Object"], wv.inputs["Vector"])
    mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"
    L.new(wv.outputs["Fac"], mx.inputs[0]); mx.inputs[6].default_value = (0.3, 0.27, 0.22, 1); mx.inputs[7].default_value = (0.17, 0.15, 0.12, 1)
    c, ao = K._ao_mix(N, L, mx.outputs[2], (0.05, 0.04, 0.03), 0.04)
    L.new(c, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.85
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.5; bump.inputs["Distance"].default_value = 0.006
    L.new(wv.outputs["Fac"], bump.inputs["Height"]); L.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


SHELL = fibreglass("fibreglass")
HOOD_M = knit("knit_hood", (0.05, 0.045, 0.04))
WOOD = wood("board_wood")
CHALK = K.simple("chalk", (0.9, 0.9, 0.86), 0.95)
NAIL = K.steel("nail", (0.2, 0.18, 0.16), heat=0.0, rust=0.7, rough=0.6)
WIRE = K.steel("wire", (0.25, 0.2, 0.15), heat=0.0, rust=0.8, rough=0.6)
ROPE = K.simple("rope", (0.1, 0.075, 0.045), 0.9)  # (v2) darker: v1 read pale
CLOTH = K.simple("cloth_strip", (0.26, 0.05, 0.035), 0.9)
CANVAS = K.simple("canvas", (0.25, 0.23, 0.15), 0.9)
TIN = K.steel("fxB_lantern_tin", (0.22, 0.2, 0.17), heat=0.1, rust=0.5, rough=0.5)
FLAME = K.glow("fxG_lantern_light", (1.0, 0.62, 0.22), 3.0, base=(0.5, 0.32, 0.12))
DARK = K.simple("hood_inside", (0.008, 0.008, 0.009), 0.95)

FACE_C, FACE_R = (0, -0.18, 0.28), (0.62, 0.82, 0.86)


def face_out(P):
    return sd_ellipsoid(P, FACE_C, FACE_R)


def outline(P):
    x, z = P[..., 0], P[..., 2]
    w = 0.56 - 0.16 * np.clip(-(z - 0.05) / 0.55, 0, 1)
    return (np.sqrt((x / w) ** 2 + ((z - 0.24) / 0.8) ** 2) - 1.0) * 0.5


CRACKS = [[(0.3, 0.95), (0.22, 0.72), (0.28, 0.55)], [(-0.48, 0.3), (-0.36, 0.18), (-0.38, -0.05)], [(0.05, -0.5), (0.12, -0.36)]]


def seg2(P, a, b):
    q = np.stack([P[..., 0], P[..., 2]], -1)
    a = np.array(a); b = np.array(b)
    ab = b - a
    t = np.clip(((q - a) @ ab) / (ab @ ab), 0, 1)
    return np.linalg.norm(q - (a + t[..., None] * ab), axis=-1)


def shell(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    fo = face_out(P)
    d = np.maximum(fo, -(fo + 0.06))
    d = np.maximum(d, outline(P))
    d = np.maximum(d, y + 0.12)
    rim = np.sqrt(outline(P) ** 2 + (fo + 0.03) ** 2) - 0.035
    d = smin(d, np.maximum(rim, y + 0.1), 0.02)
    d = smin(d, sd_capsule(P, (0, -0.99, 0.62), (0, -0.82, 1.0), 0.04), 0.06)  # forehead ridge
    for s in (-1, 1):
        d = smin(d, np.maximum(sd_ellipsoid(P, (s * 0.21, -0.92, 0.42), (0.17, 0.2, 0.1)), fo - 0.03), 0.04)
    d = smin(d, sd_ellipsoid(P, (0, -1.0, 0.2), (0.07, 0.1, 0.13)), 0.05)
    h = 9.0
    for s in (-1, 1):
        q = np.stack([(x - s * 0.21) * math.cos(0.15 * s) - (z - 0.36) * math.sin(0.15 * s), (x - s * 0.21) * math.sin(0.15 * s) + (z - 0.36) * math.cos(0.15 * s)], -1)
        h = np.minimum(h, np.sqrt((q[..., 0] / 0.12) ** 2 + (q[..., 1] / 0.06) ** 2) * 0.06 - 0.06)
    for vx, vz in [(xx, zz) for xx in (-0.09, 0.0, 0.09) for zz in (-0.1, -0.2)]:
        h = np.minimum(h, np.sqrt((x - vx) ** 2 + (z - vz) ** 2) - 0.022)
    d = smax(d, -np.maximum(h, np.abs(y + 0.8) - 0.5), 0.006)
    cd = 9.0
    for c in CRACKS:
        for a, b in zip(c[:-1], c[1:]):
            cd = np.minimum(cd, seg2(P, a, b))
    cd = cd - 0.009 - 0.004 * np.sin(x * 90.0 + z * 70.0)
    d = smax(d, -np.maximum(cd, -(fo + 0.028)), 0.004)
    # a chunk broken out of the rim at the lower right
    d = smax(d, -sd_ellipsoid(P, (-0.42, -0.7, -0.2), (0.09, 0.3, 0.07)), 0.01)
    return d


m_obj = K.sdf_mesh("mask", shell, (-0.72, -1.15, -0.62), (0.72, 0.0, 1.1), 0.008, SHELL)


# ------------------------------------------------------------------ the knit hood behind, to the collar
def hood(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    th = np.arctan2(x, y)
    head = sd_ellipsoid(P, (0, 0.08, 0.36), (0.74, 0.88, 0.84))
    folds = 0.012 * np.sin(th * 5.0 + z * 2.0 + 0.7 * np.sin(th * 3.0)) * np.clip(0.9 - z, 0, 1)
    outer = head - (0.08 + folds)
    d = smin(outer, sd_capsule(P, (0, 0.1, -0.1), (0, 0.1, -0.92), 0.55 + 0.015 * np.sin(th * 9)), 0.15)
    d = smax(d, -(z + 0.95), 0.03)
    w = 0.5 - 0.12 * np.clip(-(z - 0.05) / 0.55, 0, 1)  # (v2) the opening inside the shell's outline, so its edge hides behind the shell (v1: a fin from the side)
    open_ = (np.sqrt((x / w) ** 2 + ((z - 0.24) / 0.85) ** 2) - 1.0) * 0.5
    open_ = np.maximum(open_, -(z + 0.4))
    return smax(d, -np.maximum(-open_, y + 0.2), 0.03)


hood_o = K.sdf_mesh("hood", hood, (-1.0, -0.85, -1.0), (1.0, 1.25, 1.35), 0.012, HOOD_M)
K.ball("hood_inside", 0.6, (0, -0.1, 0.25), DARK, (1.0, 0.9, 1.25), 24)


def on_mask(x, z, lift=0.0, origin=None, dirn=None):
    """A point on the shell itself (the shell's own ray cast: the hood and the rest can't block it, v0's lost the
    lantern and a board that way)."""
    o = origin if origin is not None else Vector((x, -3.0, z))
    d = dirn if dirn is not None else Vector((0, 1, 0))
    hit, loc, n, _ = m_obj.ray_cast(o, d)
    return (loc + n * lift, n) if hit else (None, None)


# ------------------------------------------------------------------ boards nailed across the chin and the right cheek
def board(name, ax, az, bx, bz, w=0.13, th=0.04):
    a, na = on_mask(ax, az); b, nb = on_mask(bx, bz)
    if not (a and b):
        return
    m, nm = on_mask((ax + bx) / 2, (az + bz) / 2)
    if m is None:
        return
    c = m  # on the surface under the middle: the shell bulges past the line between the ends (v0's board sat inside it)
    n = (na + nb + nm * 2).normalized()
    along = (b - a)
    ln = along.length + 0.12
    o = K.box(name, (ln, w, th), tuple(c + n * (th / 2 + 0.012)), (0, 0, 0), WOOD, 0.008, 2)
    # orient: local x along the board, local z along the normal
    xa = along.normalized()
    za = (n - xa * n.dot(xa)).normalized()
    ya = za.cross(xa)
    from mathutils import Matrix
    o.rotation_euler = Matrix((xa, ya, za)).transposed().to_euler()
    for t in (0.08, 0.92):  # nails near each end, one bent over
        p = a.lerp(b, t) + n * (th + 0.016)
        K.cyl("nail_head", 0.016, 0.01, tuple(p), (0, 0, 0), NAIL, 10)
    p = a.lerp(b, 0.5) + n * (th + 0.016)
    K.tube("nail", [p, p + n * 0.05, p + n * 0.06 + xa * 0.04], 0.006, NAIL, res=1)


board("board", -0.3, -0.32, 0.24, -0.38)  # (v1) ends on the shell: v0's ran off it (no board)
board("board", -0.5, 0.22, -0.18, -0.05, w=0.11)

# ------------------------------------------------------------------ the lantern at the left temple (+x), on a wire hook
# (cast before the chalk, cloth and rope: in v0 they blocked the rays and nothing was placed)
loc, n = on_mask(0.5, 0.55)
if loc is None:
    loc, n = on_mask(0, 0, origin=Vector((3.0, -0.5, 0.55)), dirn=Vector((-1, 0, 0)))
if loc:
    hook_top = loc + n * 0.03
    hang = hook_top + Vector((0.34, -0.1, 0.04))  # (v2) out clear of the hood
    K.tube("wire", [hook_top, hook_top + Vector((0.16, -0.05, 0.1)), hang + Vector((0, 0, 0.06)), hang + Vector((0, 0, -0.04))], 0.011, WIRE, res=2)
    S_ = 1.5  # (v2) 1.5x: v1 was small
    LC = hang + Vector((0, 0, -0.3))  # the lantern's middle
    K.cyl("lantern_base", 0.085 * S_, 0.05 * S_, tuple(LC + Vector((0, 0, -0.12 * S_))), (0, 0, 0), TIN, 20, 0.008)
    K.cyl("lantern_cap", 0.07 * S_, 0.05 * S_, tuple(LC + Vector((0, 0, 0.12 * S_))), (0, 0, 0), TIN, 20, 0.008)
    K.loft("lantern_chimney", lambda t: LC + Vector((0, 0, (0.14 + 0.05 * t) * S_)), lambda t: (0.045 - 0.02 * t) * S_, 6, 16, mat=TIN)
    K.ball("lantern_glass", 0.07 * S_, tuple(LC), FLAME, (1, 1, 1.35), 18)
    for k in range(4):  # the cage
        a = k * math.pi / 2 + 0.4
        o = Vector((math.cos(a), math.sin(a), 0)) * 0.08 * S_
        K.tube("lantern_cage", [LC + o + Vector((0, 0, -0.1 * S_)), LC + o * 1.12, LC + o + Vector((0, 0, 0.1 * S_))], 0.01, TIN, res=2)
    K.loft("lantern_handle", lambda t: LC + Vector((0.0, 0.07 * S_ * math.cos(math.pi * t), (0.17 + 0.09 * math.sin(math.pi * t)) * S_)), lambda t: 0.011, 16, 8, mat=TIN, cap=False)
    print("LANTERN_AT", [round(-LC.x * 0.13, 4), round(LC.z * 0.13 + 0.1, 4), round(LC.y * 0.13 - 0.02, 4)])

# ------------------------------------------------------------------ chalk tallies in fives (brow, both cheeks)
def tally(x0, z0, groups, h=0.11, step=0.022):
    for g in range(groups):
        gx = x0 + g * (step * 5.5)
        for k in range(4):
            a, n = on_mask(gx + k * step, z0 + h / 2 + 0.006 * math.sin(k * 3.1 + g))
            b, _ = on_mask(gx + k * step + 0.004, z0 - h / 2)
            if a and b:
                K.tube("chalk", [a + n * 0.004, b + n * 0.004], 0.0065, CHALK, res=1)
        a, n = on_mask(gx - 0.012, z0 - h / 2 + 0.01)
        b, _ = on_mask(gx + 3 * step + 0.014, z0 + h / 2 - 0.01)
        if a and b:
            K.tube("chalk", [a + n * 0.005, b + n * 0.005], 0.0065, CHALK, res=1)


tally(-0.34, 0.72, 5)
tally(0.2, 0.15, 2)
tally(-0.46, 0.0, 1)

# the left brow crack wired shut: wire stitches across it
for k in range(4):
    t = k / 3
    cx = 0.3 + (0.22 - 0.3) * t; cz = 0.95 + (0.72 - 0.95) * t
    a, n = on_mask(cx - 0.035, cz); b, _ = on_mask(cx + 0.035, cz - 0.01)
    if a and b:
        K.tube("wire", [a + n * 0.006, (a + b) / 2 + n * 0.018, b + n * 0.006], 0.006, WIRE, res=2)

# ------------------------------------------------------------------ a torn cloth strip round the brow, knotted at the back
ring = []
for a in np.linspace(-math.pi, math.pi, 73):
    d_ = Vector((math.sin(a), -math.cos(a), 0.0))
    zz = 0.84 - 0.18 * (1 - math.cos(a)) / 2
    tgt = m_obj if abs(a) < 0.9 else hood_o
    loc, n = K.ray_onto(tgt, Vector((0, 0.0, zz)) + d_ * 3.0, -d_)
    if loc is None:
        loc, n = K.ray_onto(hood_o, Vector((0, 0.0, zz)) + d_ * 3.0, -d_)
    if loc:
        ring.append(loc + n * 0.012)
if len(ring) > 20:
    K.loft("cloth", K.path_fn(ring + ring[:1]), lambda t: 0.07 + 0.012 * math.sin(t * 50.0), 146, 6, mat=CLOTH, profile=lambda th, t: (0.18, 1.0))
    back = max(ring, key=lambda p: p.y)
    K.ball("cloth_knot", 0.07, tuple(back + Vector((0, 0.04, 0))), CLOTH, (1.2, 0.8, 0.9), 12)
    for s in (-1, 1):
        f = K.path_fn([back + Vector((s * 0.03, 0.06, -0.02)), back + Vector((s * 0.1, 0.12, -0.25)), back + Vector((s * 0.12, 0.1, -0.48))])
        K.loft("cloth_tail", f, lambda t: 0.06 - 0.02 * t + 0.012 * math.sin(t * 30), 24, 6, mat=CLOTH, profile=lambda th, t: (0.2, 1.0))

# ------------------------------------------------------------------ rope binding round the back (from the mask's sides)
for zz, tilt in ((0.5, 0.2), (-0.05, -0.1)):
    pts = []
    for a in np.linspace(-1.0, 1.0, 41):
        ang = a * 1.95
        dirn = Vector((math.sin(ang), math.cos(ang), tilt * math.cos(ang) * 0.6)).normalized()
        loc, n = K.ray_onto(hood_o, Vector((0, 0.05, zz)) + dirn * 3.0, -dirn)
        if loc and loc.y > -0.4:
            pts.append(loc + n * 0.02)
    if len(pts) > 5:
        K.loft("rope", K.path_fn(pts), lambda t: 0.032, 120, 10, mat=ROPE)

# ------------------------------------------------------------------ a canvas pouch tied at the nape
loc, n = K.ray_onto(hood_o, Vector((0.18, 3.0, -0.45)), Vector((0, -1, 0)))
if loc:
    K.ball("pouch", 0.16, tuple(loc + n * 0.1), CANVAS, (1.0, 0.6, 1.1), 16)
    K.box("pouch_flap", (0.3, 0.05, 0.14), tuple(loc + n * 0.18 + Vector((0, 0, 0.1))), (0.3, 0, 0), CANVAS, 0.02, 2)

if K.GAME:
    raise SystemExit(0)

K.stage(head=False)
K.shoot_views("last_stand")
print("ok")

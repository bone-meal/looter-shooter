# Champion mask (hero mask 47, diary/MASK_PLANS_DROPS.md 47: the model for the colosseum / level / playtime / revive
# achievement family; the full mask from "Sunset Champion"): an arena champion's helm of our own design (base 3,
# ballistic). FRONT = a broad hammered-bronze helm, a face guard pierced in a grille of round holes, a wide brim over the
# brow, a laurel band, ribs and temple bosses on the dome (v2) (v1: no cheek guards, they read as ear muffs; the face guard wraps the cheeks). SIDE = a tall crest from the brow over the crown to the nape (stiff dyed bristles in a
# bronze holder, fxG_ so the hardest swaps can burn), the wide flaring neck guard. BACK = the crest's end, the neck guard
# to the collar.
# Run: python3 tools/blender/mask_champion.py <out dir> [all | 34,front,side,back]   (env RES / SPP)
# Game build: python3 tools/blender/mask_bake.py champion
# Dependencies: tools/blender/mask_kit.py.
import os
import sys
import math

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mask_kit as K  # noqa: E402
from mask_kit import np, sd_ellipsoid, sd_capsule, smin, smax, groove  # noqa: E402
from mathutils import Vector  # noqa: E402

GAME_FIT = {"scale": 0.13, "lift": 0.10, "back": -0.02}
SC = K.setup(471)
BAKE_ONLY = ("rivet",)


def bronze(name, col):
    """Hammered bronze: small dents all over, dark in the hollows, worn bright on the edges."""
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    vo = N.new("ShaderNodeTexVoronoi"); vo.inputs["Scale"].default_value = 26.0
    L.new(tc.outputs["Object"], vo.inputs["Vector"])
    nz = N.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 4.0; nz.inputs["Detail"].default_value = 5
    L.new(tc.outputs["Object"], nz.inputs["Vector"])
    mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"
    L.new(nz.outputs["Fac"], mx.inputs[0]); mx.inputs[6].default_value = (*col, 1)
    mx.inputs[7].default_value = (col[0] * 0.7, col[1] * 0.75, col[2] * 0.7, 1)
    c, ao = K._ao_mix(N, L, mx.outputs[2], (col[0] * 0.25, col[1] * 0.25, col[2] * 0.25), 0.05)
    L.new(c, b.inputs["Base Color"])
    b.inputs["Metallic"].default_value = 1.0
    b.inputs["Roughness"].default_value = 0.3
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.35; bump.inputs["Distance"].default_value = 0.006
    L.new(vo.outputs["Distance"], bump.inputs["Height"]); L.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


def bristle(name, col):
    """Stiff dyed horsehair: fine lengthwise streaks."""
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    w = N.new("ShaderNodeTexWave"); w.wave_type = "BANDS"; w.bands_direction = "X"
    w.inputs["Scale"].default_value = 90.0; w.inputs["Distortion"].default_value = 3.0
    L.new(tc.outputs["Object"], w.inputs["Vector"])
    mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"
    L.new(w.outputs["Fac"], mx.inputs[0]); mx.inputs[6].default_value = (*col, 1)
    mx.inputs[7].default_value = (col[0] * 0.55, col[1] * 0.5, col[2] * 0.5, 1)
    c, ao = K._ao_mix(N, L, mx.outputs[2], (col[0] * 0.2, col[1] * 0.2, col[2] * 0.2), 0.05)
    L.new(c, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.8
    if "Specular IOR Level" in b.inputs:  # (v2) less sheen: the white highlight on the red read pink
        b.inputs["Specular IOR Level"].default_value = 0.2
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.6; bump.inputs["Distance"].default_value = 0.006
    L.new(w.outputs["Fac"], bump.inputs["Height"]); L.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


BRONZE = bronze("bronze", (0.62, 0.38, 0.17))
CREST = bristle("fxG_crest", (0.2, 0.008, 0.012))  # (v2) deep crimson: v0 salmon, v1 still a little pink
LAUREL = K.steel("laurel_gold", (0.62, 0.42, 0.1), heat=0.0, rust=0.0, rough=0.25)
DARK = K.simple("dark", (0.006, 0.006, 0.007), 0.9)


# ------------------------------------------------------------------ the helm
def dome(P):
    return sd_ellipsoid(P, (0, 0.05, 0.42), (0.74, 0.86, 0.84))


def helm(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    d = dome(P)
    d = np.abs(d + 0.03) - 0.03  # a shell
    # face guard: a broad front plate standing off the face from brow to chin, curving round to the cheeks
    fg = sd_ellipsoid(P, (0, -0.1, 0.02), (0.66, 0.86, 0.72))
    face = np.maximum(np.abs(fg) - 0.03, np.maximum(y + 0.3, np.maximum(z - 0.55, -0.62 - z)))
    d = np.minimum(d, face)
    # the grille: round holes in a hex grid over the eyes and upper face (|x| < 0.42, z 0.02..0.46)
    gx = x / 0.075; gz = (z - 0.05) / 0.065
    row = np.round(gz)
    gx2 = gx - 0.5 * (row % 2)
    hole = np.hypot(gx2 - np.round(gx2), gz - row) * 0.065 - 0.024
    in_grille = (np.abs(x) < 0.44) & (z > 0.0) & (z < 0.47) & (y < -0.35)
    d = np.maximum(d, np.where(in_grille, -hole, -9.0))
    # a ridge framing the grille and a vertical bar down the middle
    frame = sd_ellipsoid(P, (0, -0.1, 0.24), (0.5, 0.95, 0.3))
    d = smin(d, np.maximum(np.abs(frame) - 0.025, np.maximum(fg - 0.03, -fg - 0.06)), 0.01)
    d = smin(d, np.maximum(np.abs(x) - 0.025, np.maximum(np.abs(fg - 0.02) - 0.035, np.abs(z - 0.24) - 0.24)), 0.01)
    # breathing slots low on the guard
    for k in range(5):
        xx = (k - 2) * 0.09
        d = smax(d, -np.maximum(sd_capsule(P, (xx, -1.0, -0.3), (xx, -1.0, -0.44), 0.018), y + 0.4), 0.004)
    # the wide brim: a flange round the dome above the face guard, drooping a little at the sides, narrow at the back
    th = np.arctan2(x, -y)
    r = np.hypot(x / 0.74, (y - 0.05) / 0.86)
    reach = 1.34 - 0.16 * np.clip((np.abs(th) - 1.6) / 1.4, 0, 1)  # (v1) wider: v0's brim read small
    zb = 0.6 - 0.06 * np.abs(np.sin(th))
    brim = np.maximum(np.abs(z - zb) - 0.022, np.maximum(r - reach, 0.9 - r))
    d = smin(d, brim, 0.03)
    # the neck guard flaring out at the back and sides to the collar
    ng = np.hypot(x, (y - 0.12)) - (0.56 + 0.16 * np.clip(-(z - 0.0) / 0.95, 0, 1))
    neck = np.maximum(np.abs(ng) - 0.03, np.maximum(z - 0.15, -0.97 - z))
    neck = np.maximum(neck, -(y + 0.1))  # open in front (the face guard closes it)
    d = smin(d, neck, 0.05)
    # (v2) the dome above the laurel was plain: raised ribs from the brim up to the crest, and a round boss on each temple
    rxy = np.hypot(x, y - 0.05)
    for th0 in (-2.3, -0.75, 0.75, 2.3):
        rib = np.maximum(np.abs(th - th0) * rxy - 0.02, np.maximum(np.abs(dome(P) + 0.01) - 0.035, 0.8 - z))
        d = smin(d, rib, 0.012)
    for sx in (-1, 1):
        a = 1.55 * sx
        c = (0.74 * 0.724 * math.sin(a), 0.05 - 0.86 * 0.724 * math.cos(a), 1.0)
        nrm = np.array(c) - np.array((0, 0.05, 0.42)); nrm /= np.linalg.norm(nrm)
        ctr = np.array(c) - nrm * 0.1
        boss = np.maximum(np.linalg.norm(P - ctr, axis=-1) - 0.135, np.abs(dome(P) + 0.01) - 0.045)
        d = smin(d, boss, 0.01)
        ring = np.abs(np.linalg.norm(P - ctr, axis=-1) - 0.17) - 0.014
        d = smin(d, np.maximum(ring, np.abs(dome(P) + 0.01) - 0.03), 0.008)
    for k in range(3):  # bands round the neck guard
        d = groove(d, np.where(y > -0.1, z + 0.25 + 0.22 * k, 9.0), 0.012, 0.01)
    return smax(d, -(z + 0.98), 0.02)


h = K.sdf_mesh("helm", helm, (-1.1, -1.25, -1.0), (1.1, 1.2, 1.3), 0.009, BRONZE)
K.ball("inside_dark", 0.6, (0, -0.15, 0.2), DARK, (1.0, 0.9, 1.0), 24)


# ------------------------------------------------------------------ the crest: a bronze holder over the crown, a tall bristle fan
def crest_path(t):
    a = -1.0 + 2.6 * t  # from the brow over the crown to the nape
    return Vector((0, 0.05 + 0.92 * math.sin(a), 0.42 + 0.9 * math.cos(a)))


def holder(P):
    d = 9.0
    pts = [crest_path(t) for t in np.linspace(0, 1, 30)]
    for a, b in zip(pts[:-1], pts[1:]):
        d = np.minimum(d, sd_capsule(P, tuple(a), tuple(b), 0.06))
    return d


K.sdf_mesh("crest_holder", holder, (-0.15, -1.0, -0.4), (0.15, 1.1, 1.45), 0.008, BRONZE)


def crest(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    rel = np.hypot(y - 0.05, z - 0.42)
    ang = np.arctan2(y - 0.05, z - 0.42)  # -1.0 at the brow ... 1.6 at the nape
    t = (ang + 1.0) / 2.6
    height = 0.42 * np.sin(np.clip(t, 0, 1) * math.pi) ** 0.6 + 0.04 + 0.02 * np.sin(t * 60.0)
    d = np.maximum(rel - (0.96 + height), 0.95 - rel)
    d = np.maximum(d, np.maximum(-ang - 0.95, ang - 1.55))
    w = 0.032 + 0.022 * np.clip((rel - 0.96) / 0.4, 0, 1)  # thicker toward the top (the hair splays); v0's 0.05-0.08 read as a slab
    comb = 0.03 * np.abs(np.sin(t * 140.0))  # bristle tufts along the top edge
    d = np.maximum(d, rel - (0.96 + height - comb))
    d = np.maximum(d, np.abs(x) - w)
    return d


K.sdf_mesh("crest", crest, (-0.15, -1.6, -0.6), (0.15, 1.6, 1.9), 0.008, CREST)


# ------------------------------------------------------------------ the laurel band round the dome above the brim
LEAVES = []
for a in np.linspace(-2.4, 2.4, 34):
    d_ = Vector((math.sin(a), -math.cos(a), 0.0))
    loc, n = K.ray_onto(h, Vector((0, 0.05, 0.75)) + d_ * 3.0, -d_)
    if loc:
        LEAVES.append((loc + n * 0.02, n, a))


def laurel(P):
    d = 9.0
    for k, (p, n, a) in enumerate(LEAVES):
        tang = Vector((math.cos(a), math.sin(a), 0.0))
        tilt = 0.6 if k % 2 else -0.6
        axis = (tang + Vector((0, 0, tilt))).normalized() * (1 if a < 0 else -1)
        c = p + axis * 0.05
        q = P - np.array(c)
        u = q @ np.array(axis); nn = np.array(n); v = q @ nn
        w = np.linalg.norm(q - np.multiply.outer(u, np.array(axis)) - np.multiply.outer(v, nn), axis=-1)
        leaf = np.sqrt((u / 0.075) ** 2 + (w / 0.032) ** 2) * 0.03 - 0.03
        d = np.minimum(d, np.maximum(leaf, np.abs(v) - 0.016))
        if k + 1 < len(LEAVES):
            d = np.minimum(d, sd_capsule(P, tuple(p), tuple(LEAVES[k + 1][0]), 0.012))
    return d


if LEAVES:
    LP = np.array([p for p, n, a in LEAVES])
    K.sdf_mesh("laurel", laurel, tuple(LP.min(0) - 0.15), tuple(LP.max(0) + 0.15), 0.006, LAUREL)

# rivets along the brim's root
for a in np.linspace(-2.6, 2.6, 22):
    d_ = Vector((math.sin(a), -math.cos(a), 0.0))
    loc, n = K.ray_onto(h, Vector((0, 0.05, 0.66)) + d_ * 3.0, -d_)
    if loc:
        K.ball("rivet", 0.02, tuple(loc + n * 0.006), BRONZE, (1, 1, 0.6), 8)

if K.GAME:
    raise SystemExit(0)

K.stage(head=False)
K.shoot_views("champion")
print("ok")

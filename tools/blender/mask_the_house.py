# The House mask (hero mask 49, diary/MASK_PLANS_DROPS.md 49: the model for the card game / casino achievement family;
# the full mask from "The Full Binder"): an oversized court-card king's head (base 4, mascot), the head a thick rounded
# card slab. FRONT = a stylised court-card king in low relief (crown, almond eyes, curled moustache, a square-cut beard,
# a robe collar in red, blue and gold, a sword upright at his side (v2), suit pips in the corners) inside the card's gold border.
# SIDE = the slab's rounded edge with gold foil bands (fxG_ foil), a heart, the side striped like a deck's edge (v2). BACK = the same king upside down, the card's mirror.
# Run: python3 tools/blender/mask_the_house.py <out dir> [all | 34,front,side,back]   (env RES / SPP)
# Game build: python3 tools/blender/mask_bake.py the_house
# Dependencies: tools/blender/mask_kit.py.
import os
import sys
import math

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mask_kit as K  # noqa: E402
from mask_kit import np, sd_ellipsoid, sd_capsule, smin, smax, groove  # noqa: E402
from mathutils import Vector  # noqa: E402

GAME_FIT = {"scale": 0.13, "lift": 0.10, "back": -0.02}
SC = K.setup(491)
BAKE_ONLY = ("eye", "pip_small")

CARD = K.simple("card_stock", (0.86, 0.84, 0.78), 0.38)
FOIL = K.steel("fxG_foil", (0.72, 0.52, 0.16), heat=0.0, rust=0.0, rough=0.18)
SKIN = K.simple("card_skin", (0.86, 0.66, 0.5), 0.5)
BEARD = K.simple("card_beard", (0.42, 0.24, 0.1), 0.6)
RED = K.simple("card_red", (0.62, 0.06, 0.05), 0.45)
BLUE = K.simple("card_blue", (0.08, 0.16, 0.5), 0.45)
YEL = K.simple("card_yellow", (0.85, 0.65, 0.12), 0.45)
INK = K.simple("card_ink", (0.02, 0.02, 0.025), 0.5)
STEEL = K.steel("card_sword", (0.6, 0.62, 0.66), heat=0.0, rust=0.0, rough=0.25)


def deck_edge(name):
    """(v2) the slab's sides striped like the edge of a stacked deck: fine cream and shadow lines."""
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    w = N.new("ShaderNodeTexWave"); w.wave_type = "BANDS"; w.bands_direction = "Z"
    w.inputs["Scale"].default_value = 5.5; w.inputs["Distortion"].default_value = 0.3  # coarse enough to survive the bake
    L.new(tc.outputs["Object"], w.inputs["Vector"])
    gt = N.new("ShaderNodeMath"); gt.operation = "GREATER_THAN"; gt.inputs[1].default_value = 0.72
    L.new(w.outputs["Fac"], gt.inputs[0])
    mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"
    L.new(gt.outputs[0], mx.inputs[0]); mx.inputs[6].default_value = (0.86, 0.84, 0.78, 1); mx.inputs[7].default_value = (0.5, 0.46, 0.4, 1)
    L.new(mx.outputs[2], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.5
    return m


EDGE = deck_edge("card_edge")

HW, HD, HH = 0.78, 0.64, 1.1  # the slab's half width / depth / height
ZC = 0.12  # its centre height
R = 0.16  # edge rounding (the design must sit on the flat of the face: v1 at 0.3 left the border floating off the corners)


def slab_sd(P, grow=0.0):
    x, y, z = P[..., 0], P[..., 1] - 0.04, P[..., 2] - ZC
    q = np.stack([np.abs(x) - (HW - R), np.abs(y) - (HD - R), np.abs(z) - (HH - R)], -1)
    out = np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(np.max(q, -1), 0) - R - grow
    return out


def slab(P):
    d = slab_sd(P)
    d = np.maximum(d, -slab_sd(P, -0.05))  # a shell
    d = smax(d, -(P[..., 2] + 0.97), 0.02)
    # the neck opening
    return smax(d, -np.maximum(np.hypot(P[..., 0], P[..., 1] - 0.08) - 0.5, P[..., 2] + 0.5), 0.03)


body = K.sdf_mesh("card", slab, (-0.95, -0.8, -1.0), (0.95, 0.85, 1.35), 0.01, CARD)

FRONT_Y = 0.04 - HD
BACK_Y = 0.04 + HD


def face_frame(side):
    """(u, v) on a card face -> world. side +1 = front (upright), -1 = back (upside down: the card's mirror)."""
    y0 = FRONT_Y if side > 0 else BACK_Y

    def uvw(P):
        x, y, z = P[..., 0], P[..., 1], P[..., 2]
        u = x  # seen from behind x flips; upside down flips it back
        v = (z - ZC) if side > 0 else -(z - ZC)
        w = (y0 - y) if side > 0 else (y - y0)  # height above the face
        return u, v, w
    return uvw, y0


def relief(name, sd2, h, mat, side, lift=0.0, res=0.005):
    """A raised relief of the 2D shape sd2(u, v) on a card face, h tall, starting `lift` above the face."""
    uvw, y0 = face_frame(side)

    lo, hi = lift - 0.012, lift + h  # (v2) sunk a little into what it sits on: flush bottoms welded into the card in the bake and stopped the decimate (57k tris)

    def f(P):
        u, v, w = uvw(P)
        return np.maximum(sd2(u, v), np.abs(w - (lo + hi) / 2) - (hi - lo) / 2)
    ylo, yhi = (y0 - 0.15, y0 + 0.02) if side > 0 else (y0 - 0.02, y0 + 0.15)
    return K.sdf_mesh(name, f, (-HW - 0.02, ylo, ZC - HH - 0.02), (HW + 0.02, yhi, ZC + HH + 0.02), res, mat)


def rrect(u, v, cu, cv, hu, hv, r):
    q = np.stack([np.abs(u - cu) - (hu - r), np.abs(v - cv) - (hv - r)], -1)
    return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(np.max(q, -1), 0) - r


def seg(u, v, a, b, r):
    au, av = a; bu, bv = b
    pu, pv = u - au, v - av
    du, dv = bu - au, bv - av
    t = np.clip((pu * du + pv * dv) / (du * du + dv * dv), 0, 1)
    return np.hypot(pu - du * t, pv - dv * t) - r


def heart(u, v, cu, cv, s):
    """A heart s across (two lobes over a point), centred at (cu, cv). (v0's spilled past the card as triangles.)"""
    x = np.abs(u - cu) / s; y = (v - cv) / s
    lobe = np.hypot(x - 0.25, y - 0.15) - 0.27
    point = np.maximum(x * 1.1 + (-y) * 0.85 - 0.42, y - 0.2)
    return np.minimum(lobe, np.maximum(point, -y - 0.6)) * s


# the king's design on one face (u right, v up, origin the card's centre)
def border(u, v):
    outer = rrect(u, v, 0, 0, HW - 0.18, HH - 0.17, 0.1)
    return np.maximum(outer, -(outer + 0.035))


def crown(u, v):
    band = rrect(u, v, 0, 0.62, 0.3, 0.06, 0.02)
    pts = 9.0
    for k in range(5):
        cu = (k - 2) * 0.14
        hgt = 0.2 if k % 2 == 0 else 0.14
        tri = np.maximum(np.abs(u - cu) * 2.2 + (v - 0.66) * 1.0 - hgt * 1.0, 0.66 - v)
        pts = np.minimum(pts, np.maximum(tri, v - (0.66 + hgt + 0.02)))
        pts = np.minimum(pts, np.hypot(u - cu, v - (0.66 + hgt + 0.02)) - 0.03)
    return np.minimum(band, pts)


def face2(u, v):
    return np.hypot(u / 0.25, (v - 0.32) / 0.27) * 0.25 - 0.25


def beard(u, v):
    b = rrect(u, v, 0, 0.06, 0.24, 0.2, 0.06)
    return np.maximum(b, -(np.hypot(u / 0.09, (v - 0.17) / 0.03) - 1.0) * 0.03)  # the mouth, a gap in the beard


def moustache(u, v):
    d = 9.0
    for s in (-1, 1):
        d = np.minimum(d, seg(u, v, (s * 0.02, 0.22), (s * 0.13, 0.2), 0.03))
        d = np.minimum(d, seg(u, v, (s * 0.13, 0.2), (s * 0.2, 0.26), 0.02))
    return d


def nose(u, v):
    return seg(u, v, (0, 0.4), (0, 0.27), 0.035)


def eyes(u, v):
    d = 9.0
    for s in (-1, 1):
        d = np.minimum(d, np.hypot((u - s * 0.1) / 0.055, (v - 0.4) / 0.022) * 0.022 - 0.022)
    return d


def brows(u, v):
    d = 9.0
    for s in (-1, 1):
        d = np.minimum(d, seg(u, v, (s * 0.04, 0.46), (s * 0.17, 0.47), 0.014))
    return d


def robe(u, v, part):
    """The robe below the beard: a V collar of bands (part: 0 red field, 1 blue band, 2 yellow trim)."""
    field = rrect(u, v, 0, -0.47, 0.5, 0.39, 0.06)
    vband = np.abs(np.abs(u) * 1.1 - (-(v + 0.12)) * 0.55) - 0.05  # a V
    vband = np.maximum(vband, np.maximum(v + 0.12, -0.9 - v))
    trim = np.abs(vband + 0.035) - 0.012
    if part == 0:
        return np.maximum(field, -vband)
    if part == 1:
        return np.maximum(vband, field)
    return np.maximum(trim, field)


def sword(u, v, part):
    """(v2) held upright at the king's side, over the robe and clear of the face and crown (v1's lay behind him, hidden)."""
    if part == 0:  # the blade, tapering to a point beside the crown
        half = 0.035 * np.clip((0.58 - v) / 0.12, 0.15, 1.0)
        return np.maximum(np.abs(u + 0.46) - half, np.maximum(v - 0.58, -0.27 - v))
    guard = seg(u, v, (-0.56, -0.3), (-0.36, -0.3), 0.025)
    grip = seg(u, v, (-0.46, -0.3), (-0.46, -0.48), 0.022)
    return np.minimum(np.minimum(guard, grip), np.hypot(u + 0.46, v + 0.52) - 0.04)


def pips(u, v):
    return np.minimum(heart(u, v, -HW + 0.34, HH - 0.34, 0.16), heart(-u, -v, -HW + 0.34, HH - 0.34, 0.16))


def big(fn, k=1.2, c=0.05):
    """(v1) the king 1.2x about the card's middle (v0's face was small for the card)."""
    return lambda u, v: fn(u / k, c + (v - c) / k) * k


crown, face2, beard, moustache, nose, eyes, brows = (big(f) for f in (crown, face2, beard, moustache, nose, eyes, brows))

for side in (1, -1):
    sfx = "" if side > 0 else "_back"
    relief("border" + sfx, border, 0.025, FOIL, side)
    relief("sword" + sfx, lambda u, v: sword(u, v, 0), 0.07, STEEL, side)
    relief("sword_hilt" + sfx, lambda u, v: sword(u, v, 1), 0.085, YEL, side)
    relief("robe" + sfx, lambda u, v: robe(u, v, 0), 0.03, RED, side, 0.0)
    relief("robe_band" + sfx, lambda u, v: robe(u, v, 1), 0.045, BLUE, side, 0.0)
    relief("robe_trim" + sfx, lambda u, v: robe(u, v, 2), 0.055, YEL, side, 0.0)
    relief("crown" + sfx, crown, 0.06, FOIL, side)
    relief("face" + sfx, face2, 0.05, SKIN, side)
    relief("beard" + sfx, beard, 0.075, BEARD, side, 0.0)
    relief("moustache" + sfx, moustache, 0.04, BEARD, side, 0.06)
    relief("nose" + sfx, nose, 0.035, SKIN, side, 0.05)
    relief("eye" + sfx, eyes, 0.012, INK, side, 0.05)
    relief("brow" + sfx, brows, 0.015, BEARD, side, 0.05)
    relief("pip" + sfx, pips, 0.03, RED, side)


# (v1) a big heart on each side of the slab (v0's sides were blank white)
for sx in (-1, 1):
    def side_heart(P, sx=sx):
        x, y, z = P[..., 0], P[..., 1], P[..., 2]
        u = -(y - 0.04) * sx; v = z - ZC
        w = sx * x - (HW - 0.015)
        return np.maximum(heart(u, v, 0, -0.05, 0.62), np.abs(w - 0.02) - 0.02)
    K.sdf_mesh("side_heart", side_heart, (sx * HW - 0.2, -0.8, -1.0), (sx * HW + 0.2, 0.85, 1.35), 0.006, RED)

# (v2) the sides striped like a deck's edge (v1's plain white round the heart)
for sx in (-1, 1):
    def side_panel(P, sx=sx):
        x, y, z = P[..., 0], P[..., 1], P[..., 2]
        w = sx * x - (HW + 0.005)  # standing just proud of the side (inside it the panel rendered black)
        return np.maximum(np.abs(w) - 0.008, np.maximum(np.abs(y - 0.04) - (HD - 0.12), np.abs(z - ZC) - (HH - R)))
    K.sdf_mesh("side_edge", side_panel, (sx * HW - 0.1, -0.8, -1.0), (sx * HW + 0.1, 0.85, 1.35), 0.006, EDGE)

# gold foil bands round the slab's edges (where the faces turn into the sides)
def foil_edge(P):
    s = slab_sd(P)
    y = P[..., 1] - 0.04
    return np.maximum(np.abs(s) - 0.012, np.abs(np.abs(y) - (HD - 0.06)) - 0.035)


K.sdf_mesh("foil_edge", foil_edge, (-0.95, -0.8, -1.0), (0.95, 0.85, 1.35), 0.008, FOIL)

if K.GAME:
    raise SystemExit(0)

K.stage(head=False)
K.shoot_views("the_house")
print("ok")

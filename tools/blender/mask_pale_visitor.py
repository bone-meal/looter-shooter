# Pale Visitor mask (elite / mob mask 27, diary/DECISIONS_SKINS.md B27 "oversized pure matte white mascot head,
# featureless except two black slits", plan in diary/MASK_PLANS_DROPS.md 27): nothing to read, nothing to like.
# v5 (director 2026-12-03: v1 "looks terrible", v2 "a white ball, no definition", card "Tall alien visitor"): a grey's
# head in old-white felt: an inverted egg from the front (wide temples, the face narrowing to a small chin), the long
# skull swept up and back in two lobes with twin ridges, a flat face plane tipped back with a firm edge, big almond
# hollows holding the two short black slits, a long thin neck in soft folds widening to the collar. Effect (card): a
# faint cold light deep in the slits (fxR_) that blinks shut now and then.
# Run: python3 tools/blender/mask_pale_visitor.py <out dir> [all | 34,front,side,back]   (env RES / SPP)
# Game build: python3 tools/blender/mask_bake.py pale_visitor
# Dependencies: tools/blender/mask_kit.py.
import os
import sys
import math

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mask_kit as K  # noqa: E402
from mask_kit import np, sd_box, smin, smax  # noqa: E402

GAME_FIT = {"scale": 0.13, "lift": 0.10, "back": -0.02}
SC = K.setup(271)


def felt_white(name, col=(0.8, 0.79, 0.75), nap=0.3, dingy=0.35):
    """Old-white felt over foam: matte (no shine), a fine nap, grey in the seams and folds (AO), dingy low down
    and in faint blotches (a costume that has been worn for years)."""
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    sep = N.new("ShaderNodeSeparateXYZ"); L.new(tc.outputs["Object"], sep.inputs[0])
    low = N.new("ShaderNodeMapRange"); low.inputs["From Min"].default_value = -0.2; low.inputs["From Max"].default_value = -0.95
    low.inputs["To Max"].default_value = dingy
    L.new(sep.outputs[2], low.inputs["Value"])
    blot = N.new("ShaderNodeTexNoise"); blot.inputs["Scale"].default_value = 2.2; blot.inputs["Detail"].default_value = 6
    L.new(tc.outputs["Object"], blot.inputs["Vector"])
    bm = N.new("ShaderNodeMapRange"); bm.inputs["From Min"].default_value = 0.55; bm.inputs["From Max"].default_value = 0.75
    bm.inputs["To Max"].default_value = dingy * 0.6
    L.new(blot.outputs["Fac"], bm.inputs["Value"])
    amt = N.new("ShaderNodeMath"); amt.operation = "ADD"
    L.new(low.outputs["Result"], amt.inputs[0]); L.new(bm.outputs["Result"], amt.inputs[1])
    mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"
    L.new(amt.outputs[0], mx.inputs[0]); mx.inputs[6].default_value = (*col, 1)
    mx.inputs[7].default_value = (col[0] * 0.72, col[1] * 0.7, col[2] * 0.64, 1)  # dinge: a yellow-grey
    c, ao = K._ao_mix(N, L, mx.outputs[2], (col[0] * 0.42, col[1] * 0.41, col[2] * 0.4), 0.05)
    L.new(c, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 1.0
    b.inputs["Specular IOR Level"].default_value = 0.12
    b.inputs["Sheen Weight"].default_value = 0.35  # the nap catches grazing light
    b.inputs["Sheen Roughness"].default_value = 0.6
    fz = N.new("ShaderNodeTexNoise"); fz.inputs["Scale"].default_value = 180.0; fz.inputs["Detail"].default_value = 3
    L.new(tc.outputs["Object"], fz.inputs["Vector"])
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = nap; bump.inputs["Distance"].default_value = 0.002
    L.new(fz.outputs["Fac"], bump.inputs["Height"]); L.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


WHITE = felt_white("felt_white")
JERSEY = felt_white("jersey_white", (0.74, 0.73, 0.7), 0.15, 0.45)
SLIT_LIGHT = K.glow("fxR_slit_light", (0.82, 0.9, 1.0), 3.5, base=(0.01, 0.01, 0.012))  # (director: "It also needs an effect" -> card: a faint cold light deep in the slits that blinks shut now and then (fx blink_every))

# (v4, director card 2026-12-03 "Tall alien visitor" after v2 "a white ball, no definition" and a hard-planes try that
# read as a helmet): the outline does the work. A very long cranium swept far up and back over a narrow face (wide at
# the temples, tapering to a small chin), a flat face plane with a crisp edge, two slits in shallow tilted hollows,
# twin ridges running from the brow corners back along the cranium, and a long neck bunched in folds down to a flared
# base at the collar.


def plane(P, n, through):
    """Signed distance to the plane with normal n through a point (positive on the n side = cut away)."""
    n = np.array(n, dtype=float); n /= np.linalg.norm(n)
    return P @ n - float(np.dot(n, through))


def sd_ell(P, c, r):
    from mask_kit import sd_ellipsoid
    return sd_ellipsoid(P, c, r)


CRAN_C = np.array([0.0, 0.18, 0.55])  # (v4c) the skull: wide at the temples, long, swept up and back
CRAN_R = (0.66, 0.92, 0.72)
CRAN_TILT = math.radians(26.0)
LIFT = np.array([0.0, 0.0, 0.05])  # (v6) the head sits low on the wide neck (the neck must fit a real one, so it is kept short)
FACE_Y = -0.62  # (the slits' depth reference)
EYE_Z = 0.12
SLIT_X = 0.25
SLIT_HALF = (0.1, 0.021)  # (v6) a little taller so the light reads in daylight
SLIT_TILT = math.radians(14.0)  # outer ends a little up


def cranium(P):
    q = P - CRAN_C
    c, s = math.cos(CRAN_TILT), math.sin(CRAN_TILT)
    y = q[..., 1] * c - q[..., 2] * s
    z = q[..., 1] * s + q[..., 2] * c
    return sd_ell(np.stack([q[..., 0], y, z], -1), (0, 0, 0), CRAN_R)


def slit_box(P, grow=0.0):
    d = 9.0
    c, s_ = math.cos(SLIT_TILT), math.sin(SLIT_TILT)
    for s in (-1, 1):
        qx = (P[..., 0] - s * SLIT_X) * s
        qz = P[..., 2] - EYE_Z
        u = qx * c + qz * s_
        v = -qx * s_ + qz * c
        d = np.minimum(d, np.hypot(np.maximum(np.abs(u) - SLIT_HALF[0] + SLIT_HALF[1], 0), v) - SLIT_HALF[1] - grow)
    return d


def ridge_dist(P, s):
    """Distance to the ridge line running from the brow corner back over the cranium (one side)."""
    a = np.array([s * 0.36, -0.46, 0.45]); b = np.array([s * 0.3, 0.4, 1.28]); e = np.array([s * 0.22, 1.05, 1.22])
    out = 9.0
    for p0, p1 in ((a, b), (b, e)):
        ba = p1 - p0; pa = P - p0
        t = np.clip((pa @ ba) / (ba @ ba), 0, 1)
        out = np.minimum(out, np.linalg.norm(pa - t[..., None] * ba, axis=-1))
    return out


def neck(P):
    """(v6, director: "The neck would be too thin for a model") a neck wide enough for the wearer's own (radius 0.48
    round the body's neck line, y 0.1) in soft stacked folds, flaring at the collar to close over the shirt's
    opening (v5's thin neck showed it from 3/4)."""
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    cy = 0.08
    r = np.hypot(x, y - cy)
    th = np.arctan2(x, y - cy)
    folds = 0.016 * np.sin(z * 24.0 + 1.2 * np.sin(th * 2.0 + 0.5) + 0.7 * np.sin(th * 5.0)) * (0.65 + 0.35 * np.sin(th * 3.0 + z * 7.0))
    flare = 0.09 * np.clip((-0.75 - z) / 0.22, 0, 1) ** 2  # out over the shirt's collar
    rad = 0.5 + folds + flare
    top = -0.15 - 0.4 * np.clip((0.1 - y) / 0.5, 0, 1)  # low in front, so the chin stands clear of it
    return np.maximum(r - rad, np.maximum(z - top, -(z + 0.97)))


def head(P):
    """(v4d) a grey's head in white felt: an inverted egg from the front (wide temples, the face narrowing under the
    eyes to a small chin), the long skull swept up and back, big shallow almond hollows holding the slits."""
    P0 = P
    P = P - LIFT
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    d = smin(cranium(P), sd_ell(P, (0, -0.3, -0.02), (0.44, 0.36, 0.55)), 0.28)  # the lower face, narrower
    d = smin(d, sd_ell(P, (0, -0.48, -0.5), (0.13, 0.11, 0.11)), 0.16)  # the small chin
    d = smax(d, -(y + 0.64 - 0.24 * np.clip(z, -0.5, 0.3) - 0.04 * np.clip(-(z + 0.2) / 0.5, 0, 1)), 0.06)  # (v5) the face plane tipped well back (v4's near-vertical wall), its firm oval edge kept
    for s in (-1, 1):
        q = P - np.array([s * SLIT_X, -0.6, EYE_Z])
        c, sn = math.cos(SLIT_TILT), math.sin(SLIT_TILT)
        u = q[..., 0] * s * c + q[..., 2] * sn
        v = -q[..., 0] * s * sn + q[..., 2] * c
        d = smax(d, -(np.sqrt((u / 0.25) ** 2 + (q[..., 1] / 0.16) ** 2 + (v / 0.12) ** 2) - 1.0) * 0.12, 0.03)  # big almond hollows (they read as the eyes in shadow; only the slits are black)
        d = smax(d, plane(P, (s * 0.9, -0.35, -0.3), (s * 0.31, -0.6, -0.2)), 0.05)  # cheek planes: a crisp turn from face to side
        d = d - 0.032 * np.exp(-(ridge_dist(P, s) / 0.04) ** 2)  # the twin ridges back over the skull (v5: stronger)
    d = d + 0.05 * np.exp(-(x / 0.09) ** 2) * np.clip((y - 0.05) / 0.3, 0, 1) * (z > 0.2)  # a furrow down the middle of the skull's back: two lobes (v6 deeper)
    occ = np.abs((P - np.array([0, 0.25, 0.3])) @ np.array([0.0, -0.5, 0.866])) * (y > 0.1)  # (v6) an occipital ledge: a ridge curving round the back of the skull
    d = d - 0.03 * np.exp(-(np.where(y > 0.1, occ, 9.0) / 0.03) ** 2)
    d = smax(d, plane(P, (0, 0.55, -0.83), (0, 0.45, -0.05)), 0.1)  # (v5) the nape: a plane under the skull's back
    d = smax(d, -np.maximum(slit_box(P), y + 0.34), 0.004)  # the two slits, cut deep
    d = smax(d, -(z + 0.45), 0.12)  # the underside rounds into the neck
    return smin(d, neck(P0), 0.07)  # (v6) the neck is part of the head: no rim where they meet


K.sdf_mesh("head", head, (-0.72, -0.85, -1.0), (0.72, 1.6, 2.05), 0.01, WHITE)


def slit_void(P):
    """Deep in the slits: a faint cold light (fxR_, blinks in the game)."""
    P = P - LIFT
    return np.maximum(slit_box(P, 0.05), np.abs(P[..., 1] + 0.36) - 0.04)


K.sdf_mesh("slit_void", slit_void, (-0.5, -0.6, -0.03), (0.5, -0.3, 0.42), 0.006, SLIT_LIGHT)



if K.GAME:
    raise SystemExit(0)

K.stage(head=False)
K.shoot_views("pale_visitor")
print("ok")

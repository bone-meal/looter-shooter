# Golden Jackal mask (elite 25, diary/DECISIONS_SKINS.md B25, plan in diary/MASK_PLANS_DROPS.md): a sleek jackal head
# beaten from polished gold in the manner of an old tomb guardian (animal, base 8; our own design). FRONT = a long
# muzzle with a real jaw closed to a fine point, a black nose, sharp facets, almond eyes lined in black enamel with
# amber light (fxR_), black inlay lines over brow and cheek, a beaded collar. SIDE = tall leaf-shaped ears (black
# enamel hollows with gold ridges, gold cuffs), the muzzle's profile, a hinged gold cheek plate. BACK = (v4, director
# 2026-12-03) a GOLD PLATE HOOD: a crown cap with a crest rib, then overlapping lames stepping down to the collar.
# Run: python3 tools/blender/mask_golden_jackal.py <out dir> [all | 34,front,side,back]   (env RES / SPP)
# Game build: python3 tools/blender/mask_bake.py golden_jackal
# Dependencies: tools/blender/mask_kit.py.
import os
import sys
import math

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mask_kit as K  # noqa: E402
from mask_kit import np, sd_ellipsoid, sd_capsule, smin, smax, groove  # noqa: E402
from mathutils import Vector  # noqa: E402

GAME_FIT = {"scale": 0.13, "lift": 0.10, "back": -0.02}
# The game mesh: the hood's thin stepped shell and the sunk strips would not decimate (stalled at 11k tris and ate the
# muzzle), so the low poly is one solid stand-in (low_body = head + the hood's outer skin + cheek plates) with the
# lames, slots, linings and inlay all baked into its maps.
BAKE_ONLY = ("head", "hood", "inlay", "cheek_liner")
LOW_ONLY = ("low_body",)
SC = K.setup(251)


def gold(name, col=(0.85, 0.5, 0.08), rough=0.18):
    """Polished gold: deep warm colour (the game sun washes pale gold to cream), faint hammer dimples, bright edges."""
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    geo = N.new("ShaderNodeNewGeometry")
    ed = N.new("ShaderNodeMapRange"); ed.inputs["From Min"].default_value = 0.5; ed.inputs["From Max"].default_value = 0.6
    L.new(geo.outputs["Pointiness"], ed.inputs["Value"])
    mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"
    L.new(ed.outputs["Result"], mx.inputs[0])
    mx.inputs[6].default_value = (*col, 1); mx.inputs[7].default_value = (min(col[0] * 1.15, 1), col[1] * 1.2, col[2] * 1.4, 1)
    c, ao = K._ao_mix(N, L, mx.outputs[2], (0.25, 0.12, 0.02), 0.04)
    L.new(c, b.inputs["Base Color"])
    b.inputs["Metallic"].default_value = 1.0
    b.inputs["Roughness"].default_value = rough
    dim = N.new("ShaderNodeTexVoronoi"); dim.inputs["Scale"].default_value = 26.0
    L.new(tc.outputs["Object"], dim.inputs["Vector"])
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.06; bump.inputs["Distance"].default_value = 0.002
    L.new(dim.outputs["Distance"], bump.inputs["Height"]); L.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


GOLD = gold("gold")
GOLD_CLOTH = gold("gold_cloth", (0.8, 0.46, 0.07), 0.24)
ENAMEL = K.simple("black_enamel", (0.006, 0.008, 0.012), 0.12)
EYE = K.glow("fxR_amber_eye", (1.0, 0.5, 0.08), 4.0, base=(0.4, 0.2, 0.02))
DARK = K.simple("eye_dark", (0.004, 0.004, 0.004), 0.9)

M0 = np.array([0.0, -0.55, 0.24]); M1 = np.array([0.0, -1.78, 0.02])  # long, narrow, fine-pointed muzzle
R0 = (0.28, 0.27); R1 = (0.07, 0.08)
L0 = np.array([0.0, -0.5, -0.1]); L1 = np.array([0.0, -1.6, -0.05])  # (v2) a real lower jaw under it: no beak from the side
Q0 = (0.25, 0.17); Q1 = (0.05, 0.05)


def along(P, a, b):
    ax = b - a
    return np.clip(((P - a) @ ax) / (ax @ ax), 0.0, 1.0)


def wedge(P, a, b, r0, r1, p=1.75):
    """A tapering tube with a diamond-ish (faceted) cross-section (p < 2)."""
    t = along(P, a, b)
    c = a + (b - a) * t[..., None]
    rx = r0[0] + (r1[0] - r0[0]) * t ** 1.5  # (v2) stays deep further along, then closes: a muzzle, not a beak
    rz = r0[1] + (r1[1] - r0[1]) * t ** 1.5
    q = P - c
    se = (np.abs(q[..., 0] / rx) ** p + np.abs(q[..., 2] / rz) ** p) ** (1.0 / p)
    d = (se - 1.0) * np.minimum(rx, rz)
    ax = (b - a) / np.linalg.norm(b - a)
    d = np.maximum(d, -((P - a) @ ax) - 0.05)
    return np.maximum(d, (P - b) @ ax - 0.02)


def facet(d, P, n, off, k=0.02):
    """Planes a flat facet off the form (n points out of it)."""
    n = np.array(n, dtype=float); n /= np.linalg.norm(n)
    return smax(d, P @ n - off, k)


def head(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    d = sd_ellipsoid(P, (0, 0.0, 0.28), (0.66, 0.84, 0.78))
    d = smax(d, y - 0.8, 0.2)
    d = smin(d, wedge(P, M0, M1, R0, R1), 0.14)
    d = smin(d, wedge(P, L0, L1, Q0, Q1), 0.06)
    for s in (-1, 1):  # sharp planes on the skull only (planes through the muzzle had cut it into a flat triangle)
        skull_only = y > -0.85
        d = np.where(skull_only, facet(d, P, (s * 0.7, -0.4, 0.55), 0.7), d)
        d = np.where(skull_only, facet(d, P, (s * 0.9, -0.2, -0.3), 0.6), d)
        d = facet(d, P, (s * 0.45, 0.2, 0.87), 0.84)
        d = smax(d, -sd_ellipsoid(P, (s * 0.27, -0.76, 0.36), (0.11, 0.06, 0.05)), 0.02)  # almond eye socket
    d = smin(d, sd_ellipsoid(P, (0, -1.79, 0.07), (0.06, 0.05, 0.045)), 0.03)  # nose tip
    # (v2) jowls and throat: the head is solid down to the collar (v1 read as a beak with the cloth's inside under it)
    d = smin(d, sd_ellipsoid(P, (0, -0.52, -0.08), (0.42, 0.42, 0.33)), 0.12)
    d = smin(d, sd_capsule(P, (0, -0.48, -0.12), (0, -0.18, -0.82), 0.29), 0.16)
    for s in (-1, 1):
        d = smin(d, sd_ellipsoid(P, (s * 0.25, -0.62, 0.1), (0.17, 0.22, 0.15)), 0.08)  # cheeks where the muzzle meets the face
        d = smax(d, -sd_ellipsoid(P, (s * 0.035, -1.83, 0.06), (0.018, 0.03, 0.014)), 0.006)  # nostrils
    d = groove(d, np.where((np.abs(x) < 0.14) & (y < -0.6), z + 0.075 + 0.02 * (y + 0.6), 9.0), 0.012, 0.008, 0.0)  # the closed mouth line
    # neck under the head cloth, to the collar
    d = smin(d, sd_capsule(P, (0, 0.06, -0.4), (0, 0.08, -0.95), 0.44), 0.15)
    return smax(d, -(z + 0.98), 0.03)


INLAY_PATHS = []  # front-view polylines (x, z) of the black inlay over brow and cheek, each mirrored
for s in (-1, 1):
    INLAY_PATHS.append([(s * 0.12, 0.47), (s * 0.27, 0.44), (s * 0.42, 0.38), (s * 0.5, 0.3)])  # over the brow
    INLAY_PATHS.append([(s * 0.38, 0.3), (s * 0.46, 0.2), (s * 0.5, 0.06), (s * 0.46, -0.06)])  # the long kohl tail down the cheek


def inlay_field(P):
    x, z = P[..., 0], P[..., 2]
    d = np.full(x.shape, 9.0)
    for pts in INLAY_PATHS:
        for (a, b) in zip(pts, pts[1:]):
            ex, ez = b[0] - a[0], b[1] - a[1]
            t = np.clip(((x - a[0]) * ex + (z - a[1]) * ez) / (ex * ex + ez * ez), 0, 1)
            d = np.minimum(d, np.hypot(x - a[0] - t * ex, z - a[1] - t * ez))
    for s in (-1, 1):  # eye liner: a ring round each almond socket
        q = np.sqrt(((x - s * 0.27) / 0.13) ** 2 + ((z - 0.36) / 0.075) ** 2)
        d = np.minimum(d, np.abs(q - 1.0) * 0.07)
    return np.where(P[..., 1] < -0.4, d, 9.0)


def head_inlaid(P):
    d = head(P)
    return groove(d, inlay_field(P), 0.01, 0.018, 0.0)


face = K.sdf_mesh("head", head_inlaid, (-0.85, -1.85, -1.02), (0.85, 1.0, 1.15), 0.009, GOLD)
K.sdf_mesh("inlay", lambda P: np.maximum(inlay_field(P) - 0.016, np.abs(head(P) + 0.006) - 0.008),
           (-0.65, -1.1, -0.2), (0.65, -0.4, 0.6), 0.005, ENAMEL)
K.ball("nose_enamel", 0.05, (0, -1.8, 0.08), ENAMEL, (1.3, 1.0, 0.9), 14)
for s in (-1, 1):
    K.ball("eye_dark", 0.1, (s * 0.27, -0.66, 0.36), DARK, (1.1, 0.8, 0.6), 14)
    K.ball("eye", 0.04, (s * 0.27, -0.735, 0.36), EYE, (1.6, 0.6, 0.75), 14)  # a slit of amber in the socket ((v4b) forward: it sat inside eye_dark and never showed)

# ------------------------------------------------------------------ the ears: tall, pointed, straight up
# (v2) a leaf-shaped ear swelling out from a narrow root and curving back to its tip, cupped (a thick gold rim round a
# black enamel hollow with three gold ridges), a cuff of gold and enamel round its root
def ear_at(s, t):
    base = Vector((s * 0.36, -0.05, 0.84)); tip = Vector((s * 0.5, 0.14, 1.98))
    return base.lerp(tip, t) + Vector((s * 0.05, -0.07, 0.0)) * math.sin(math.pi * t)


def ear_width(t):
    return 0.2 + 0.16 * math.sin(math.pi * min(t * 1.35, 1.0)) * (1 - t) ** 0.6 - 0.18 * t ** 2 + 0.01


for s in (-1, 1):
    K.loft("ear", lambda t, s=s: ear_at(s, t), ear_width, 48, 18, mat=GOLD, profile=lambda th, t: (1.0, 0.3 + 0.1 * math.cos(th)))
    K.loft("ear_enamel", lambda t, s=s: ear_at(s, t) + Vector((0, -0.075, 0)), lambda t: ear_width(t) * 0.74, 44, 16, mat=ENAMEL,
           profile=lambda th, t: (1.0, 0.14))
    for k in (-1, 0, 1):  # gold ridges inside the hollow
        K.loft("ear_ridge", lambda t, s=s, k=k: ear_at(s, 0.12 + 0.62 * t) + Vector((s * k * 0.07 * (1 - t), -0.11, 0)),
               lambda t: 0.014 * (1 - 0.6 * t), 24, 8, mat=GOLD)
    root = Vector((s * 0.37, -0.04, 0.88))
    for j, (zz, mat) in enumerate(((0.0, GOLD), (0.06, ENAMEL), (0.12, GOLD))):
        ring = [root + Vector((0.21 * math.cos(a), 0.09 * math.sin(a), zz)) for a in np.linspace(0, 2 * math.pi, 25)]
        K.tube("ear_cuff", ring, 0.028, mat, res=3)


# ------------------------------------------------------------------ (v4) the gold plate hood
# Director 2026-12-03: "The headdress looks bad" -> a hood of overlapping gold armour bands shaped to the skull and
# neck (v1-v3 had a striped head cloth): a smooth crown cap with a raised crest rib, then lames stepping down the back
# and sides to the collar (each lame's lower edge stands proud over the next, an enamel line in every joint, a rivet
# at each end), and a hinged cheek plate each side in front of the neck.
LAME_TOP, LAME_STEP = 0.6, 0.155  # the crown cap ends at z 0.6; the lames below it are 0.155 high


def hood_shell(P):
    hd = sd_ellipsoid(P, (0, 0.05, 0.3), (0.67, 0.81, 0.77))
    return smin(hd, sd_capsule(P, (0, 0.12, 0.2), (0, 0.12, -0.95), 0.58), 0.18)


def lame_frac(z):
    """0 at a lame's lower edge rising to 1 at its top (below the crown cap)."""
    return np.mod((LAME_TOP - z) / LAME_STEP, 1.0)


def hood(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    hd = hood_shell(P)
    proud = np.where(z < LAME_TOP, 0.026 * (1.0 - lame_frac(z)) ** 1.6, 0.0)  # each lame thick at its lower edge
    d = np.abs(hd - 0.015 - proud) - 0.024
    d = smax(d, -np.maximum(joint_dist(z) - 0.013, 0.022 - hd), 0.004)  # (v4b) a slot in every joint shows the enamel strip
    d = smax(d, -(y + 0.25), 0.03)  # it frames the face from the temples back
    for s in (-1, 1):
        d = smin(d, cheek_plate(P, s), 0.03)
    d = smax(d, -sd_ellipsoid(P, (0, 0.05, 0.25), (0.6, 0.76, 0.72)), 0.02)  # hollow: the head is under it
    return smax(d, -(z + 0.98), 0.02)


def cheek_plate(P, s):
    """A hinged plate from the temple down to the collar in front of the neck, slightly curved, rounded corners."""
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    w = 0.16 + 0.05 * np.clip((-z - 0.1) / 0.8, 0, 1)
    across = np.abs(y + 0.17) - w
    thick = np.abs(x - s * (0.53 - 0.06 * np.clip((-z - 0.1) / 0.8, 0, 1) + 0.02 * np.cos((y + 0.17) * 6.0))) - 0.03
    height = np.maximum(z - 0.28, -(z + 0.95))
    return np.maximum(np.maximum(across, thick), height) - 0.01


def joint_dist(z):
    """Distance from the nearest lame joint (huge above the crown cap)."""
    f = lame_frac(z)
    return np.where(z < LAME_TOP + 0.01, np.minimum(f, 1.0 - f) * LAME_STEP, 9.0)


def hood_lines(P):
    """(v4b) Enamel strips sunk in the lame joints: a band under the slots cut in the gold."""
    y, z = P[..., 1], P[..., 2]
    hd = hood_shell(P)
    d = np.maximum(joint_dist(z) - 0.016, np.abs(hd - 0.03) - 0.014)
    return smax(smax(d, -(y + 0.24), 0.01), -(z + 0.97), 0.01)


def hood_liner(P):
    """(v4b) Black enamel lining the hood: the gaps between the faceted skull and the hood's rim read as shadow."""
    y = P[..., 1]
    d = smin(sd_ellipsoid(P, (0, 0.05, 0.25), (0.59, 0.75, 0.71)), sd_capsule(P, (0, 0.12, 0.1), (0, 0.12, -0.95), 0.5), 0.12)
    front = 0.23 + 0.19 * np.clip((0.1 - P[..., 2]) / 0.2, 0, 1)  # reaching forward under the face, between the cheek plates
    return smax(smax(d, -(y + front), 0.01), -(P[..., 2] + 0.97), 0.01)


hd_mesh = K.sdf_mesh("hood", hood, (-0.9, -0.5, -1.02), (0.9, 1.05, 1.1), 0.009, GOLD)
K.sdf_mesh("hood_lines", hood_lines, (-0.9, -0.5, -1.02), (0.9, 1.05, 1.1), 0.006, ENAMEL)
for s in (-1, 1):  # (v4b) black enamel on each cheek plate's inner face, so the jowl beside it reflects shadow, not gold
    K.sdf_mesh("cheek_liner", lambda P, s=s: np.maximum(cheek_plate(P + np.array([s * 0.035, 0, 0]), s), -(P[..., 2] + 0.94)),
               (-0.7, -0.45, -0.98), (0.7, 0.1, 0.35), 0.008, ENAMEL)
K.sdf_mesh("hood_liner", hood_liner, (-0.7, -0.3, -1.0), (0.7, 0.9, 1.0), 0.012, ENAMEL)
if K.GAME:  # the game mesh's stand-in (see BAKE_ONLY)
    def low_body(P):
        d = smin(head(P), smax(hood_shell(P) - 0.045, -(P[..., 1] + 0.25), 0.03), 0.02)
        for s in (-1, 1):
            d = smin(d, cheek_plate(P, s), 0.03)
        return smax(d, -(P[..., 2] + 0.98), 0.02)
    K.sdf_mesh("low_body", low_body, (-0.9, -1.85, -1.02), (0.9, 1.05, 1.15), 0.012, GOLD)
# the crest rib over the crown from the brow to the nape
crest = []
for k in range(15):
    ph = -0.25 + 2.0 * k / 14
    crest.append(Vector((0.0, 0.05 + 0.84 * math.sin(ph), 0.3 + 0.8 * math.cos(ph))))
K.tube("hood_crest", [p for p in crest if p.z > -0.2], 0.035, GOLD, res=3)
# rivets at the ends of every lame, at the back and on the cheek plates' hinges
for k in range(9):
    zz = LAME_TOP - LAME_STEP * (k + 0.85)
    if zz < -0.92:
        break
    r = 0.62 if zz < 0.2 else 0.6 + 0.08 * (zz - 0.2)
    for a in (-1.35, -0.7, 0.0, 0.7, 1.35):
        K.ball("hood_rivet", 0.026, (r * math.sin(a), 0.12 + r * math.cos(a), zz), GOLD, (1.0, 1.0, 0.7), 8)
for s in (-1, 1):
    K.ball("hinge_rivet", 0.04, (s * 0.57, -0.17, 0.2), GOLD, (0.7, 1.0, 1.0), 10)
    K.ball("hinge_rivet", 0.03, (s * 0.6, -0.17, -0.85), GOLD, (0.7, 1.0, 1.0), 8)

# (v2) the collar: a broad flared collar of bead rows (gold, enamel, gold) over a gold base ring, a fringe of gold
# drops on its lower edge (v1's stacked plain bands looked like the cloth's stripes)
def collar_ring(r, zz):
    return [Vector((r * math.sin(a), 0.03 + r * 0.98 * math.cos(a), zz)) for a in np.linspace(0, 2 * math.pi, 49)]


K.tube("collar_base", collar_ring(0.5, -0.66), 0.035, GOLD, res=3)
for k, (r, zz, mat) in enumerate(((0.52, -0.72, GOLD), (0.56, -0.79, ENAMEL), (0.6, -0.86, GOLD))):
    n = int(2 * math.pi * r / 0.052)
    for i in range(n):
        a = 2 * math.pi * (i + 0.5 * (k % 2)) / n
        K.ball("collar_bead", 0.03, (r * math.sin(a), 0.03 + r * 0.98 * math.cos(a), zz), mat, (1.0, 1.0, 0.8), 8)
n = int(2 * math.pi * 0.64 / 0.075)
for i in range(n):  # the fringe of drops
    a = 2 * math.pi * i / n
    K.ball("collar_drop", 0.032, (0.64 * math.sin(a), 0.03 + 0.63 * math.cos(a), -0.93), GOLD if i % 2 else ENAMEL, (0.8, 0.8, 1.5), 8)

if K.GAME:
    raise SystemExit(0)

K.stage(head=False)
K.shoot_views("golden_jackal")
print("ok")

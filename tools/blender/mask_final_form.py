# The Final Form mask (playtime capstone 43, diary/DECISIONS_SKINS.md D43 "modular prestige helmet; panels swap
# (hockey ridges, ballistic plates, skull elements); particle streams during transitions; always wearable", plan in
# diary/MASK_PLANS_DROPS.md 43; DIRECTOR 2026-12-04: three real shells swapped in the game, one drawn at a time).
# One shared CORE in every form: a dark gunmetal skull-cap and stacked neck guard to the collar with gold trim, a
# glowing prestige crest of three chevrons on the brow and a glowing seam ring round the neck (both fxG_). Three
# SHELLS over the face, to the temples: hockey (a white goalie plate, raised gold ridges, vent rows), ballistic
# (faceted gunmetal plates, a glowing visor slit fxR_, cheek plates, bolts), skull (bone-white brow, cheekbones,
# nasal hole and teeth over a dark steel jaw).
# Env FINAL_FORM = hockey (default) | ballistic | skull; mask_final_form_ballistic.py / _skull.py set it for the bake.
# Run: python3 tools/blender/mask_final_form.py <out dir> [all | 34,front,side,back]   (env RES / SPP / FINAL_FORM)
# Game build: python3 tools/blender/mask_bake.py final_form (and final_form_ballistic, final_form_skull)
# Dependencies: tools/blender/mask_kit.py.
import os
import sys
import math

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mask_kit as K  # noqa: E402
from mask_kit import np, sd_ellipsoid, sd_capsule, smin, smax, groove  # noqa: E402
from mathutils import Vector  # noqa: E402

FORM = os.environ.get("FINAL_FORM", "hockey")
GAME_FIT = {"scale": 0.13, "lift": 0.10, "back": -0.02}
SC = K.setup(431)
BAKE_ONLY = ("vent_dark", "bolt", "panel")

GUN = K.simple("gunmetal", (0.11, 0.115, 0.13), 0.42, metal=0.55)  # (v1) satin painted metal: v0's mirror steel read as a black glass bulb
GOLD = K.steel("gold", (0.62, 0.4, 0.09), heat=0.0, rust=0.0, rough=0.2)  # a deep gold: pale gold washed to cream in daylight
CREST = K.glow("fxG_crest", (1.0, 0.72, 0.25), 2.0, base=(0.35, 0.2, 0.04))
VISOR = K.glow("fxR_visor", (1.0, 0.45, 0.1), 2.5, base=(0.2, 0.05, 0.0))
WHITE = K.simple("goalie_white", (0.82, 0.82, 0.8), 0.25)
BONE = K.simple("bone", (0.78, 0.72, 0.6), 0.55)
DARK = K.simple("vent_dark", (0.01, 0.01, 0.012), 0.9)


# ------------------------------------------------------------------ the core: skull-cap and stacked neck guard
def core(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    d = sd_ellipsoid(P, (0, 0.05, 0.42), (0.7, 0.82, 0.8))
    d = smin(d, sd_capsule(P, (0, 0.08, -0.1), (0, 0.1, -0.92), 0.5), 0.15)
    d = smin(d, sd_ellipsoid(P, (0, 0.28, -0.15), (0.6, 0.5, 0.45)), 0.25)  # (v1) a nape guard carrying the cap down into the neck (no light bulb)
    for k, zz in enumerate((-0.38, -0.58, -0.78)):  # neck guard lames: each steps out over the one below
        lam = smax(sd_capsule(P, (0, 0.1, zz + 0.1), (0, 0.1, zz - 0.12), 0.58 + 0.04 * k), -(z - zz - 0.1), 0.02)  # flaring
        d = smin(d, smax(lam, z - zz - 0.1, 0.01), 0.01)
    d = smin(d, smax(sd_ellipsoid(P, (0, 0.1, 0.62), (0.08, 0.86, 0.66)), -(z - 0.5), 0.05), 0.04)  # a low crest ridge front to back
    d = groove(d, np.where(z > 0.2, np.abs(x) - 0.34 + 0.05 * z, 9.0), 0.008, 0.012)  # panel lines
    return smax(d, -(z + 0.98), 0.03)


core_o = K.sdf_mesh("core", core, (-0.85, -1.0, -1.0), (0.85, 1.0, 1.3), 0.011, GUN)

# gold trim: a band along the lower edge of the cap round the back, and the lames' edges
for zz in (-0.28, -0.48, -0.68):
    ring = []
    for a in np.linspace(-2.6, 2.6, 53):
        d_ = Vector((math.sin(a), -math.cos(a), 0.0))
        loc, n = K.ray_onto(core_o, Vector((0, 0.1, zz)) + d_ * 3.0, -d_)
        if loc:
            ring.append(loc + n * 0.008)
    if len(ring) > 10:
        K.tube("trim", ring, 0.016, GOLD, res=3)

# temple pods: round gunmetal plates with a gold ring on each side (the core's outline from the front and side)
for sg in (-1, 1):
    loc, n = K.ray_onto(core_o, Vector((sg * 3.0, 0.15, 0.32)), Vector((-sg, 0, 0)))
    if loc:
        o = K.cyl("pod", 0.22, 0.09, tuple(loc + n * 0.03), (0, 0, 0), GUN, 32, 0.02); K.align(o, n)
        _r = [loc + n * 0.08 + (Vector((0, math.cos(a), math.sin(a)))) * 0.2 for a in np.linspace(0, 2 * math.pi, 33)]
        K.tube("trim", _r, 0.018, GOLD, res=3)
        o = K.cyl("pod_core", 0.07, 0.04, tuple(loc + n * 0.1), (0, 0, 0), CREST, 20); K.align(o, n)

# the seam ring round the neck at the collar (glowing)
ring = []
for a in np.linspace(0, 2 * math.pi, 61):
    d_ = Vector((math.sin(a), -math.cos(a), 0.0))
    loc, n = K.ray_onto(core_o, Vector((0, 0.1, -0.9)) + d_ * 3.0, -d_)
    if loc:
        ring.append(loc + n * 0.01)
if len(ring) > 10:
    K.tube("seam_ring", ring, 0.022, CREST, res=3)

# the prestige crest: three stacked chevrons on the brow, above the shell
for k in range(3):
    zc = 0.98 - 0.12 * k
    pts = []
    for xx in np.linspace(-0.22 + 0.03 * k, 0.22 - 0.03 * k, 9):
        z_ = zc + 0.1 * (1 - abs(xx) / 0.22)  # point up
        loc, n = K.ray_onto(core_o, Vector((xx, -3.0, z_)), Vector((0, 1, 0)))
        if loc:
            pts.append(loc + n * 0.02)
    if len(pts) > 4:
        K.tube("crest", pts, 0.026, CREST, res=3)
        K.tube("crest_gold", [p - Vector((0, 0, 0.035)) for p in pts], 0.012, GOLD, res=2)


# ------------------------------------------------------------------ the shells
def face_surface(P):
    """(v2) the face ellipsoid blended into a jaw column round the neck, so a shell can wrap the cheeks and jaw (v1 read
    as a plate clipped onto the front)."""
    f = sd_ellipsoid(P, (0, 0.0, 0.22), (0.72, 0.84, 0.86))
    return smin(f, sd_capsule(P, (0, 0.02, -0.1), (0, 0.06, -0.62), 0.56), 0.25)


def plate_region(P):
    """The face plate's outline: an oval over the front of the face to the temples, brow to chin."""
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    oval = np.sqrt((x / 0.85) ** 2 + ((z - 0.1) / 0.75) ** 2) - 1.0
    back = y + 0.12 - 0.3 * np.clip(-(z - 0.25) / 0.6, 0, 1)  # (v2) back to the temples up top, round under the ears at the jaw
    return np.maximum(np.maximum(oval * 0.5, back), -(z + 0.6))


def hockey(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    s = np.abs(face_surface(P) - 0.06) - 0.035
    s = smin(s, np.maximum(np.abs(x) - 0.05, face_surface(P) - 0.13), 0.03)  # a raised centre ridge
    for sg in (-1, 1):  # brow ridges arching over the eyes
        s = smin(s, np.maximum(sd_capsule(P, (sg * 0.06, -0.95, 0.55), (sg * 0.5, -0.7, 0.5), 0.05), face_surface(P) - 0.12), 0.03)
    s = smax(s, plate_region(P), 0.02)
    for sg in (-1, 1):
        s = smax(s, -sd_ellipsoid(P, (sg * 0.24, -0.9, 0.33), (0.15, 0.4, 0.085)), 0.015)  # almond eye holes
    return s


def ballistic(P):
    """(v2) angled, layered armour (v1's one box with a slit read boxy): a faceted base plate following the face and jaw,
    a raked brow plate, a beak-like nose ridge, cheek plates sweeping back and down, a chin plate, each standing off the
    one under it with its own bevelled edge."""
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    ax = np.abs(x)
    fs = face_surface(P)
    base = np.abs(fs - 0.05) - 0.035
    planes = [((0, -1, 0.1), 0.86), ((0.6, -0.8, 0.05), 0.83), ((0.9, -0.4, 0.0), 0.76), ((0.45, -0.6, 0.66), 0.86),
              ((0.45, -0.65, -0.62), 0.78), ((0.0, -0.66, -0.75), 0.8)]
    poly = -9.0
    for (nx, ny, nz), o in planes:
        n = np.array([nx, ny, nz]); n = n / np.linalg.norm(n)
        poly = np.maximum(poly, ax * n[0] + (y + 0.02) * n[1] + (z - 0.15) * n[2] - o)
    base = np.maximum(base, poly + 0.02)  # facets cut into the curved plate
    s = base
    brow = np.maximum(np.abs(fs - 0.11) - 0.03, np.maximum(0.47 - z + 0.12 * ax, ax - 0.62))  # raked down toward the temples
    nose = np.maximum(np.abs(fs - 0.1) - 0.04, np.maximum(ax - 0.07 + 0.08 * (0.3 - z), np.maximum(z - 0.45, 0.02 - z)))
    s = np.minimum(np.minimum(s, brow), nose)
    for sg in (-1, 1):
        cx = sg * x
        ch = np.maximum(np.abs(fs - 0.1) - 0.03, np.maximum(np.maximum(0.22 - cx, cx - 0.9), np.maximum(z - 0.2 + 0.25 * (cx - 0.22), -0.42 - z)))
        s = np.minimum(s, ch)
    chin = np.maximum(np.abs(fs - 0.1) - 0.03, np.maximum(ax - 0.3, np.maximum(z + 0.3, -0.58 - z)))
    s = np.minimum(s, chin)
    s = smax(s, plate_region(P), 0.01)
    s = np.maximum(s, -np.maximum(np.abs(z - 0.34 + 0.05 * ax) - 0.03, ax - 0.52))  # the visor slit, its ends sweeping down
    return s


def skull(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    fs = face_surface(P)
    s = np.abs(fs - 0.05) - 0.04
    for sg in (-1, 1):
        s = smin(s, np.maximum(sd_ellipsoid(P, (sg * 0.25, -0.88, 0.5), (0.24, 0.12, 0.08)), -fs - 0.02), 0.04)  # brow ridges
        s = smin(s, np.maximum(sd_ellipsoid(P, (sg * 0.42, -0.72, 0.12), (0.17, 0.12, 0.09)), -fs - 0.02), 0.05)  # cheekbones
    s = smax(s, plate_region(P), 0.02)
    s = smax(s, -(z + 0.22), 0.02)  # the bone stops at the upper teeth: the steel jaw below (v0 had the sign flipped: no bone)
    for sg in (-1, 1):
        s = smax(s, -sd_ellipsoid(P, (sg * 0.25, -0.9, 0.3), (0.19, 0.4, 0.14)), 0.03)  # deep sockets, wide and low (v0 round ones read cute)
        s = smax(s, -np.maximum(sd_ellipsoid(P, (sg * 0.25, -0.9, 0.36), (0.19, 0.4, 0.14)), -(z - 0.3) * 1.0 - (sg * x - 0.25) * 0.4), 0.02)  # a heavy brow angled down to the nose
    nose = smin(sd_capsule(P, (-0.04, -0.95, 0.12), (-0.07, -0.95, 0.0), 0.04), sd_capsule(P, (0.04, -0.95, 0.12), (0.07, -0.95, 0.0), 0.04), 0.03)
    s = smax(s, -nose, 0.015)  # the nasal hole
    teeth = np.maximum(np.abs(z + 0.17) - 0.06, np.abs(x) - 0.3)
    s = smin(s, np.maximum(teeth, np.abs(fs - 0.06) - 0.05), 0.01)
    s = groove(s, np.where((np.abs(x) < 0.3) & (z < -0.1) & (y < -0.4), np.abs(np.sin(x * 26.0)) * 0.035, 9.0), 0.012, 0.004)  # tooth gaps
    return s


def steel_jaw(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    fs = face_surface(P)
    s = np.abs(fs - 0.04) - 0.04  # (v2) on the wrap round the jaw
    s = smax(s, np.maximum(z + 0.23, -0.6 - z), 0.02)
    s = smax(s, plate_region(P), 0.02)
    for k in range(4):  # horizontal ribs
        s = groove(s, np.where(y < -0.3, z + 0.32 + 0.08 * k, 9.0), 0.008, 0.01)
    return s


if FORM == "hockey":
    sh = K.sdf_mesh("shell", hockey, (-0.95, -1.1, -0.7), (0.95, 0.25, 0.95), 0.008, WHITE)
    for rows in ((0.62, 5), (-0.12, 6), (-0.24, 5), (-0.36, 4)):  # vent rows: dark slots baked onto the plate
        zz, nv = rows
        for k in range(nv):
            xx = (k - (nv - 1) / 2) * 0.085
            loc, n = K.ray_onto(sh, Vector((xx, -3.0, zz)), Vector((0, 1, 0)))
            if loc:
                o = K.box("vent_dark", (0.03, 0.07, 0.02), tuple(loc + n * 0.002), (0, 0, 0), DARK, 0.008, 1)
                K.align(o, n)
    ridge = []
    for zz in np.linspace(0.8, -0.5, 26):
        loc, n = K.ray_onto(sh, Vector((0, -3.0, zz)), Vector((0, 1, 0)))
        if loc:
            ridge.append(loc + n * 0.012)
    if len(ridge) > 4:
        K.tube("ridge_gold", ridge, 0.022, GOLD, res=3)
    for sg in (-1, 1):
        arc = []
        for xx in np.linspace(0.08, 0.5, 12):
            loc, n = K.ray_onto(sh, Vector((sg * xx, -3.0, 0.53 + 0.04 * math.sin(xx * 6))), Vector((0, 1, 0)))
            if loc:
                arc.append(loc + n * 0.01)
        if len(arc) > 3:
            K.tube("ridge_gold", arc, 0.018, GOLD, res=3)
elif FORM == "ballistic":
    sh = K.sdf_mesh("shell", ballistic, (-0.95, -1.1, -0.7), (0.95, 0.25, 0.95), 0.008, GUN)
    vis = []  # the glow sits on the cap behind the slit (v2 first try floated past the plate's ends)
    for xx in np.linspace(-0.44, 0.44, 19):
        loc, n = K.ray_onto(core_o, Vector((xx, -3.0, 0.34 - 0.05 * abs(xx))), Vector((0, 1, 0)))
        if loc:
            vis.append(loc + n * 0.03)
    if len(vis) > 4:
        K.tube("visor_glow", vis, 0.035, VISOR, res=3)
    for sg in (-1, 1):
        for (xx, zz) in ((0.45, 0.6), (0.6, 0.05), (0.45, -0.3), (0.15, -0.45)):
            loc, n = K.ray_onto(sh, Vector((sg * xx, -3.0, zz)), Vector((0, 1, 0)))
            if loc:
                K.bolt(loc, n, 0.028, GOLD)
    for zz in (0.5, -0.3):  # gold edge strips along the plates' steps
        pts = []
        for xx in np.linspace(-0.55, 0.55, 23):
            loc, n = K.ray_onto(sh, Vector((xx, -3.0, zz)), Vector((0, 1, 0)))
            if loc:
                pts.append(loc + n * 0.008)
        if len(pts) > 5:
            K.tube("trim", pts, 0.012, GOLD, res=2)
else:
    sh = K.sdf_mesh("shell", skull, (-0.95, -1.1, -0.3), (0.95, 0.25, 0.95), 0.007, BONE)
    K.sdf_mesh("jaw", steel_jaw, (-0.95, -1.0, -0.7), (0.95, 0.25, -0.15), 0.008, GUN)
    for sg in (-1, 1):  # dark socket backs and a dim ember in each
        K.ball("socket_dark", 0.13, (sg * 0.24, -0.78, 0.3), DARK, (1, 0.5, 0.9), 16)
        K.ball("socket_ember", 0.03, (sg * 0.25, -0.8, 0.28), VISOR, (1.6, 0.6, 0.6), 10)  # a narrow dim ember
        loc, n = K.ray_onto(core_o, Vector((sg * 3.0, -0.3, -0.2)), Vector((-sg, 0, 0)))
        if loc:
            K.bolt(loc, n, 0.04, GOLD)  # the jaw's hinge bolts

print("FORM", FORM)
if K.GAME:
    raise SystemExit(0)

K.stage(head=False)
K.shoot_views("final_form_" + FORM)
print("ok")

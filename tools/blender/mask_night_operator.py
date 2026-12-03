# Night Operator mask (loot mask 29, diary/DECISIONS_SKINS.md C29 "matte black Army of Two with subtle IR-reflective
# strips", plan in diary/MASK_PLANS_DROPS.md 29): a special-operations ballistic helmet and face shield, all matte
# black. FRONT = an angular ballistic face shield (a centre ridge, two cut-in eye ports with smoked lenses, a slotted
# mouth grille, cheek plates stepping back), a night-vision mount shroud on the helmet's brow; thin IR-reflective
# strips (pale grey retroreflective tape, a faint glow in the game: fxG_) along the shield's cheeks and the helmet's
# rails. SIDE = a high-cut helmet (the rim rising over the ear), accessory rails with ridges, a hook-and-loop panel,
# bungee cord. BACK = a strobe light and a counterweight pouch on the helmet's back, a black balaclava down to the
# collar. Kept apart from the Trench Rat (olive steel, brim, mud, painted grin) and Frostbite (arctic plates, ice).
# Run: python3 tools/blender/mask_night_operator.py <out dir> [all | 34,front,side,back]   (env RES / SPP)
# Game build: python3 tools/blender/mask_bake.py night_operator
# Dependencies: tools/blender/mask_kit.py.
import os
import sys
import math

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mask_kit as K  # noqa: E402
from mask_kit import np, sd_ellipsoid, sd_capsule, sd_box, smin, smax, groove  # noqa: E402
from mathutils import Vector  # noqa: E402

GAME_FIT = {"scale": 0.13, "lift": 0.10, "back": -0.02}
SC = K.setup(291)


def polymer(name, col=(0.042, 0.043, 0.046), rough=0.58):
    """Matte black polymer / cerakote: a fine texture, scuffs worn slightly grey on edges, dust in the hollows."""
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    geo = N.new("ShaderNodeNewGeometry")
    ed = N.new("ShaderNodeMapRange"); ed.inputs["From Min"].default_value = 0.515; ed.inputs["From Max"].default_value = 0.57
    L.new(geo.outputs["Pointiness"], ed.inputs["Value"])
    mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"
    L.new(ed.outputs["Result"], mx.inputs[0]); mx.inputs[6].default_value = (*col, 1)
    mx.inputs[7].default_value = (col[0] * 4.5, col[1] * 4.5, col[2] * 4.5, 1)
    c, ao = K._ao_mix(N, L, mx.outputs[2], (0.05, 0.048, 0.042), 0.05)
    L.new(c, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = rough
    fz = N.new("ShaderNodeTexNoise"); fz.inputs["Scale"].default_value = 220.0; fz.inputs["Detail"].default_value = 2
    L.new(tc.outputs["Object"], fz.inputs["Vector"])
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.12; bump.inputs["Distance"].default_value = 0.002
    L.new(fz.outputs["Fac"], bump.inputs["Height"]); L.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


def fabric(name, col, scale=150.0, bump_s=0.3):
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    c, ao = K._ao_mix(N, L, K._const(N, col), (col[0] * 0.3, col[1] * 0.3, col[2] * 0.3), 0.07)
    L.new(c, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.95
    wv = N.new("ShaderNodeTexNoise"); wv.inputs["Scale"].default_value = scale; wv.inputs["Detail"].default_value = 3
    L.new(tc.outputs["Object"], wv.inputs["Vector"])
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = bump_s; bump.inputs["Distance"].default_value = 0.003
    L.new(wv.outputs["Fac"], bump.inputs["Height"]); L.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


SHELL = polymer("polymer_black")
SHIELD = polymer("shield_black", (0.034, 0.035, 0.038), 0.5)
RAIL = polymer("rail_black", (0.055, 0.055, 0.058), 0.45)
LOOP = fabric("hook_loop", (0.05, 0.05, 0.048), 400.0, 0.5)
BALA = fabric("balaclava", (0.03, 0.03, 0.033))
IR = K.glow("fxG_ir_strip", (0.75, 0.8, 0.85), 0.3, base=(0.32, 0.33, 0.34))  # subtle: a dull grey that catches light
LENS = K.simple("smoked_lens", (0.01, 0.012, 0.014), 0.08)
STROBE = K.glow("fxR_strobe", (0.7, 0.85, 1.0), 1.5, base=(0.08, 0.09, 0.1))
CORD = K.simple("bungee", (0.02, 0.02, 0.022), 0.8)
DARK = K.simple("dark", (0.004, 0.004, 0.004), 0.95)


# ------------------------------------------------------------------ the high-cut helmet
def rim_z(y, x):
    """The helmet's rim: at the brow in front, rising high over the ears (the high cut), down to the nape behind."""
    return 0.24 - 0.3 * y + 0.38 * np.exp(-((y - 0.0) / 0.32) ** 2) * np.clip(np.abs(x) / 0.6, 0, 1)


def helmet(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    dome = sd_ellipsoid(P, (0, 0.05, 0.28), (0.76, 0.9, 0.86))
    d = np.maximum(dome, -(dome + 0.06))  # a shell 6 cm thick
    d = smax(d, -(z - rim_z(y, x)), 0.025)
    edge = np.sqrt(np.maximum(-(z - rim_z(y, x)), 0) ** 2 * 0 + (z - rim_z(y, x)) ** 2 + (dome + 0.03) ** 2) - 0.035
    d = smin(d, np.maximum(edge, -(z - rim_z(y, x)) - 0.04), 0.015)  # a rubber edge trim round the rim
    d = groove(d, np.where(z > 0.5, np.abs(x) - 0.25, 9.0), 0.008, 0.012)  # moulded ridges along the top
    return d


def rails(P):
    """Accessory rails along both sides of the helmet, above the high cut: a raised bar with cross slots."""
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    dome = sd_ellipsoid(P, (0, 0.05, 0.28), (0.76, 0.9, 0.86))
    d = 9.0
    for s in (-1, 1):
        band = np.abs(z - (0.52 - 0.08 * y)) - 0.05
        bar = np.maximum(np.maximum(band, np.abs(y + 0.05) - 0.42), np.maximum(dome - 0.045, -(dome + 0.01)))
        bar = np.maximum(bar, -s * x)
        d = np.minimum(d, bar)
    return d


def shroud(P):
    """The night-vision mount shroud on the helmet's brow: a flat plate with a raised mount and a slot."""
    d = sd_box(P, (0, -0.86, 0.6), (0.13, 0.06, 0.11), 0.025)
    d = smin(d, sd_box(P, (0, -0.92, 0.56), (0.07, 0.04, 0.05), 0.015), 0.01)
    d = smax(d, -sd_box(P, (0, -0.97, 0.56), (0.035, 0.03, 0.03), 0.005), 0.005)
    return d


helm_o = K.sdf_mesh("helmet", helmet, (-0.9, -1.0, -0.2), (0.9, 1.05, 1.2), 0.01, SHELL)
K.sdf_mesh("rails", rails, (-0.9, -0.6, 0.3), (0.9, 0.5, 0.75), 0.006, RAIL)
K.sdf_mesh("shroud", shroud, (-0.25, -1.05, 0.4), (0.25, -0.7, 0.8), 0.005, RAIL)
for s in (-1, 1):  # hook-and-loop panels on the sides behind the rails
    K.sdf_mesh("loop_panel", lambda P, s=s: np.maximum(sd_box(P, (s * 0.6, 0.35, 0.72), (0.2, 0.18, 0.12), 0.04),
                                                      np.abs(sd_ellipsoid(P, (0, 0.05, 0.28), (0.76, 0.9, 0.86)) - 0.01) - 0.012),
               (s * 0.6 - 0.35, 0.05, 0.5), (s * 0.6 + 0.35, 0.65, 0.95), 0.006, LOOP)


# ------------------------------------------------------------------ the ballistic face shield
def shield_out(P):
    fo = sd_ellipsoid(P, (0, -0.14, 0.02), (0.66, 0.86, 0.8))
    fo = smax(fo, -(P[..., 1] + 0.9), 0.05)
    for s in (-1, 1):
        fo = smax(fo, P @ (np.array([s * 0.62, -0.55, -0.56]) / 1.0) - 0.76, 0.04)  # the jaw planes meeting at the chin
        fo = smax(fo, P @ (np.array([s * 0.86, -0.5, 0.1]) / 1.0) - 0.88, 0.04)  # the cheek planes
    return fo


def shield(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    fo = shield_out(P)
    d = np.maximum(fo, -(fo + 0.055))
    d = np.maximum(d, y + 0.3)
    d = np.maximum(d, z - (rim_z(y, x) - 0.03))  # up under the helmet's rim
    d = np.maximum(d, -(z + 0.66))
    d = d - 0.015 * np.exp(-(x / 0.03) ** 2) * (z < 0.3) * (y < -0.5)  # a raised centre ridge
    for s in (-1, 1):  # the cheek plates step back from the face
        d = groove(d, np.where(y < -0.3, s * x - 0.36, 9.0), 0.006, 0.01, 0.012)
        eye = sd_box(P, (s * 0.24, -0.9, 0.16), (0.15, 0.3, 0.06), 0.03)  # angular eye ports
        eye = smax(eye, (z - 0.16) - 0.4 * (s * x - 0.24) - 0.02, 0.01)  # their outer corners sweep down
        d = smax(d, -eye, 0.008)
    for k in range(5):  # the mouth grille: horizontal slots
        d = smax(d, -sd_box(P, (0, -0.9, -0.22 - 0.065 * k), (0.15 - 0.018 * k, 0.3, 0.014), 0.008), 0.004)
    return d


sh_o = K.sdf_mesh("shield", shield, (-0.75, -1.1, -0.72), (0.75, -0.1, 0.7), 0.008, SHIELD)
for s in (-1, 1):  # smoked lenses set back in the eye ports
    K.box("lens", (0.28, 0.01, 0.12), (s * 0.24, -0.8, 0.15), mat=LENS, bev=0.004)
K.box("grille_dark", (0.3, 0.01, 0.3), (0, -0.79, -0.35), mat=DARK, bev=0.0)


def on_surface(obj, x, z, y0=-2.5, lift=0.004):
    ok, loc, n, j = obj.ray_cast(Vector((x, y0, z)), Vector((0, 1, 0)))
    return (loc + n * lift) if ok else None


# IR-reflective strips: along the shield's cheek edges and along the helmet's rails
for s in (-1, 1):
    pts = [p for p in (on_surface(sh_o, s * (0.5 - 0.06 * t), 0.05 - 0.5 * t) for t in np.linspace(0, 1, 12)) if p]
    if len(pts) > 3:
        K.loft("ir_strip", K.path_fn(pts), lambda t: 0.022, 24, 6, mat=IR, profile=lambda th, t: (1.0, 0.2))
    ok, loc, n, j = helm_o.ray_cast(Vector((s * 2.0, 0.42, 0.42)), Vector((-s, 0, 0)))
    if ok:  # (v1b) an IR tab low on each side behind the ear (a strip along the rail came out wavy)
        o = K.box("ir_tab", (0.012, 0.12, 0.07), tuple(loc + n * 0.008), mat=IR, bev=0.003)
        K.align(o, n); o.scale = (0.12, 0.07, 0.012)
# IR square on top of the helmet
ok, loc, n, j = helm_o.ray_cast(Vector((0, 0.1, 3.0)), Vector((0, 0, -1)))
if ok:
    K.box("ir_square", (0.14, 0.14, 0.012), tuple(loc + n * 0.006), mat=IR, bev=0.003)

# the strobe light and the counterweight pouch on the back
ok, loc, n, j = helm_o.ray_cast(Vector((0, 3.0, 0.62)), Vector((0, -1, 0)))
if ok:
    K.box("strobe_body", (0.12, 0.07, 0.15), tuple(loc + n * 0.035), mat=RAIL, bev=0.015)
    K.box("strobe_lens", (0.08, 0.02, 0.08), tuple(loc + n * 0.075 + Vector((0, 0, 0.02))), mat=STROBE, bev=0.01)
ok, loc, n, j = helm_o.ray_cast(Vector((0, 3.0, 0.3)), Vector((0, -1, 0)))
if ok:
    K.box("pouch", (0.32, 0.1, 0.18), tuple(loc + n * 0.05), (0.3, 0, 0), LOOP, bev=0.03)
# bungee cord criss-crossing over the crown
for a in (-0.5, 0.5):
    pts = []
    for t in np.linspace(-1.0, 1.0, 15):
        dirn = Vector((math.sin(t * 1.3) * math.cos(a), math.sin(t * 1.3) * math.sin(a) + 0.1, math.cos(t * 1.3))).normalized()
        ok, loc, n, j = helm_o.ray_cast(Vector((0, 0.05, 0.28)) + dirn * 3.0, -dirn)
        if ok and loc.z > 0.55:
            pts.append(loc + n * 0.012)
    if len(pts) > 3:
        K.tube("bungee", pts, 0.012, CORD, res=2)


# ------------------------------------------------------------------ the balaclava under it all, down to the collar
def balaclava(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    th = np.arctan2(x, y)
    folds = 0.012 * np.sin(z * 26.0 + 1.4 * np.sin(th * 2.0 + 0.5) + 0.8 * np.sin(th * 5.0)) * (0.6 + 0.4 * np.sin(th * 3.0 + z * 7.0))
    d = sd_capsule(P, (0, 0.06, 0.3), (0, 0.1, -0.92), 0.56 + folds)
    d = smin(d, sd_ellipsoid(P, (0, 0.05, 0.25), (0.66, 0.8, 0.76)), 0.1)
    return smax(d, -(z + 0.97), 0.02)


K.sdf_mesh("balaclava", balaclava, (-0.8, -0.85, -1.0), (0.8, 0.85, 0.9), 0.012, BALA)

if K.GAME:
    raise SystemExit(0)

K.stage(head=False)
K.shoot_views("night_operator")
print("ok")

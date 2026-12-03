# Mascot of Ruin mask (loot mask 31, diary/DECISIONS_SKINS.md C31 "destroyed, burnt oversized mascot head", plan in
# diary/MASK_PLANS_DROPS.md 31): a cheerful amusement-park mascot head (our own made-up animal: round, big-eyed,
# buck-toothed, round ears) dragged out of a fire. FRONT = the big round head and muzzle, one plastic eye sooty but
# whole, the other MELTED and running down the cheek, a wide grin with buck teeth (one gone), charred black on the
# left side and up over the crown, BURN HOLES with glowing ember rims (fxR_). SIDE = one round ear whole, the other
# burnt to a stub with its wire frame sticking out, the scorched fur. BACK = the burnt-through crown, the costume's
# charred collar. Game: embers pulse, a thin dark smoke rises off the burns.
# Kept apart from the Carnival Butcher (felt, too many teeth, hat, hair) and the Gilded Tyrant (gold lion): a
# CHILDREN'S mascot, ruined by FIRE.
# Run: python3 tools/blender/mask_mascot_of_ruin.py <out dir> [all | 34,front,side,back]   (env RES / SPP)
# Game build: python3 tools/blender/mask_bake.py mascot_of_ruin
# Dependencies: tools/blender/mask_kit.py.
import os
import sys
import math

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mask_kit as K  # noqa: E402
from mask_kit import np, sd_ellipsoid, sd_capsule, sd_box, smin, smax, groove  # noqa: E402
from mathutils import Vector  # noqa: E402

GAME_FIT = {"scale": 0.13, "lift": 0.10, "back": -0.02}
SC = K.setup(311)
BAKE_ONLY = ("char", "ember_rim")  # dozens of thin crater bits stall the decimate: baked onto the crater walls instead


def burnt_fur(name, col=(0.2, 0.095, 0.03)):  # (v2) a deep caramel: v1 washed to pale cream under the back lights
    """Short plush fur, scorched: clean colour on the right, a brown scorch band, charred black on the left side and
    over the crown (object-space mask from noise plus a left/up bias), soot everywhere in the hollows."""
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    sep = N.new("ShaderNodeSeparateXYZ"); L.new(tc.outputs["Object"], sep.inputs[0])
    nz = N.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 2.6; nz.inputs["Detail"].default_value = 8
    nz.inputs["Roughness"].default_value = 0.65
    L.new(tc.outputs["Object"], nz.inputs["Vector"])
    bias = N.new("ShaderNodeMath"); bias.operation = "MULTIPLY_ADD"
    L.new(sep.outputs[0], bias.inputs[0]); bias.inputs[1].default_value = 0.35; L.new(nz.outputs["Fac"], bias.inputs[2])  # left (+x) burns more
    up = N.new("ShaderNodeMath"); up.operation = "MULTIPLY_ADD"
    L.new(sep.outputs[2], up.inputs[0]); up.inputs[1].default_value = 0.18; L.new(bias.outputs[0], up.inputs[2])
    ramp = N.new("ShaderNodeValToRGB")
    e = ramp.color_ramp.elements
    e[0].position = 0.44; e[0].color = (*col, 1)
    e[1].position = 0.72; e[1].color = (0.012, 0.01, 0.009, 1)
    mid = e.new(0.57); mid.color = (0.09, 0.04, 0.015, 1)
    L.new(up.outputs[0], ramp.inputs["Fac"])
    c, ao = K._ao_mix(N, L, ramp.outputs["Color"], (0.01, 0.008, 0.007), 0.08)
    L.new(c, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 1.0
    b.inputs["Specular IOR Level"].default_value = 0.1
    fz = N.new("ShaderNodeTexNoise"); fz.inputs["Scale"].default_value = 120.0; fz.inputs["Detail"].default_value = 6
    fz.inputs["Distortion"].default_value = 3.0  # matted plush, clumped
    L.new(tc.outputs["Object"], fz.inputs["Vector"])
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.8; bump.inputs["Distance"].default_value = 0.008
    L.new(fz.outputs["Fac"], bump.inputs["Height"]); L.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


FUR = burnt_fur("burnt_fur")
MUZZLE_M = burnt_fur("burnt_muzzle", (0.52, 0.42, 0.28))
CHAR = K.simple("char", (0.01, 0.008, 0.007), 0.95)
EMBER = K.glow("fxR_ember", (1.0, 0.22, 0.03), 1.8, base=(0.12, 0.02, 0.0))  # (v2) duller: v1 read as neon
EYE_W = K.simple("eye_plastic", (0.55, 0.53, 0.48), 0.25)
PUPIL = K.simple("pupil", (0.01, 0.01, 0.012), 0.2)
TOOTH = K.simple("tooth", (0.7, 0.66, 0.55), 0.4)
WIRE = K.steel("wire", (0.12, 0.11, 0.1), heat=0.8, rust=0.6)
COLLAR = K.simple("charred_collar", (0.03, 0.025, 0.02), 0.9)

BURNS = [((0.6, -0.48, 0.9), (0.3, 0.26, 0.26)), ((0.15, 0.15, 1.42), (0.38, 0.34, 0.2)), ((0.88, 0.3, 0.3), (0.2, 0.3, 0.26)),
         ((-0.42, 0.62, 1.05), (0.2, 0.2, 0.18)), ((0.45, 0.8, 0.55), (0.24, 0.2, 0.22))]  # (v1b) bigger: v1a's read as dots


def burn_sd(P):
    """The burn holes: ragged craters (negative inside)."""
    d = 9.0
    for c, r in BURNS:
        e = sd_ellipsoid(P, c, r)
        rag = 0.03 * np.sin(P[..., 0] * 31.0 + P[..., 2] * 17.0) * np.sin(P[..., 1] * 23.0 - P[..., 2] * 13.0)
        d = np.minimum(d, e + rag)
    return d


def head_base(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    d = sd_ellipsoid(P, (0, 0.02, 0.48), (0.98, 0.94, 0.98))  # the big round head
    d = smin(d, sd_ellipsoid(P, (0, -0.78, 0.02), (0.46, 0.34, 0.32)), 0.18)  # the round muzzle
    for s in (-1, 1):
        d = smin(d, sd_ellipsoid(P, (s * 0.5, -0.62, 0.14), (0.24, 0.2, 0.2)), 0.12)  # puffed cheeks
    for s in (-1, 1):
        d = smin(d, sd_ellipsoid(P, (s * 0.42, -0.2, -0.25), (0.42, 0.5, 0.4)), 0.25)  # (v1b) heavy jowls: no light-bulb neck
    th = np.arctan2(x, y - 0.1)
    d = smin(d, sd_capsule(P, (0, 0.1, -0.2), (0, 0.1, -0.9), 0.6 + 0.03 * np.sin(th * 7.0)), 0.25)  # the costume's fur neck, wide
    smile = np.where((np.abs(x) < 0.4) & (y < -0.7), z + 0.08 - 0.2 * (x / 0.38) ** 2, 9.0)
    d = groove(d, smile, 0.03, 0.022, 0.0)  # a wide grin
    d = smin(d, sd_ellipsoid(P, (0, -1.08, 0.12), (0.12, 0.09, 0.09)), 0.04)  # a round nose
    return smax(d, -(z + 0.97), 0.03)


def head(P):
    d = head_base(P)
    d = smax(d, -burn_sd(P), 0.03)  # the craters
    # the right ear (whole) and the left one burnt to a stub
    d = smin(d, sd_ellipsoid(P, (-0.66, 0.1, 1.24), (0.34, 0.12, 0.34)), 0.1)  # a big round ear
    stub = sd_ellipsoid(P, (0.66, 0.12, 1.14), (0.3, 0.12, 0.22))
    stub = smax(stub, (P[..., 2] - 1.17) + 0.04 * np.sin(P[..., 0] * 40.0), 0.02)  # burnt off ragged
    return smin(d, stub, 0.08)


head_o = K.sdf_mesh("head", head, (-1.15, -1.25, -1.0), (1.15, 1.1, 1.55), 0.012, FUR)
# the inside of each crater: charred foam a little below its floor, and a glowing ember rim round its lip
K.sdf_mesh("char", lambda P: np.maximum(np.abs(burn_sd(P) + 0.012) - 0.012, head_base(P) + 0.01), (-1.15, -1.0, -0.3),
           (1.15, 1.0, 1.55), 0.008, CHAR)
def ember_sd(P):
    """(v2) thin and broken into smouldering runs (v1's full rings read as neon outlines), sunk into the crater wall."""
    rim = np.maximum(np.abs(burn_sd(P) + 0.018) - 0.008, np.abs(head_base(P) + 0.045) - 0.03)
    brk = np.sin(P[..., 0] * 21.0 + P[..., 2] * 9.0) * np.sin(P[..., 1] * 17.0 - P[..., 2] * 13.0 + 1.3)
    return np.maximum(rim, (-0.05 - brk) * 0.05)


K.sdf_mesh("ember_rim", ember_sd, (-0.72, -0.82, 0.0), (1.16, 1.06, 1.66), 0.006, EMBER)  # boxed to the burns
# the muzzle's lighter plush
K.sdf_mesh("muzzle", lambda P: np.maximum(np.abs(head(P) - 0.004) - 0.006, sd_ellipsoid(P, (0, -0.9, -0.02), (0.42, 0.3, 0.3))),
           (-0.6, -1.25, -0.4), (0.6, -0.4, 0.45), 0.007, MUZZLE_M)

# the eyes: the right one whole (sooty), the left one melted and running down the cheek
K.ball("eye_white", 0.22, (-0.3, -0.84, 0.5), EYE_W, (1.0, 0.55, 1.15), 24)
K.ball("pupil", 0.1, (-0.27, -0.96, 0.47), PUPIL, (1.0, 0.4, 1.2), 16)
melt = [Vector((0.3, -0.86, 0.5)), Vector((0.32, -0.87, 0.36)), Vector((0.35, -0.85, 0.2)), Vector((0.37, -0.82, 0.08))]
K.loft("eye_melt", K.path_fn(K.smooth_path(melt, 24)), lambda t: 0.2 * (1 - 0.75 * t) + 0.02, 40, 20, mat=EYE_W,
       profile=lambda th, t: (1.0, 0.45))
K.ball("pupil_melt", 0.08, (0.33, -0.97, 0.36), PUPIL, (0.8, 0.4, 1.8), 14)
for k, xx in enumerate((-0.08, 0.08)):  # buck teeth under the grin, the left one gone (a dark gap)
    if k == 0:
        K.box("tooth", (0.13, 0.05, 0.15), (xx, -1.03, -0.12), mat=TOOTH, bev=0.025)
    else:
        K.box("tooth_gap", (0.11, 0.04, 0.12), (xx, -0.99, -0.12), mat=CHAR, bev=0.02)
# the wire frame sticking out of the burnt ear stub
wire = [Vector((0.58, 0.12, 1.1)), Vector((0.62, 0.12, 1.3)), Vector((0.75, 0.13, 1.42)), Vector((0.88, 0.12, 1.33)), Vector((0.86, 0.12, 1.2))]
K.tube("ear_wire", K.smooth_path(wire, 20), 0.014, WIRE, res=3)
# the costume's charred collar
K.sdf_mesh("collar", lambda P: smax(np.abs(sd_capsule(P, (0, 0.1, -0.78), (0, 0.1, -0.95), 0.64 + 0.03 * np.sin(np.arctan2(P[..., 0], P[..., 1]) * 13.0))) - 0.025,
                                    -(P[..., 2] + 0.97), 0.02), (-0.8, -0.65, -1.0), (0.8, 0.85, -0.65), 0.01, COLLAR)  # a charred, ragged hem

if K.GAME:
    raise SystemExit(0)

K.stage(head=False)
K.shoot_views("mascot_of_ruin")
print("ok")

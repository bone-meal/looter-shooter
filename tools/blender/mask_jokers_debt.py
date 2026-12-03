# Joker's Debt mask (loot mask 30, diary/DECISIONS_SKINS.md C30 "Payday face with playing-card suit patterns that
# slowly cycle", plan in diary/MASK_PLANS_DROPS.md 30): a gambler's ivory lacquer face that owes the house.
# FRONT = the base-2 smooth full face in ivory lacquer with a thin sly closed smile, arched brows, dark almond eye
# holes; the four card SUITS inlaid in rows across the brow and cheeks (red hearts and diamonds, gold spades and
# clubs, fxG_: in the game they light in slow bands drifting across the face, so the suits seem to cycle).
# SIDE = a FAN of five oversized playing cards standing up behind the head like a crown, the face plate's rim.
# BACK = the cards' patterned red backs, a dark red velvet hood down to the collar.
# Kept apart from the Riot Ghost (milky glass), Blood Eclipse (black lacquer, disc, fins) and Neon Ronin (gunmetal, hat).
# Run: python3 tools/blender/mask_jokers_debt.py <out dir> [all | 34,front,side,back]   (env RES / SPP)
# Game build: python3 tools/blender/mask_bake.py jokers_debt
# Dependencies: tools/blender/mask_kit.py.
import os
import sys
import math

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mask_kit as K  # noqa: E402
from mask_kit import np, sd_ellipsoid, sd_capsule, sd_box, smin, smax, groove  # noqa: E402
from mathutils import Vector  # noqa: E402

GAME_FIT = {"scale": 0.13, "lift": 0.10, "back": -0.02}
SC = K.setup(301)
# The game mesh: the thin cards and the hood's shell would not decimate (v2's cards vanished in the game), so the low
# poly has solid stand-ins (a flat box per card, a solid hood) with the cards' lattice and pips baked into them.
BAKE_ONLY = ("card", "hood")
LOW_ONLY = ("low_",)


def lacquer(name, base, rough=0.22):
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    c, ao = K._ao_mix(N, L, K._const(N, base), (base[0] * 0.45, base[1] * 0.42, base[2] * 0.38), 0.05)
    L.new(c, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = rough
    b.inputs["Coat Weight"].default_value = 0.8
    b.inputs["Coat Roughness"].default_value = 0.06
    tc = N.new("ShaderNodeTexCoord")
    peel = N.new("ShaderNodeTexNoise"); peel.inputs["Scale"].default_value = 60.0; peel.inputs["Detail"].default_value = 2
    L.new(tc.outputs["Object"], peel.inputs["Vector"])
    bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.06; bump.inputs["Distance"].default_value = 0.002
    L.new(peel.outputs["Fac"], bump.inputs["Height"]); L.new(bump.outputs["Normal"], b.inputs["Coat Normal"])
    return m


def card_back(name):
    """A card's back: deep red with a fine diamond lattice and a white border band near the edge (object space)."""
    m = K.bpy.data.materials.new(name)
    N, L = K.nodes(m)
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    w1 = N.new("ShaderNodeTexWave"); w1.wave_type = "BANDS"; w1.bands_direction = "DIAGONAL"; w1.inputs["Scale"].default_value = 22.0
    L.new(tc.outputs["Object"], w1.inputs["Vector"])
    st = N.new("ShaderNodeMapRange"); st.inputs["From Min"].default_value = 0.82; st.inputs["From Max"].default_value = 0.9
    L.new(w1.outputs["Fac"], st.inputs["Value"])
    mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"
    L.new(st.outputs["Result"], mx.inputs[0]); mx.inputs[6].default_value = (0.32, 0.02, 0.03, 1); mx.inputs[7].default_value = (0.7, 0.62, 0.5, 1)
    L.new(mx.outputs[2], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.35
    b.inputs["Coat Weight"].default_value = 0.5
    return m


IVORY = lacquer("ivory_lacquer", (0.78, 0.72, 0.6))
CARD_FACE = lacquer("card_face", (0.82, 0.78, 0.7), 0.3)
CARD_BACK = card_back("card_back")
GOLD = K.steel("gold_edge", (0.6, 0.42, 0.12), heat=0.0, rust=0.0, rough=0.28)
SUIT_RED = K.glow("fxG_suit_red", (1.0, 0.08, 0.06), 1.2, base=(0.5, 0.02, 0.02))
SUIT_GOLD = K.glow("fxG_suit_gold", (1.0, 0.7, 0.2), 1.2, base=(0.55, 0.38, 0.08))
VELVET = K.simple("velvet", (0.09, 0.01, 0.015), 0.85)
HOLE = K.simple("eye_hole", (0.006, 0.004, 0.004), 0.9)


# ------------------------------------------------------------------ the face
def face(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    d = sd_ellipsoid(P, (0, 0.02, 0.2), (0.8, 0.94, 0.84))
    d = smax(d, y - 0.86, 0.2)
    d = smin(d, sd_ellipsoid(P, (0, -0.36, -0.28), (0.6, 0.64, 0.52)), 0.25)
    d = smin(d, sd_ellipsoid(P, (0, -0.8, -0.5), (0.2, 0.16, 0.16)), 0.14)  # a pointed chin
    d = smax(d, -y - 1.0, 0.16)
    for s in (-1, 1):
        for p0, p1, r in (((s * 0.1, -0.975, 0.48), (s * 0.19, -0.97, 0.565), 0.03),
                          ((s * 0.19, -0.97, 0.565), (s * 0.31, -0.93, 0.585), 0.032),
                          ((s * 0.31, -0.93, 0.585), (s * 0.44, -0.84, 0.47), 0.028)):
            d = smin(d, sd_capsule(P, p0, p1, r), 0.06)  # arched brows peaking mid-eye (v1a's sloped in and read angry, v1's were flat bars)
        d = smin(d, sd_ellipsoid(P, (s * 0.44, -0.78, 0.04), (0.22, 0.16, 0.13)), 0.1)  # round cheeks
        q = P - np.array([s * 0.28, -0.97, 0.27])
        rot = np.stack([q[..., 0] * math.cos(0.15) + s * q[..., 2] * math.sin(0.15), q[..., 1],
                        -s * q[..., 0] * math.sin(0.15) + q[..., 2] * math.cos(0.15)], axis=-1)
        d = smax(d, -sd_ellipsoid(rot, (0, 0, 0), (0.12, 0.3, 0.05)), 0.012)  # almond eye holes
    d = smin(d, sd_capsule(P, (0, -0.98, 0.33), (0, -1.1, 0.06), 0.045), 0.05)  # nose
    d = smin(d, sd_ellipsoid(P, (0, -0.92, -0.2), (0.28, 0.12, 0.16)), 0.12)  # muzzle
    smile = np.where((np.abs(x) < 0.3) & (y < -0.8), z + 0.2 - 0.12 * (x / 0.28) ** 2 - 0.03 * np.sign(x) * (x / 0.28) ** 3, 9.0)
    d = groove(d, smile, 0.014, 0.008, 0.0)  # a thin sly smile, the right corner higher
    d = smin(d, sd_capsule(P, (0, 0.1, -0.5), (0, 0.12, -0.95), 0.5), 0.2)
    d = smax(d, -(z + 0.97), 0.03)
    edge = np.where(y < 0.2, y - (-0.42 + 0.22 * np.clip((0.55 - z) / 1.3, 0.0, 1.0)), 9.0)
    return groove(d, edge, 0.014, 0.014, -0.022)  # the face plate's rim


face_o = K.sdf_mesh("face", face, (-0.95, -1.25, -1.0), (0.95, 1.1, 1.2), 0.011, IVORY)
for s in (-1, 1):
    K.ball("eye_dark", 0.11, (s * 0.28, -0.83, 0.27), HOLE, (1.2, 1.0, 0.5), 16)


# ------------------------------------------------------------------ the suits, inlaid in rows across brow and cheeks
def suit2d(u, v, kind, r):
    """Signed distance (front plane, metres) to a card suit of size r centred at the origin, pointing up."""
    if kind == "diamond":
        return (np.abs(u) / 0.7 + np.abs(v)) * 0.6 - r * 0.6
    def circ(cx, cz, rr):
        return np.hypot(u - cx, v - cz) - rr
    if kind == "heart":
        d = np.minimum(circ(-0.45 * r, 0.25 * r, 0.5 * r), circ(0.45 * r, 0.25 * r, 0.5 * r))
        tri = np.maximum(np.abs(u) * 1.0 + (v - 0.15 * r) * -0.9 - 0.85 * r, -(v + 0.95 * r))
        return np.minimum(d, np.maximum(tri, v - 0.3 * r))
    if kind == "spade":
        d = np.minimum(circ(-0.42 * r, -0.2 * r, 0.45 * r), circ(0.42 * r, -0.2 * r, 0.45 * r))
        tri = np.maximum(np.abs(u) + (v + 0.1 * r) * 0.9 - 0.85 * r, -(v + 0.3 * r))
        d = np.minimum(d, np.maximum(tri, -(v + 0.35 * r)))
        stem = np.maximum(np.abs(u) - 0.12 * r - 0.2 * np.clip(-(v + 0.6 * r) / (0.4 * r), 0, 1) * r, np.abs(v + 0.75 * r) - 0.25 * r)
        return np.minimum(d, stem)
    d = np.minimum(np.minimum(circ(0, 0.38 * r, 0.36 * r), circ(-0.4 * r, -0.12 * r, 0.36 * r)), circ(0.4 * r, -0.12 * r, 0.36 * r))  # club
    stem = np.maximum(np.abs(u) - 0.1 * r - 0.2 * np.clip(-(v + 0.5 * r) / (0.4 * r), 0, 1) * r, np.abs(v + 0.65 * r) - 0.3 * r)
    return np.minimum(d, stem)


KINDS = ["spade", "heart", "club", "diamond"]
SUITS = []  # (x, z, kind)
for row, zz in enumerate((0.66, 0.84)):  # two rows across the brow
    for k, xx in enumerate(np.linspace(-0.4, 0.4, 5 - row)):
        SUITS.append((xx, zz, KINDS[(k + row) % 4]))
for s in (-1, 1):  # a column down each cheek
    for k, zz in enumerate((0.08, -0.12, -0.32)):
        SUITS.append((s * (0.46 - 0.04 * k), zz, KINDS[(k + (2 if s > 0 else 0)) % 4]))


def suits_field(P, red):
    x, z = P[..., 0], P[..., 2]
    d = np.full(x.shape, 9.0)
    for xx, zz, kind in SUITS:
        if (kind in ("heart", "diamond")) != red:
            continue
        d = np.minimum(d, suit2d(x - xx, z - zz, kind, 0.065))
    return d


for red, mat in ((True, SUIT_RED), (False, SUIT_GOLD)):  # a thin layer on the face where each suit lies
    K.sdf_mesh("suits", lambda P, red=red: np.maximum(np.maximum(suits_field(P, red), np.abs(face(P) - 0.002) - 0.006), P[..., 1] + 0.5),
               (-0.65, -1.2, -0.5), (0.65, -0.5, 1.0), 0.004, mat)


# ------------------------------------------------------------------ the fan of cards standing behind the head
FAN_AT = Vector((0.0, 0.66, 0.2))  # the pivot, low behind the head


def card_sd(P, ang):
    """A card 0.62 x 0.88 x 0.025 standing up behind the head, turned `ang` about the y axis from the pivot."""
    q = P - np.array(FAN_AT)
    c, s = math.cos(ang), math.sin(ang)
    u = q[..., 0] * c - q[..., 2] * s
    w = q[..., 0] * s + q[..., 2] * c
    return sd_box(np.stack([u, q[..., 1], w - 0.75], -1), (0, 0, 0), (0.3, 0.012, 0.44), 0.04)


ANGLES = [math.radians(a) for a in (-56, -28, 0, 28, 56)]
for i, a in enumerate(ANGLES):
    yoff = 0.05 * i - 0.1  # each card a little behind the last
    K.sdf_mesh("card", lambda P, a=a, yoff=yoff: card_sd(P - np.array([0, yoff, 0]), a),
               (-1.4, 0.3, -0.3), (1.4, 1.0, 1.5), 0.008, CARD_BACK)
    # the card's face (forward side) shows a big suit pip; the gold edge
    ctr = Vector((0, -0.015, 0.75)); rot = Vector((math.sin(a), 0, math.cos(a)))
    pos = FAN_AT + Vector((0, yoff, 0)) + rot * 0.75
    o = K.ball("card_pip", 0.09, tuple(pos + Vector((0, -0.016, 0))), CARD_FACE, (1.0, 0.25, 1.0), 12)
# a gold clasp at the fan's pivot
K.ball("fan_clasp", 0.09, tuple(FAN_AT + Vector((0, 0.15, 0))), GOLD, (1.0, 0.6, 1.0), 16)


# ------------------------------------------------------------------ the velvet hood under it all, down to the collar
def hood(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    th = np.arctan2(x, y)
    folds = 0.014 * np.sin(z * 18.0 + th * 3.0) + 0.01 * np.sin(th * 9.0 - z * 4.0)
    d = sd_ellipsoid(P, (0, 0.08, 0.28), (0.88, 1.0, 0.95)) - folds  # (v1b) bigger than the face plate everywhere (v1a: the plate showed through)
    d = smin(d, sd_capsule(P, (0, 0.12, -0.2), (0, 0.12, -0.92), 0.6 + folds), 0.15)
    d = np.maximum(d, -(d + 0.04))
    d = smax(d, -(y + 0.3), 0.06)  # behind the face plate only
    return smax(d, -(z + 0.97), 0.02)


K.sdf_mesh("hood", hood, (-0.95, -0.5, -1.0), (0.95, 1.1, 1.25), 0.011, VELVET)
if K.GAME:  # the game mesh's stand-ins (see BAKE_ONLY)
    for i, a in enumerate(ANGLES):
        pos = FAN_AT + Vector((0, 0.05 * i - 0.1, 0)) + Vector((math.sin(a), 0, math.cos(a))) * 0.75
        K.box("low_card", (0.66, 0.05, 0.92), tuple(pos), (0, a, 0), CARD_BACK, bev=0)

    def low_hood(P):
        th = np.arctan2(P[..., 0], P[..., 1])
        folds = 0.014 * np.sin(P[..., 2] * 18.0 + th * 3.0) + 0.01 * np.sin(th * 9.0 - P[..., 2] * 4.0)
        d = sd_ellipsoid(P, (0, 0.08, 0.28), (0.88, 1.0, 0.95)) - folds
        d = smin(d, sd_capsule(P, (0, 0.12, -0.2), (0, 0.12, -0.92), 0.6 + folds), 0.15)
        d = smax(d, -(P[..., 1] + 0.3), 0.06)
        return smax(d, -(P[..., 2] + 0.97), 0.02)
    K.sdf_mesh("low_hood", low_hood, (-0.95, -0.5, -1.0), (0.95, 1.1, 1.25), 0.016, VELVET)

if K.GAME:
    raise SystemExit(0)

K.stage(head=False)
K.shoot_views("jokers_debt")
print("ok")

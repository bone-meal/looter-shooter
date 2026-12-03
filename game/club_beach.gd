# Purpose: the beach club round the neon club and casino (polish pass, director 2026-12-03 "club island filler" ->
# BEACH CLUB): a plank boardwalk from the landing to the club's door with a spur to the casino's, tiki torches along it
# (all their flames one mesh: game/fire_flames.gd), lounger sets under parasols on the two beaches, a tiki bar, and
# palms round the shore (curved frond palms in the textured look, pole and ball in the flat look, like the islands').
# Every kind of thing is ONE MultiMesh (a few draw calls in all); colliders are plain shapes. Built with the club's inside.
# Spots are in metres from the club's middle (z+ = south, toward the landing); buildings fill x -26..32, z -14..6.
# Dependencies: game/fantasy_models.gd (the models of tools/blender/beach_club.py), game/fire_flames.gd,
# game/palm_builder.gd, game/surface_library.gd, game/look_props.gd.
extends RefCounted

const FantasyModels = preload("res://game/fantasy_models.gd")
const FireFlames = preload("res://game/fire_flames.gd")
const PalmBuilder = preload("res://game/palm_builder.gd")
const SurfaceLibrary = preload("res://game/surface_library.gd")
const LookProps = preload("res://game/look_props.gd")

# [x, z, yaw degrees] of each boardwalk piece (4 m long, along its yaw); the spur sits a hair lower (no flicker).
const WALK := [[0, 5, 0], [0, 9, 0], [0, 13, 0], [0, 17, 0], [0, 21, 0], [0, 25, 0], [0, 29, 0], [0, 33, 0], [0, 37, 0],
	[17.5, 8, 0], [17.5, 12, 0], [17.5, 16, 0], [14.2, 16.5, 90], [10.2, 16.5, 90], [6.2, 16.5, 90], [2.2, 16.5, 90]]
const TORCHES := [[-2.0, 7], [2.0, 7], [-2.0, 13], [-2.0, 19], [-2.0, 25], [2.0, 25], [-2.0, 31], [2.0, 31], [-2.0, 37], [2.0, 37],
	[15.6, 9], [19.4, 9], [19.4, 14], [12.2, 18.6], [6.2, 14.4]]
const SETS := [[-14, 25], [-22, 19], [-24, 29], [-13, 34], [11, 27], [21, 24], [28, 13], [19, 33]]  # loungers face away from the middle
const BAR := [-17.0, 11.0, 80.0]  # its painted front (the model's back = -f) toward the boardwalk
const PALMS := [[-34, 8], [-36, -6], [-33, -22], [-24, -30], [-10, -36], [6, -37], [20, -32], [33, -20], [36, -2], [34, 18], [27, 28],
	[9, 37], [-8, 37], [-30, 22], [-20, 7], [26, 10], [-6, 27]]


static func build(parent: Node3D, center: Vector3) -> void:
	var holder := Node3D.new()
	holder.name = "ClubBeach"
	parent.add_child(holder)
	var body := StaticBody3D.new()
	holder.add_child(body)
	var walk: Array[Transform3D] = []
	for piece: Array in WALK:
		var at := center + Vector3(float(piece[0]), -0.01 if int(piece[2]) != 0 or float(piece[0]) != 0.0 else 0.0, float(piece[1]))
		var t := Transform3D(Basis(Vector3.UP, deg_to_rad(float(piece[2]))), at)
		walk.append(t)
		_box(body, t, Vector3(2.6, 0.12, 4.0), 0.06)
	_field(holder, "boardwalk", walk)
	var torches: Array[Transform3D] = []
	var flames: Array = []
	for spot: Array in TORCHES:
		var at := center + Vector3(float(spot[0]), 0.0, float(spot[1]))
		torches.append(Transform3D(Basis(), at))
		flames.append([at + Vector3(0, 2.2, 0), 0.32, 0.6])
		_post(body, at, 0.08, 2.2)
	_field(holder, "tiki_torch", torches)
	FireFlames.build(holder, flames, false)  # one mesh for every torch's flame, no embers
	var sets: Array[Transform3D] = []
	for spot: Array in SETS:
		var off := Vector2(float(spot[0]), float(spot[1]))
		var yaw := atan2(-off.x, -off.y)  # the loungers' feet (the model's forward = its -z after the turn) toward the sea
		var t := Transform3D(Basis(Vector3.UP, yaw), center + Vector3(off.x, 0.0, off.y))
		sets.append(t)
		for side: float in [-0.75, 0.75]:  # each lounger a low block
			_box(body, t * Transform3D(Basis(), Vector3(side, 0.0, 0.0)), Vector3(0.75, 0.55, 2.0), 0.27)
		_post(body, t * Vector3(0, 0, -0.6), 0.06, 2.4)  # the parasol's pole
	_field(holder, "beach_set", sets)
	var bar := Transform3D(Basis(Vector3.UP, deg_to_rad(float(BAR[2]))), center + Vector3(float(BAR[0]), 0.0, float(BAR[1])))
	_field(holder, "tiki_bar", [bar])
	for k in 6:  # its posts and the counter ring (the barman's gap at the back stays open)
		var a := TAU * float(k) / 6.0
		_post(body, bar * Vector3(cos(a) * 2.6, 0.0, -sin(a) * 2.6), 0.12, 3.0)
	for k in 18:
		var a := TAU * (float(k) + 0.5) / 18.0
		if a > PI * 0.35 and a < PI * 0.65:
			continue
		_box(body, bar * Transform3D(Basis(Vector3.UP, a), Vector3(cos(a) * 1.8, 0.0, -sin(a) * 1.8)), Vector3(0.55, 1.15, 0.6), 0.575)
	_palms(holder, body, center)


# One MultiMesh of a beach_club model at these transforms (nothing drawn if the model is missing).
static func _field(holder: Node3D, model: String, at: Array) -> void:
	var mesh := FantasyModels.mesh(model)
	if mesh == null or at.is_empty():
		return
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = at.size()
	for i in at.size():
		many.set_instance_transform(i, at[i])
	var drawn := MultiMeshInstance3D.new()
	drawn.multimesh = many
	holder.add_child(drawn)


static func _palms(holder: Node3D, body: StaticBody3D, center: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var palms: Array[Transform3D] = []
	var trunks: Array[Transform3D] = []
	var crowns: Array[Transform3D] = []
	for spot: Array in PALMS:
		var at := center + Vector3(float(spot[0]), 0.0, float(spot[1]))
		var tall := rng.randf_range(0.9, 1.3)
		palms.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis.from_scale(Vector3.ONE * tall), at))
		trunks.append(Transform3D(Basis(), at + Vector3(0, 2.5, 0)))
		crowns.append(Transform3D(Basis(), at + Vector3(0, 5.1, 0)))
		_post(body, at, 0.3, 4.0)
	var bark := SurfaceLibrary.material("palm_bark", Color(0.5, 0.35, 0.2))
	LookProps.add(_many(holder, PalmBuilder.mesh(bark), palms, null), true)
	var trunk := CylinderMesh.new()  # the flat look: a pole and a ball, as on the islands
	trunk.top_radius = 0.18
	trunk.bottom_radius = 0.28
	trunk.height = 5.0
	var crown := SphereMesh.new()
	crown.radius = 1.8
	crown.height = 1.2
	LookProps.add(_many(holder, trunk, trunks, _flat(Color(0.5, 0.35, 0.2))), false)
	LookProps.add(_many(holder, crown, crowns, _flat(Color(0.2, 0.55, 0.25))), false)


static func _many(holder: Node3D, mesh: Mesh, at: Array[Transform3D], look: Material) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = at.size()
	for i in at.size():
		many.set_instance_transform(i, at[i])
	var drawn := MultiMeshInstance3D.new()
	drawn.multimesh = many
	if look != null:
		drawn.material_override = look
	holder.add_child(drawn)
	return drawn


static func _flat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	return m


# A box collider of `size` whose foot is at `at` (lifted by `up` = half its height).
static func _box(body: StaticBody3D, at: Transform3D, size: Vector3, up: float) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.transform = at.translated_local(Vector3(0, up, 0))
	body.add_child(shape)


static func _post(body: StaticBody3D, foot: Vector3, radius: float, height: float) -> void:
	var shape := CollisionShape3D.new()
	var drum := CylinderShape3D.new()
	drum.radius = radius
	drum.height = height
	shape.shape = drum
	shape.position = foot + Vector3(0, height * 0.5, 0)
	body.add_child(shape)

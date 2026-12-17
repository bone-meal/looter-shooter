# Purpose: (depth pass 2026-12-17, director: "the zombie island needs much more decorations" -> an OVERRUN ISLAND
# VILLAGE on every island, densest on home) places the fallen village's little scenes (data/island_decor.json): wrecked
# huts, sandbag posts, plank barricades, an overturned cart, an abandoned camp, a beached boat with its nets, bones and
# blood. Each scene goes where nothing of gameplay is (paintings, spawn, wall buys, shelters, bridges, perks, the
# village's stilts ...: the `clear` list), off hills, ridges, ruins and boulders, on fairly flat ground and apart from the
# other scenes; same seed and data on every machine, so everyone's colliders agree. One MultiMesh per model and island,
# drawn only near it; plain box or cylinder colliders on one static body (no pockets to get stuck in; the islands'
# navigation mesh bakes round them). Textured look only, like the scanned rocks.
# Dependencies: core/archipelago.gd, core/data_store.gd, game/model_library.gd (cc0: models), game/fantasy_models.gd
# (fx: models), game/look_props.gd.
extends RefCounted

const Archipelago = preload("res://core/archipelago.gd")
const DataStore = preload("res://core/data_store.gd")
const ModelLibrary = preload("res://game/model_library.gd")
const FantasyModels = preload("res://game/fantasy_models.gd")
const LookProps = preload("res://game/look_props.gd")

const DATA := "res://data/island_decor.json"
static var placed_scenes: Array = []  # [island index, spot (plan metres), set id] of every scene built (tools/dev_boot.gd "!decor")
const TRIES := 60  # spots tried per scene before it is left out
const STEEP := 1.1  # metres of rise across a scene's ground that is too much


# Builds every island's scenes under `parent` (the island's middle at `centre`). Returns the spots they cover (plan
# metres) so palms, rocks, plants and grass keep off them.
static func build(parent: Node3D, land: Archipelago, centre: Vector3, clear: Array[Vector2], keep: float) -> Array[Vector2]:
	var covered: Array[Vector2] = []
	placed_scenes.clear()
	var cfg := DataStore.load_json(DATA)
	if cfg.is_empty():
		return covered
	var sets: Dictionary = cfg["sets"]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(cfg.get("seed", 41))
	var body := StaticBody3D.new()
	body.name = "IslandDecor"
	body.position = centre
	parent.add_child(body)
	LookProps.add(body, true)
	var meshes := {}  # source -> Mesh (null = missing)
	for index in land.islands.size():
		var isle: Dictionary = land.islands[index]
		var plan: Dictionary = (cfg["islands"] as Dictionary).get(String(isle["id"]), {})
		var placed: Array = []  # [spot, radius]
		var fields := {}  # source -> Array[Transform3D]
		for set_id: String in plan:
			var def: Dictionary = sets[set_id]
			for n in int(plan[set_id]):
				var spot: Variant = _spot(land, index, def, clear, keep, placed, rng)
				if spot == null:
					continue
				var at: Vector2 = spot
				var yaw := rng.randf_range(0.0, TAU)
				placed.append([at, float(def["radius"])])
				placed_scenes.append([index, at, set_id])
				covered.append(at)
				for k in 6:  # (palms and rocks keep KEEP_CLEAR from each of these)
					covered.append(at + Vector2(float(def["radius"]) * 0.6, 0.0).rotated(TAU * k / 6.0))
				for item: Array in def["items"]:
					_item(body, land, index, at, yaw, item, meshes, fields)
				for stain: Array in def.get("blood", []):
					_blood(body, land, index, at, yaw, stain)
		for source: String in fields:
			_field(body, meshes[source], fields[source], float(isle["radius"]) + float(land.cfg["scatter_range"]))
	return covered


# A free spot for one scene on island `index`, or null.
static func _spot(land: Archipelago, index: int, def: Dictionary, clear: Array[Vector2], keep: float, placed: Array, rng: RandomNumberGenerator) -> Variant:
	var isle: Dictionary = land.islands[index]
	var radius := float(isle["radius"])
	var need := float(def["radius"])
	for attempt in TRIES:
		var r := 0.0
		if String(def.get("where", "inland")) == "shore":
			r = rng.randf_range(radius - 7.0, radius - 3.5)
		else:
			r = radius * sqrt(rng.randf_range(0.17 * 0.17, 0.8 * 0.8))  # even over the area
		var at: Vector2 = (isle["at"] as Vector2) + Vector2(r, 0.0).rotated(rng.randf_range(0.0, TAU))
		if land.island_near(at.x, at.y) != index or not land.on_land(at.x, at.y):
			continue
		if _near_any(at, clear, keep + need) or land.blocked(at.x, at.y, need, true):
			continue
		var apart := true
		for other: Array in placed:
			if at.distance_to(other[0]) < need + float(other[1]) + 2.0:
				apart = false
				break
		if not apart:
			continue
		var low := INF
		var high := -INF
		for k in 8:  # the ground under it must be fairly level
			var p := at + Vector2(need * 0.8, 0.0).rotated(TAU * k / 8.0)
			var h := land.island_height(index, p.x, p.y)
			low = minf(low, h)
			high = maxf(high, h)
		if high - low > STEEP or not land.on_land(at.x + need, at.y) or not land.on_land(at.x - need, at.y):
			continue
		return at
	return null


static func _near_any(spot: Vector2, list: Array[Vector2], within: float) -> bool:
	for p in list:
		if spot.distance_squared_to(p) < within * within:
			return true
	return false


# One model of a scene: its transform goes into the island's field for that model, its collider onto the body.
static func _item(body: StaticBody3D, land: Archipelago, index: int, at: Vector2, yaw: float, item: Array, meshes: Dictionary, fields: Dictionary) -> void:
	var source := String(item[0])
	if not meshes.has(source):
		meshes[source] = _mesh(source)
	var mesh: Mesh = meshes[source]
	if mesh == null:
		return
	var opts: Dictionary = item[4] if item.size() > 4 else {}
	var turn := yaw + deg_to_rad(float(item[3]))
	var p := at + Vector2(float(item[1]), float(item[2])).rotated(-yaw)
	var box := mesh.get_aabb()
	var tip := deg_to_rad(float(opts.get("tip", 0.0)))
	var ground := land.island_height(index, p.x, p.y)
	var y := ground - 0.03 + float(opts.get("y", 0.0))  # (sunk a touch so nothing floats on a slope)
	if tip == 0.0:
		y -= box.position.y  # its foot on the ground
	var basis := Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, tip)
	var place := Transform3D(basis, Vector3(p.x, y, p.y))
	if not fields.has(source):
		var fresh: Array[Transform3D] = []
		fields[source] = fresh
	(fields[source] as Array[Transform3D]).append(place)
	if opts.has("boxes"):
		for b: Array in opts["boxes"]:
			_shape(body, place, Vector3(float(b[0]), float(b[1]), float(b[2])), Vector3(float(b[3]), float(b[4]), float(b[5])), false)
		return
	var solid := bool(opts.get("solid", tip == 0.0 and box.size.y >= 0.4))
	if not solid:
		return
	var middle := box.position + box.size * 0.5
	_shape(body, place, middle, box.size, bool(opts.get("round", false)))


static func _shape(body: StaticBody3D, place: Transform3D, middle: Vector3, size: Vector3, cylinder: bool) -> void:
	var shape := CollisionShape3D.new()
	if cylinder:
		var cyl := CylinderShape3D.new()
		cyl.radius = maxf(size.x, size.z) * 0.5
		cyl.height = size.y
		shape.shape = cyl
	else:
		var cube := BoxShape3D.new()
		cube.size = size
		shape.shape = cube
	shape.transform = Transform3D(place.basis, place * middle)
	body.add_child(shape)


static func _mesh(source: String) -> Mesh:
	var kind := source.get_slice(":", 0)
	var id := source.get_slice(":", 1)
	if kind == "fx":
		return FantasyModels.mesh(id)
	var parts := ModelLibrary.meshes(id)
	return null if parts.is_empty() else parts[0][1] as Mesh


# A blood stain projected onto the ground (and whatever stands in it, up to knee height).
static func _blood(body: StaticBody3D, land: Archipelago, index: int, at: Vector2, yaw: float, stain: Array) -> void:
	var path := "res://assets/decor/blood_%s.png" % String(stain[0])
	if not ResourceLoader.exists(path):
		return
	var p := at + Vector2(float(stain[1]), float(stain[2])).rotated(-yaw)
	var size := float(stain[3])
	var decal := Decal.new()
	decal.texture_albedo = load(path) as Texture2D
	decal.size = Vector3(size, 1.2, size)
	decal.position = Vector3(p.x, land.island_height(index, p.x, p.y) + 0.2, p.y)
	decal.rotation.y = yaw + deg_to_rad(float(stain[4]) if stain.size() > 4 else 0.0)
	decal.upper_fade = 0.15
	decal.lower_fade = 0.3
	decal.distance_fade_enabled = true
	decal.distance_fade_begin = 45.0
	decal.distance_fade_length = 15.0
	body.add_child(decal)


static func _field(parent: Node3D, mesh: Mesh, xforms: Array[Transform3D], far: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.visibility_range_end = far
	inst.visibility_range_end_margin = 8.0
	parent.add_child(inst)

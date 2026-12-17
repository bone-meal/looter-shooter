# Purpose: loads the fantasy world's prop models (assets/models/fantasy/, made by tools/blender/fantasy_props.py) and
# gives every part the material of what it is made of: the model names each part's material after its kind (plaster,
# timber, roof, bark, leaf ... see tools/blender/fantasy_kit.py) and carries the part's colour per corner; "paint" is
# plain matte colour and "glow" unshaded warm light for windows, fire and crystals. `scene` = a model to place once (buildings), `mesh` = its main mesh for
# drawing many copies in one call (trees, rocks, herbs), `creature` = an enemy's body (tools/blender/fantasy_creatures.py).
# Dependencies: game/surface_library.gd (the textures behind each kind of part), game/model_library.gd + data/fantasy/scans.json (scanned rocks in place of some props).
extends RefCounted

const SurfaceLibrary = preload("res://game/surface_library.gd")
const ModelLibrary = preload("res://game/model_library.gd")
const SCANS_PATH := "res://data/fantasy/scans.json"
const PROPS_PATH := "res://data/fantasy/props.json"

const FOLDER := "res://assets/models/fantasy/"
const KINDS := ["plaster", "adobe", "timber", "wood", "roof", "thatch", "slate", "stone", "sandstone", "cloth", "leather", "metal", "bark", "pinebark", "leaf", "rock", "fur", "scale", "ice", "bone", "feather"]

static var _paint: StandardMaterial3D
static var _glow: StandardMaterial3D
static var _fixed := {}  # mesh -> true once its materials were replaced
static var _scans := {}  # (depth pass) prop id -> its fitted scan mesh (or null)
static var _scan_defs := {}
static var _prop_sizes := {}


static func has_model(id: String) -> bool:
	return ResourceLoader.exists(FOLDER + id + ".gltf")


static func scene(id: String) -> Node3D:
	if not has_model(id):
		return null
	var root := (load(FOLDER + id + ".gltf") as PackedScene).instantiate() as Node3D
	for found in root.find_children("*", "MeshInstance3D", true, false):
		_fix((found as MeshInstance3D).mesh)
	return root


static func mesh(id: String) -> Mesh:
	var scanned := _scan(id)  # (depth pass) a scanned CC0 model drawn in its place (data/fantasy/scans.json)
	if scanned != null:
		return scanned
	if not has_model(id):
		return null
	var root := (load(FOLDER + id + ".gltf") as PackedScene).instantiate()
	var found := root.find_children("*", "MeshInstance3D", true, false)
	var out: Mesh = (found[0] as MeshInstance3D).mesh if not found.is_empty() else null
	root.free()
	if out != null:
		_fix(out)
	return out


# (depth pass 2026-12-17) The scan named for prop `id` in data/fantasy/scans.json, scaled to the prop's own size in
# data/fantasy/props.json (so placing, colliders and gathering are unchanged) and tinted; null when there is none or
# its model is not imported. Made once per prop.
static func _scan(id: String) -> Mesh:
	if _scans.is_empty():
		_scans = {"": null}
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SCANS_PATH))
		var props: Variant = JSON.parse_string(FileAccess.get_file_as_string(PROPS_PATH))
		if parsed is Dictionary and props is Dictionary:
			_scan_defs = (parsed as Dictionary).get("props", {})
			_prop_sizes = (props as Dictionary).get("props", {})
	if _scans.has(id):
		return _scans[id] as Mesh
	var def: Dictionary = _scan_defs.get(id, {})
	var size: Dictionary = _prop_sizes.get(id, {})
	var made: Mesh = null
	if not def.is_empty() and not size.is_empty():
		var sources: Array = []  # node "" = the first mesh, "*" = every mesh of the model (a tree: trunk + leaf cards)
		var node := String(def.get("node", ""))
		for entry: Array in ModelLibrary.meshes(String(def["model"])):
			if node == "*" or node == "" or String(entry[0]) == node:
				sources.append(entry[1])
				if node != "*":
					break
		if not sources.is_empty():
			made = _fitted(sources, Vector3(float(size["w"]), float(size["h"]), float(size["d"])), Color.html(String(def.get("tint", "#ffffff"))))
	_scans[id] = made
	return made


# One mesh of every surface of `sources`, scaled together to fill a box of `want` metres standing on the ground (its
# foot at y 0, centred), every surface material tinted by `tint`.
static func _fitted(sources: Array, want: Vector3, tint: Color) -> Mesh:
	var box: AABB = (sources[0] as Mesh).get_aabb()
	for m: Mesh in sources:
		box = box.merge(m.get_aabb())
	var k := Vector3(want.x / maxf(box.size.x, 0.001), want.y / maxf(box.size.y, 0.001), want.z / maxf(box.size.z, 0.001))
	var centre := Vector3(box.position.x + box.size.x * 0.5, box.position.y, box.position.z + box.size.z * 0.5)
	var out := ArrayMesh.new()
	for src: Mesh in sources:
		_fit_into(out, src, k, centre, tint)
	return out


static func _fit_into(out: ArrayMesh, src: Mesh, k: Vector3, centre: Vector3, tint: Color) -> void:
	for i in src.get_surface_count():
		var arrays := src.surface_get_arrays(i)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for v in verts.size():
			verts[v] = (verts[v] - centre) * k
		arrays[Mesh.ARRAY_VERTEX] = verts
		var normals: Variant = arrays[Mesh.ARRAY_NORMAL]
		if normals is PackedVector3Array:  # a stretched shape bends its normals the other way
			var n_list: PackedVector3Array = normals
			for v in n_list.size():
				n_list[v] = (n_list[v] / k).normalized()
			arrays[Mesh.ARRAY_NORMAL] = n_list
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mat := src.surface_get_material(i)
		if mat is BaseMaterial3D and tint != Color.WHITE:
			mat = (mat as BaseMaterial3D).duplicate()
			(mat as BaseMaterial3D).albedo_color *= tint
		out.surface_set_material(out.get_surface_count() - 1, mat)


# Gives a mesh made by our model scripts the materials its surfaces are named after (clothes pieces of the rigged
# characters, game/rigged_body.gd).
static func dress(target: Mesh) -> void:
	_fix(target)


static func has_creature(id: String) -> bool:
	return ResourceLoader.exists(FOLDER + "creatures/" + id + ".gltf")


# A creature's body. Each part keeps the texture of what it is made of, but in materials of its OWN (appended to
# `own`), so one creature can flash or freeze without the others; eyes and embers glow in `eye`.
# A model that is carried about (a staff): like a creature it gets materials of its own whose grain travels with it,
# and its glowing parts take `lit`.
static func held(id: String, lit: Material) -> Node3D:
	var root := (load(FOLDER + id + ".gltf") as PackedScene).instantiate() as Node3D
	var by_kind := {}
	for found in root.find_children("*", "MeshInstance3D", true, false):
		var piece := found as MeshInstance3D
		for i in piece.mesh.get_surface_count():
			var made := piece.mesh.surface_get_material(i)
			var kind := String(made.resource_name) if made != null else "paint"
			if kind == "glow":
				piece.set_surface_override_material(i, lit)
				continue
			if not by_kind.has(kind):
				by_kind[kind] = surface(kind).duplicate()
				(by_kind[kind] as StandardMaterial3D).uv1_world_triplanar = false
			piece.set_surface_override_material(i, by_kind[kind])
	return root


# A material of `kind` in one flat colour, for things built from plain boxes (the walls and floor of a room).
static func tinted(kind: String, color: Color) -> StandardMaterial3D:
	var m := surface(kind).duplicate() as StandardMaterial3D
	m.vertex_color_use_as_albedo = false
	m.albedo_color = Color(m.albedo_color.r * color.r, m.albedo_color.g * color.g, m.albedo_color.b * color.b)
	return m


static func creature(id: String, eye: Color, own: Array[StandardMaterial3D]) -> Node3D:
	var root := (load(FOLDER + "creatures/" + id + ".gltf") as PackedScene).instantiate() as Node3D
	var lit := StandardMaterial3D.new()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lit.albedo_color = eye
	var by_kind := {}
	for found in root.find_children("*", "MeshInstance3D", true, false):
		var piece := found as MeshInstance3D
		for i in piece.mesh.get_surface_count():
			var made := piece.mesh.surface_get_material(i)
			var kind := String(made.resource_name) if made != null else "paint"
			if kind == "glow":
				piece.set_surface_override_material(i, lit)
				continue
			if not by_kind.has(kind):
				by_kind[kind] = surface(kind).duplicate()
				(by_kind[kind] as StandardMaterial3D).uv1_world_triplanar = false  # the grain travels with the body instead of sliding over it
				own.append(by_kind[kind])
			piece.set_surface_override_material(i, by_kind[kind])
	return root


# The bounding box of a model, for its collider.
static func bounds(root: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for found in root.find_children("*", "MeshInstance3D", true, false):
		var piece := found as MeshInstance3D
		var local := piece.transform * piece.mesh.get_aabb()
		box = local if first else box.merge(local)
		first = false
	return box


static func paint() -> StandardMaterial3D:
	if _paint == null:
		_paint = StandardMaterial3D.new()
		_paint.vertex_color_use_as_albedo = true
		_paint.vertex_color_is_srgb = true
		_paint.roughness = 1.0
		_paint.metallic_specular = 0.1
	return _paint


static func glow() -> StandardMaterial3D:
	if _glow == null:
		_glow = StandardMaterial3D.new()
		_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glow.albedo_color = Color(1.0, 0.86, 0.5)
	return _glow


static var _stained: StandardMaterial3D


static func stained() -> StandardMaterial3D:
	if _stained == null:
		_stained = StandardMaterial3D.new()
		_stained.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_stained.vertex_color_use_as_albedo = true
		_stained.vertex_color_is_srgb = true
		_stained.albedo_color = Color(1.1, 1.06, 1.0)  # a little brighter than its paint: daylight through it
	return _stained


# The material for a part made of `kind` (the material name the model scripts give it): a textured surface of
# data/surfaces.json ("fx_<kind>") that keeps the part's own colour, plain paint for anything else.
static func surface(kind: String) -> StandardMaterial3D:
	if kind == "glow":
		return glow()
	if kind == "stained":  # (polish1 E5) stained glass: lit from behind, in its own colours
		return stained()
	if not KINDS.has(kind):
		return paint()
	var m := SurfaceLibrary.material("fx_" + kind, Color.WHITE)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true  # the models store screen-encoded colours (tools/blender/fantasy_kit.py real)
	return m


# (polish1 item 7) The material of a part of skinned clothes: the same surface by the mesh's own UVs, so the weave
# stays on the cloth while it bends (world or object triplanar slides over moving cloth: "swimming").
static func worn(kind: String) -> StandardMaterial3D:
	if not KINDS.has(kind):
		return paint()
	var m := SurfaceLibrary.material_uv("fx_garment" if kind == "cloth" else "fx_" + kind, Color.WHITE)  # (polish1 item 7) clothes get a fine weave, not the props' sacking
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	return m


# (polish1 item 13) A copy of a shared model's mesh for something that MOVES (the hub's turning stair): its textures in
# the object's own space, so they turn with it instead of staying still while it turns through them.
static func moving(target: Mesh) -> Mesh:
	var copy := target.duplicate() as Mesh
	var kinds: PackedStringArray = target.get_meta("kinds", PackedStringArray())
	for i in kinds.size():
		if KINDS.has(kinds[i]):
			var m := SurfaceLibrary.material_local("fx_" + kinds[i], Color.WHITE)
			m.vertex_color_use_as_albedo = true
			m.vertex_color_is_srgb = true
			copy.surface_set_material(i, m)
	return copy


static func _fix(target: Mesh) -> void:
	if _fixed.has(target):
		return
	_fixed[target] = true
	var kinds := PackedStringArray()  # what each surface is made of, kept for whoever merges meshes (game/fantasy_places.gd)
	for i in target.get_surface_count():
		var made := target.surface_get_material(i)
		kinds.append(String(made.resource_name) if made != null else "paint")
		target.surface_set_material(i, surface(kinds[i]))
	target.set_meta("kinds", kinds)

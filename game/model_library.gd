# Purpose: hands world builders the meshes inside the CC0 glTF models in assets/cc0/models/ (one file often holds
# several variants as separate nodes). The meshes keep their imported PBR materials and automatic LODs.
# Dependencies: none. A model that is not downloaded or not imported yet gives an empty list, so builders skip that prop.
extends RefCounted

const DIR := "res://assets/cc0/models/"

static var _cache := {}  # model id -> Array of [node name, Mesh]


# Every mesh of a model, in file order.
static func meshes(model_id: String) -> Array:
	if not _cache.has(model_id):
		var found: Array = []
		var path := "%s%s/%s_game.glb" % [DIR, model_id, model_id]  # (depth pass) a scan cut down to game size, when there is one
		if not ResourceLoader.exists(path):
			path = "%s%s/%s_1k.gltf" % [DIR, model_id, model_id]
		if ResourceLoader.exists(path):
			var scene := load(path) as PackedScene
			if scene != null:
				var root := scene.instantiate()
				_collect(root, found)
				root.free()
				if path.ends_with("_game.glb"):
					for entry: Array in found:
						_cut_out(entry[1] as Mesh)
		_cache[model_id] = found
	var list: Array = _cache[model_id]
	return list


# The mesh of one named node (null when missing).
static func mesh(model_id: String, node_name: String) -> Mesh:
	for entry: Array in meshes(model_id):
		if String(entry[0]) == node_name:
			return entry[1] as Mesh
	return null


# (depth pass) Leaf and grass cards come out of the glTF as see-through (alpha blend: sorting trouble, no shadows):
# made cut-outs instead, lit on both sides with the sun shining through.
static func _cut_out(mesh: Mesh) -> void:
	for i in mesh.get_surface_count():
		var m := mesh.surface_get_material(i) as BaseMaterial3D
		if m == null or m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
		m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.backlight_enabled = true
		m.backlight = Color(0.16, 0.2, 0.08)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


static func _collect(node: Node, into: Array) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		into.append([String(node.name), (node as MeshInstance3D).mesh])
	for child in node.get_children():
		_collect(child, into)

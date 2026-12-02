# Purpose: (polish pass, casino draw calls) folds a node's plain, still meshes into one mesh: every DIRECT child
# MeshInstance3D whose material is a plain StandardMaterial3D (one colour, no texture, opaque) and is not in `live`
# (materials the caller still changes, e.g. flashing bulbs) is copied into one ArrayMesh with its colour in the
# vertices, one surface per look (lit / unshaded, roughness, metallic), and freed. Twenty boxes of a slot cabinet
# become one or two draw calls (and one or two again per shadow split and per light).
# Dependencies: none.
extends RefCounted


static var _looks := {}  # "unshaded|roughness|metallic" -> the shared vertex-colour material


static func fold(holder: Node3D, live: Array = []) -> MeshInstance3D:
	var groups := {}  # look key -> {"v", "n", "c", "i", "mat"}
	var done: Array[MeshInstance3D] = []
	for child in holder.get_children():
		var piece := child as MeshInstance3D
		if piece == null or piece.mesh == null or not piece.visible or piece.skin != null or piece.mesh.get_surface_count() == 0:
			continue
		var mat := piece.material_override as StandardMaterial3D
		if mat == null or live.has(mat) or mat.albedo_texture != null or mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED \
				or mat.emission_enabled or mat.blend_mode != BaseMaterial3D.BLEND_MODE_MIX or mat.cull_mode != BaseMaterial3D.CULL_BACK:
			continue
		var unshaded := mat.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED
		var key := "%s|%.2f|%.2f" % [str(unshaded), mat.roughness, mat.metallic]
		if not groups.has(key):
			groups[key] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "i": PackedInt32Array(), "mat": _look(unshaded, mat.roughness, mat.metallic)}
		var g: Dictionary = groups[key]
		var xf := piece.transform
		var turn := xf.basis.inverse().transposed()  # normals of a squashed piece (a scaled sphere) bend the right way
		var colour := mat.albedo_color
		var all_v: PackedVector3Array = g["v"]  # (packed arrays are values: filled here, put back below)
		var all_n: PackedVector3Array = g["n"]
		var all_c: PackedColorArray = g["c"]
		var all_i: PackedInt32Array = g["i"]
		for s in piece.mesh.get_surface_count():
			var arrays := piece.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
			var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var base := all_v.size()
			for k in verts.size():
				all_v.append(xf * verts[k])
				all_n.append((turn * (normals[k] if k < normals.size() else Vector3.UP)).normalized())
				all_c.append(colour)
			if index.is_empty():
				for k in verts.size():
					all_i.append(base + k)
			else:
				for k in index:
					all_i.append(base + k)
		g["v"] = all_v
		g["n"] = all_n
		g["c"] = all_c
		g["i"] = all_i
		done.append(piece)
	if done.size() < 2:
		return null
	var mesh := ArrayMesh.new()
	for key: String in groups:
		var g: Dictionary = groups[key]
		if (g["i"] as PackedInt32Array).is_empty():
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = g["v"]
		arrays[Mesh.ARRAY_NORMAL] = g["n"]
		arrays[Mesh.ARRAY_COLOR] = g["c"]
		arrays[Mesh.ARRAY_INDEX] = g["i"]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, g["mat"])
	var whole := MeshInstance3D.new()
	whole.name = "Folded"
	whole.mesh = mesh
	whole.cast_shadow = done[0].cast_shadow
	holder.add_child(whole)
	for piece in done:
		piece.free()
	return whole


static func _look(unshaded: bool, roughness: float, metallic: float) -> StandardMaterial3D:
	var key := "%s|%.2f|%.2f" % [str(unshaded), roughness, metallic]
	if not _looks.has(key):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = roughness
		m.metallic = metallic
		if unshaded:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_looks[key] = m
	return _looks[key]

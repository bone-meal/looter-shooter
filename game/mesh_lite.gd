# Purpose: (polish pass, island plant triangles) a lighter copy of a mesh: each surface's indices replaced by the
# finest of its generated detail levels that fits its share of a triangle budget (meshes under the budget come back
# unchanged). For scattered plants drawn as one MultiMesh per island: the engine picks ONE
# detail level for a whole MultiMesh by its middle, so standing on an island every plant there drew its full model
# (one plant had 15 800 triangles). Made once per mesh and budget, kept.
# Dependencies: none (ImporterMesh.generate_lods).
extends RefCounted

static var _made := {}  # "mesh id|budget" -> Mesh


static func lighter(mesh: Mesh, budget: int) -> Mesh:
	var key := "%d|%d" % [mesh.get_instance_id(), budget]
	if _made.has(key):
		return _made[key]
	var total := 0
	for s in mesh.get_surface_count():
		total += _tris(mesh.surface_get_arrays(s))
	if total <= budget:
		_made[key] = mesh
		return mesh
	var share := float(budget) / float(total)  # every surface keeps about this share
	var im := ImporterMesh.new()
	for s in mesh.get_surface_count():
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(s), [], {}, mesh.surface_get_material(s))
	im.generate_lods(60.0, 25.0, [])
	var lite := ImporterMesh.new()
	for s in im.get_surface_count():
		var arrays := im.get_surface_arrays(s)
		var want := float(_tris(arrays)) * share
		var best: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for l in im.get_surface_lod_count(s):  # finer first: the first that fits
			best = im.get_surface_lod_indices(s, l)
			if float(best.size()) / 3.0 <= want:
				break
		arrays[Mesh.ARRAY_INDEX] = best
		lite.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, im.get_surface_material(s))
	lite.generate_lods(60.0, 25.0, [])  # its own coarser levels again, for the engine to pick from afar (the model had them)
	var out := lite.get_mesh()
	_made[key] = out
	return out


static func _tris(arrays: Array) -> int:
	if arrays[Mesh.ARRAY_INDEX] != null:
		return floori((arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3.0)
	return floori((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3.0)

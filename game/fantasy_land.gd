# Purpose: draws the ground of the fantasy world around the player: square chunks of terrain (mesh coloured per corner
# + collision) are worked out on background threads and shown a few per frame, far ones are dropped, a coarse mesh of
# the whole land shows distant hills, and one sheet of water marks the sea. Emits chunk_loaded / chunk_unloaded so
# other scripts can dress and undress the chunks.
# Dependencies: core/fantasy_terrain.gd (heights and colours), game/fantasy_models.gd (the shared paint material).
extends Node3D

const LavaLook := preload("res://game/lava_look.gd")  # (polish1 looks)
const FantasyTerrain = preload("res://core/fantasy_terrain.gd")
const FantasyModels = preload("res://game/fantasy_models.gd")
const FantasyGround = preload("res://game/fantasy_ground.gd")
const WaterSurface = preload("res://game/water_surface.gd")

signal chunk_loaded(key: Vector2i, origin: Vector3)
signal chunk_unloaded(key: Vector2i)

const CELLS := 12  # squares along one side of a chunk
const FAR_CELLS := 120  # squares along one side of the whole-land mesh (50 m each since the world is 6 km wide)
# The whole-land mesh is coarse: where real ground chunks are shown it is cut away (uniform `hole`), or it would lie
# over gorges and hollows it knows nothing about.
const COUNTRY_FAR_M := 16.0  # (polish1 F1a) metres a square of a country's whole-land mesh
const FAR_DROP := 5.0  # the far mesh sits this much lower so near ground always covers it
const APPLY_PER_FRAME := 2

var terrain: FantasyTerrain
var radius := 5  # chunks kept around the player

var _chunk: float
var _half: int  # chunks from the middle of the land to its edge
var _chunks := {}  # Vector2i -> Node3D (null while it is being worked out)
var _grids := {}  # Vector2i -> [vertices, blend] of a shown chunk's mesh: cheap ground look-ups (see `ground`)
var _ready_list: Array = []  # [key, arrays, faces] from the threads
var _lock := Mutex.new()
var _center := Vector2i(9999, 9999)
var _far_mat: ShaderMaterial = FantasyGround.far_material()  # one colour sum and one light with the near ground
var _far_tints: Array[Color] = []  # per region: FantasyGround.far_tint of its surface (read by the far mesh's worker)
var _rock_tint := Color.WHITE
var _gen := 0  # (polish1 F3) raised by repaint(): chunks and far meshes worked out before it are thrown away
var _far: MeshInstance3D = null


func setup(land: FantasyTerrain) -> void:
	terrain = land
	_chunk = float(terrain.data["chunk"])
	_half = ceili(terrain.size / _chunk / 2.0)
	_add_far_mesh()
	var water := MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(terrain.size * 1.6, terrain.size * 1.6)
	water.mesh = sheet
	water.material_override = WaterSurface.material(Color(0.16, 0.42, 0.62))  # the same sea as around the island
	water.position.y = terrain.sea
	add_child(water)
	var lava: ShaderMaterial = LavaLook.material()  # (polish1 looks) drifting crust over glowing rock, as the lava pools
	for lake: Dictionary in terrain.lakes:  # ponds and lakes: a sheet of water at each one's own level
		var pool := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = float(lake["r"]) + 1.5
		disc.bottom_radius = disc.top_radius
		disc.height = 0.02
		disc.radial_segments = 24
		disc.rings = 1
		pool.mesh = disc
		pool.material_override = lava if String(lake["water"]) == "lava" else water.material_override
		pool.position = Vector3(float(lake["x"]), float(lake["level"]), float(lake["z"]))
		pool.visibility_range_end = 700.0
		pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pool)
	if terrain.country_shape != null:  # (polish1 F1a) a country's rivers: a ribbon of water down each, falling with its bed
		for river: Dictionary in terrain.country_shape.rivers:
			add_child(_river_sheet(river, water.material_override))


# One river's water: a strip a little wider than its bed, at its water level point by point.
func _river_sheet(river: Dictionary, mat: Material) -> MeshInstance3D:
	var pts: PackedVector2Array = river["points"]
	var wid: PackedFloat32Array = river["width"]
	var lev: PackedFloat32Array = river["level"]
	var verts := PackedVector3Array()
	var faces := PackedInt32Array()
	for i in pts.size():
		var along := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var side := Vector2(-along.y, along.x) * (wid[i] * 0.5 + 0.8)
		verts.append(Vector3(pts[i].x + side.x, lev[i], pts[i].y + side.y))
		verts.append(Vector3(pts[i].x - side.x, lev[i], pts[i].y - side.y))
		if i > 0:
			var k := i * 2
			faces.append_array([k - 2, k - 1, k, k - 1, k + 1, k, k - 2, k, k - 1, k - 1, k, k + 1])  # both windings: seen from above whichever way it runs
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	normals.fill(Vector3.UP)
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = faces
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var sheet := MeshInstance3D.new()
	sheet.mesh = mesh
	sheet.material_override = mat
	sheet.visibility_range_end = 900.0
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return sheet


func chunk_size() -> float:
	return _chunk


func key_at(local: Vector3) -> Vector2i:
	return Vector2i(floori(local.x / _chunk), floori(local.z / _chunk))


func loaded(key: Vector2i) -> bool:
	return _chunks.get(key) != null


# Height and how trodden the ground is at a point, read from the shown chunk's own mesh (x = height, y = trodden
# 0..1). About twenty times cheaper than asking the terrain rules, and exactly what is drawn. Grass uses it.
# Returns Vector2(NAN, 0) where no chunk is shown.
func ground(x: float, z: float) -> Vector2:
	var key := Vector2i(floori(x / _chunk), floori(z / _chunk))
	if not _grids.has(key):
		return Vector2(NAN, 0.0)
	var verts: PackedVector3Array = _grids[key][0]
	var blend: PackedFloat32Array = _grids[key][1]
	var cell := _chunk / float(CELLS)
	var fx := (x - float(key.x) * _chunk) / cell
	var fz := (z - float(key.y) * _chunk) / cell
	var gx := clampi(int(fx), 0, CELLS - 1)
	var gz := clampi(int(fz), 0, CELLS - 1)
	var tx := fx - float(gx)
	var tz := fz - float(gz)
	var i := gz * (CELLS + 1) + gx
	var j := i + CELLS + 1
	# (2026-11-23) the height on the drawn TRIANGLE (the mesh and its collider split each square from its top-right to its
	# bottom-left corner): a bilinear blend of the four corners was up to ~1.2 m off on steep, twisted squares, and wheat,
	# herbs and props placed by it stood buried in the ground.
	var h := 0.0
	if tx + tz <= 1.0:
		h = verts[i].y + (verts[i + 1].y - verts[i].y) * tx + (verts[j].y - verts[i].y) * tz
	else:
		h = verts[j + 1].y + (verts[j].y - verts[j + 1].y) * (1.0 - tx) + (verts[i + 1].y - verts[j + 1].y) * (1.0 - tz)
	return Vector2(h, lerpf(lerpf(blend[i * 4 + 2], blend[i * 4 + 6], tx), lerpf(blend[j * 4 + 2], blend[j * 4 + 6], tx), tz))


# How many chunks are on screen and how many are still being worked out.
func counts() -> Vector2i:
	var shown := 0
	for key: Vector2i in _chunks:
		if _chunks[key] != null:
			shown += 1
	return Vector2i(shown, _chunks.size() - shown)


# Call often with the player's position (in this node's space): starts and drops chunks as needed.
func follow(local: Vector3) -> void:
	var at := key_at(local)
	if at == _center:
		return
	_center = at
	for key: Vector2i in _chunks.keys():
		if maxi(absi(key.x - at.x), absi(key.y - at.y)) > radius + 1:
			if _chunks[key] != null:
				(_chunks[key] as Node3D).queue_free()
				chunk_unloaded.emit(key)
			_chunks.erase(key)
			_grids.erase(key)
	var wanted: Array[Vector2i] = []
	for dz in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			var key := Vector2i(at.x + dx, at.y + dz)
			if absi(key.x) <= _half and absi(key.y) <= _half and not _chunks.has(key):
				wanted.append(key)
	wanted.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - at).length_squared() < (b - at).length_squared())
	for key in wanted:
		_chunks[key] = null
		WorkerThreadPool.add_task(_work.bind(key, _gen), true)  # high priority: every pool thread may take them (low priority gets very few)
	_cut_far()


# Cuts the whole-land mesh away where real chunks are shown all round the player.
func _cut_far() -> void:
	var rings := -1
	for k in range(0, radius + 1):
		var whole := true
		for dz in range(-k, k + 1):
			for dx in range(-k, k + 1):
				if maxi(absi(dx), absi(dz)) != k:
					continue
				var key := Vector2i(_center.x + dx, _center.y + dz)
				if absi(key.x) <= _half and absi(key.y) <= _half and _chunks.get(key) == null:
					whole = false
		if not whole:
			break
		rings = k
	_far_mat.set_shader_parameter("hole", Vector4((float(_center.x) + 0.5) * _chunk, (float(_center.y) + 0.5) * _chunk, (float(rings) + 0.5) * _chunk - 1.0 if rings >= 1 else -1.0, 0.0))


# The player arrives (behind the fade): waits only for the ground under and right around the point. Everything
# further out is already queued nearest first and streams in over the next moments, with the far mesh showing
# meanwhile. (Waiting for every chunk held the game for seconds: round 4, load times.)
func load_now(local: Vector3) -> void:
	follow(local)
	var at := key_at(local)
	var waited := 0
	while not _ground_ready(at) and waited < 4000:
		_apply(64)
		OS.delay_msec(2)
		waited += 1


func _ground_ready(at: Vector2i) -> bool:
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var key := Vector2i(at.x + dx, at.y + dz)
			if _chunks.has(key) and _chunks[key] == null:
				return false
	return true


func _process(_delta: float) -> void:
	_apply(APPLY_PER_FRAME)


func _apply(limit: int) -> void:
	for _i in limit:
		_lock.lock()
		var job: Variant = _ready_list.pop_front() if not _ready_list.is_empty() else null
		_lock.unlock()
		if job == null:
			return
		var key: Vector2i = job[0]
		if int(job[6]) != _gen or not _chunks.has(key) or _chunks[key] != null:
			continue  # dropped again while it was being worked out
		var holder := Node3D.new()
		holder.position = Vector3(float(key.x) * _chunk, 0.0, float(key.y) * _chunk)
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, job[1], [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		mesh.surface_set_material(0, FantasyGround.material(job[3], job[4], job[5]))
		var shown := MeshInstance3D.new()
		shown.mesh = mesh
		holder.add_child(shown)
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var faces := ConcavePolygonShape3D.new()
		faces.backface_collision = true  # spells and shots aim at the ground with rays: both sides must stop them
		faces.set_faces(job[2])
		shape.shape = faces
		body.add_child(shape)
		holder.add_child(body)
		add_child(holder)
		_chunks[key] = holder
		_grids[key] = [job[1][Mesh.ARRAY_VERTEX], job[1][Mesh.ARRAY_CUSTOM0]]
		chunk_loaded.emit(key, holder.position)
		_cut_far()


# Runs on a worker thread: heights, normals and colours of one chunk.
func _work(key: Vector2i, gen: int) -> void:
	# the two regions that matter most here, and the trodden ground of the nearest place
	var mid_x := (float(key.x) + 0.5) * _chunk
	var mid_z := (float(key.y) + 0.5) * _chunk
	var w := terrain.weights(mid_x, mid_z)
	var first := 0
	var second := -1
	for i in w.size():
		if w[i] > w[first]:
			first = i
	for i in w.size():
		if i != first and w[i] > 0.02 and (second < 0 or w[i] > w[second]):
			second = i
	if second < 0:
		second = first
	var yard := "g_dirt"
	for p: Dictionary in terrain.places:
		if Vector2(mid_x - float(p["pos"][0]), mid_z - float(p["pos"][1])).length() < float(p["flat"]) + _chunk:
			yard = String(p.get("yard", "g_dirt"))
		for part: Array in p.get("tongue", []):  # (polish1 F3) a glacier's lower steps wear its ice
			if Vector2(mid_x - float(part[0]), mid_z - float(part[1])).length() < float(part[2]) + _chunk:
				yard = String(p.get("yard", "g_dirt"))
	var job := [key, _arrays(float(key.x) * _chunk, float(key.y) * _chunk, _chunk / float(CELLS), CELLS, 0.0, true, first, second), null,
		String(terrain.regions[first].get("surface", "g_grass")), String(terrain.regions[second].get("surface", "g_grass")), yard, gen]
	var verts: PackedVector3Array = job[1][Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = job[1][Mesh.ARRAY_INDEX]
	var faces := PackedVector3Array()
	faces.resize(index.size())
	for i in index.size():
		faces[i] = verts[index[i]]
	job[2] = faces
	_lock.lock()
	_ready_list.append(job)
	_lock.unlock()


# Mesh arrays for a square patch of land starting at world (x0, z0); vertices are relative to that corner when
# `relative`, otherwise in land space.
# `first` and `second` are the region numbers whose grounds this patch blends (-1 = no blending wanted: the far land).
func _arrays(x0: float, z0: float, cell: float, cells: int, drop: float, relative: bool, first := -1, second := -1) -> Array:
	var side := cells + 1
	var heights := PackedFloat32Array()
	heights.resize((side + 2) * (side + 2))
	for gz in side + 2:
		for gx in side + 2:
			heights[gz * (side + 2) + gx] = terrain.height(x0 + float(gx - 1) * cell, z0 + float(gz - 1) * cell)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var blend := PackedFloat32Array()
	for gz in side:
		for gx in side:
			var i := (gz + 1) * (side + 2) + gx + 1
			var h := heights[i]
			var n := Vector3(heights[i - 1] - heights[i + 1], 2.0 * cell, heights[i - side - 2] - heights[i + side + 2]).normalized()
			var x := float(gx) * cell
			var z := float(gz) * cell
			verts.append(Vector3(x if relative else x0 + x, h - drop, z if relative else z0 + z))
			normals.append(n)
			colors.append(terrain.color(x0 + x, z0 + z, h, 1.0 - n.y))
			if first < 0:  # the far land: what the photos of the ground here would do to its colour (FantasyGround.far_tint)
				var tint := _far_tint(x0 + x, z0 + z, 1.0 - n.y)
				blend.append_array(PackedFloat32Array([tint.r, tint.g, tint.b, 0.0]))
			else:
				var w := terrain.weights(x0 + x, z0 + z)
				var share := 0.0 if first == second else w[second] / maxf(w[first] + w[second], 0.001)
				blend.append_array(PackedFloat32Array([share, smoothstep(0.3, 0.6, 1.0 - n.y), terrain.trodden(x0 + x, z0 + z), terrain.snow_at(x0 + x, z0 + z, h)]))  # (polish1 F1a) the 4th: snow lying here
	var index := PackedInt32Array()
	for gz in cells:
		for gx in cells:
			var a := gz * side + gx
			index.append_array(PackedInt32Array([a, a + 1, a + side, a + 1, a + side + 1, a + side]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_CUSTOM0] = blend
	arrays[Mesh.ARRAY_INDEX] = index
	return arrays



# The near ground's own mix (regions, rock on slopes, trodden ground) made of each surface's average instead of its photo.
func _far_tint(x: float, z: float, slope: float) -> Color:
	var w := terrain.weights(x, z)
	var tint := Color(0, 0, 0)
	var total := 0.0
	for i in w.size():
		if w[i] > 0.002:
			tint += _far_tints[i] * w[i]
			total += w[i]
	tint = tint / total if total > 0.0 else Color.WHITE
	tint = tint.lerp(_rock_tint, smoothstep(0.3, 0.6, slope))
	var worn := terrain.trodden(x, z)
	if worn > 0.0:
		tint = tint.lerp(FantasyGround.far_tint(String(terrain.place_at(x, z).get("yard", "g_dirt"))), worn)
	return tint


# The whole land as one coarse mesh for the distance. Its heights are worked out on a worker thread (it is not needed
# for the first steps: the chunks under the player come first).
func _add_far_mesh() -> void:
	for region: Dictionary in terrain.regions:
		_far_tints.append(FantasyGround.far_tint(String(region.get("surface", "g_grass"))))
	_rock_tint = FantasyGround.far_tint(FantasyGround.ROCK)
	WorkerThreadPool.add_task(_far_work.bind(_gen), true)


# (polish1 F3) The land's looks changed (the Hollow Crown repaints when its king falls): every chunk and the whole-land
# mesh are worked out afresh from the terrain's regions as they are now; the ground right round `local` at once.
func repaint(local: Vector3) -> void:
	_gen += 1
	for key: Vector2i in _chunks.keys():
		if _chunks[key] != null:
			(_chunks[key] as Node3D).queue_free()
			chunk_unloaded.emit(key)
	_chunks.clear()
	_grids.clear()
	_lock.lock()
	_ready_list.clear()
	_lock.unlock()
	_center = Vector2i(9999, 9999)
	if _far != null:
		_far.queue_free()
		_far = null
	_far_tints.clear()
	_add_far_mesh()
	load_now(local)


func _far_work(gen: int) -> void:
	var cells := FAR_CELLS
	if terrain.country_shape != null:  # (polish1 F1a) a country's mountains are seen from afar: a finer whole-land mesh (~16 m squares)
		cells = clampi(int(terrain.size / COUNTRY_FAR_M), FAR_CELLS, 288)
	_show_far.call_deferred(_arrays(-terrain.size / 2.0, -terrain.size / 2.0, terrain.size / float(cells), cells, FAR_DROP, false), gen)


func _show_far(arrays: Array, gen: int) -> void:
	if gen != _gen:
		return
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	mesh.surface_set_material(0, _far_mat)
	var far := MeshInstance3D.new()
	far.mesh = mesh
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(far)
	_far = far

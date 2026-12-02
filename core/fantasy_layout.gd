# Purpose: where everything stands in the fantasy world, worked out from data and repeatable numbers only (no
# rendering): the buildings and belongings of each place, the small sites scattered through the country, the trees, the
# things to gather and the fishing spots on real water. Every machine gets the same answer, so the game can draw it
# (game/fantasy_places.gd, game/fantasy_scatter.gd), build colliders from it, and creatures can walk around it
# (`walk`) without any physics. What can be bumped into is one rule for everybody: `boxes` (and `plugs`, which close
# the slits between things that stand too close to pass).
# Dependencies: core/fantasy_terrain.gd, data/fantasy/layouts.json (the rules), data/fantasy/props.json (sizes),
# data/fantasy/skilling.json (gather nodes). All positions are the world's own map metres (x east, z south).
extends RefCounted

const FantasyTerrain = preload("res://core/fantasy_terrain.gd")

const PIER_LOOK_M := 160.0  # (polish1 F1b) how far a landing looks for the sea its pier reaches into
const PIER_OPEN_M := 28.0  # ... where the water goes on this far past the shore (not a pool or a creek)
const FORD_LOOK_M := 90.0  # ... and a ford for the river it crosses
const BRIDGE_DECK := 0.45  # metres from a bridge span's foot to the top of its planks
const DOCK_DECK := 1.1  # metres from a dock's foot (sea level) to the top of its deck
const QUAY_TOP := 4.0  # (polish pass) a quay_wall's top above its foot, and a quay_pier's deck (tools/blender/harbour_props.py)
const PIER_TOP := 3.0
const QUAY_RISE := 1.6  # ... the quay's top above the sea

const TREE_SLOTS := 10
const CLUTTER_SLOTS := 12  # the most pieces of solid clutter on one piece of land
const NODE_SLOTS := 8
const GRID := 12.0  # metres: side of one square of the obstacle grid
const WADE := 0.5  # creatures do not go into water deeper than this
const PLUG_GAP := 1.3  # metres: a gap narrower than this between two things is closed (a player is 0.8 wide)

var terrain: FantasyTerrain
var rules: Dictionary
var props: Dictionary
var node_data: Dictionary
var interiors: RefCounted  # core/fantasy_interiors.gd, set by whoever builds the world (optional)

var _places := {}  # place id -> Array of items
var _sites := {}  # Vector2i cell -> site ({} = nothing there)
var _bridges: Array = []  # (polish1 F3) see bridge_items
var _trees := {}  # chunk key -> Array of [model, x, z, grow, turn]
var _clutter := {}  # chunk key -> Array of [model, x, z, grow, turn, radius]
var _grid := {}  # Vector2i square -> Array of [x, z, half width, half depth, cos, sin]
var _walk_over := {}  # models nobody bumps into (rugs, crop rows ...): rules "walk_over"
var rocks := {}  # (polish1 F1a) data/fantasy/country_rocks.json: a country's crags, scree and boulders
var _plugs := {}  # place or site id -> Array of [x, z, radius]
var _chunk: float
var _lake_spots := {}  # (polish pass) chunk key -> the lakes' fishing spots in it (_find_lake_spots, once)
var lava_pools: Array = []  # (polish pass) Vector3(x, z, radius): the story's lava pools shown now (game/fantasy_places.gd), kept out of like deep water


func _init(land: FantasyTerrain, layout_rules: Dictionary, prop_sizes: Dictionary, gather_nodes: Dictionary) -> void:
	terrain = land
	rules = layout_rules
	props = prop_sizes
	node_data = gather_nodes
	_chunk = float(terrain.data["chunk"])
	for model: String in rules.get("walk_over", []):
		_walk_over[model] = true


# --- places ---

# Everything standing in a place: [{"model", "x", "z", "turn", "solid", "station"}]. `keep` = spots to leave free
# (where people stand).
func place_items(place: Dictionary, keep: Array = []) -> Array:
	var id := String(place["id"])
	if not _places.has(id):
		var scheme := String(terrain.region_by_id(String(place["region"])).get("scheme", "amber"))
		var cx := float(place["pos"][0])
		var cz := float(place["pos"][1])
		var facing := _facing(place)
		_places[id] = _lay(rules["kinds"].get(String(place.get("layout", place["kind"])), []), cx, cz, float(place["flat"]), scheme, int(cx), int(cz), keep, false, facing)
		if String(place["kind"]) == "crossing":
			_crossing_extras(_places[id], place, facing)
		if place.has("harbour"):
			_harbour_extras(_places[id], place, facing)
		_remember(_places[id])
		if interiors != null:  # the furniture of the main story's walk-in houses stands in the open world
			for item: Dictionary in (_places[id] as Array).duplicate():
				for piece: Dictionary in interiors.call("furnish", item):
					var plain := String(piece["loot"]) == "" and String(piece["station"]) == ""
					if not (plain and covers(piece, interiors.call("entry_spot", item), 0.5)):  # nothing plain stands in the doorway
						(_places[id] as Array).append(piece)
	return _places[id]


# (polish1 F3) The bridges that carry a country's roads over water (core/fantasy_terrain.gd `bridges`), each to be
# built like a small place: [{"id", "x", "z", "items"}], one bridge_span per 4 m with its deck top at the road bed.
func bridge_items() -> Array:
	if _bridges.is_empty():
		for bridge: Dictionary in terrain.bridges:
			var items: Array = []
			for span: Array in bridge["spans"]:
				items.append({"model": "bridge_span", "x": float(span[0]), "z": float(span[1]), "turn": float(span[2]), "solid": true, "station": "", "run": true,
					"y": float(bridge["y"]) - BRIDGE_DECK, "deck_h": BRIDGE_DECK})
			_bridges.append({"id": String(bridge["id"]), "x": float(bridge["x"]), "z": float(bridge["z"]), "items": items})
	return _bridges


# --- sites: small spots between the places ---

func site_cell(x: float, z: float) -> Vector2i:
	var cell := float(rules["site_cell"])
	return Vector2i(floori(x / cell), floori(z / cell))


# The site of a grid cell: {"id", "x", "z", "kind", "items"} or {} when the cell is empty.
func site(cell: Vector2i) -> Dictionary:
	if _sites.has(cell):
		return _sites[cell]
	var found := {}
	var side := float(rules["site_cell"])
	if FantasyTerrain.hash01(cell.x, cell.y, 901) < float(rules["site_chance"]):
		var x := (float(cell.x) + 0.15 + 0.7 * FantasyTerrain.hash01(cell.x, cell.y, 902)) * side
		var z := (float(cell.y) + 0.15 + 0.7 * FantasyTerrain.hash01(cell.x, cell.y, 903)) * side
		if _open_country(x, z, 24.0):
			var region := terrain.region_at(x, z)
			var kind := _pick(rules["region_sites"].get(String(region["id"]), {}), FantasyTerrain.hash01(cell.x, cell.y, 904))
			if kind != "":
				found = {"id": "site:%d:%d" % [cell.x, cell.y], "x": x, "z": z, "kind": kind,
					"items": _lay(rules["sites"][kind], x, z, 16.0, String(region.get("scheme", "amber")), cell.x * 31 + 7, cell.y * 17 + 3, [], true)}
				_remember(found["items"])
	_sites[cell] = found
	return found


# Level, dry ground away from every place, lake and path.
func _open_country(x: float, z: float, room: float) -> bool:
	if terrain.height(x, z) < terrain.sea + 1.0 or terrain.normal(x, z).y < 0.965:
		return false
	for k in 4:
		var a := float(k) * TAU / 4.0
		if absf(terrain.height(x + cos(a) * room * 0.6, z + sin(a) * room * 0.6) - terrain.height(x, z)) > 1.6:
			return false
	for p: Dictionary in terrain.places:
		if Vector2(x - float(p["pos"][0]), z - float(p["pos"][1])).length() < float(p["flat"]) * 1.3 + room:
			return false
	for lake: Dictionary in terrain.lakes:
		if Vector2(x - float(lake["x"]), z - float(lake["z"])).length() < float(lake["r"]) + room:
			return false
	return terrain.trodden(x, z) < 0.05


func _pick(weights: Dictionary, roll: float) -> String:
	var total := 0.0
	for key: String in weights:
		total += float(weights[key])
	var left := roll * total
	for key: String in weights:
		left -= float(weights[key])
		if left <= 0.0:
			return key
	return ""


# --- the rule engine ---

func _size(model: String) -> Dictionary:
	return props.get(model, {"w": 1.0, "d": 1.0, "h": 1.0, "x": 0.0, "z": 0.0, "solid": false})


func _lay(list: Array, cx: float, cz: float, flat: float, scheme: String, seed_x: int, seed_z: int, keep: Array, slopes: bool, facing: float = 0.0) -> Array:
	var out: Array = []
	var taken: Array = []  # [x, z, radius] of what already stands
	for spot: Vector2 in keep:
		taken.append([spot.x, spot.y, 1.7])
	for rule: Dictionary in list:  # the road through each gate stays clear of whatever is placed by chance
		if rule.has("wall"):
			var gates := int(rule.get("gates", 0))
			for k in gates:
				var way := PI / 2.0 + float(k) * TAU / float(gates)
				for step in range(-2, 3):
					var out_m := float(rule["ring"]) * flat + float(step) * 4.0
					taken.append([cx + cos(way) * out_m, cz + sin(way) * out_m, 2.0])
	var salt := 0
	for rule: Dictionary in list:
		if not bool(rule.get("no_salt", false)):  # rules added later carry no_salt, so everything placed by chance stays where it was
			salt += 97
		if rule.has("wall"):
			var walled := rule
			if String(rule["wall"]).contains("$") or String(rule.get("gate", "")).contains("$"):  # (polish pass) the region's own wall and gate
				walled = rule.duplicate()
				for part: String in ["wall", "gate", "tower"]:
					if walled.has(part):
						walled[part] = String(walled[part]).replace("$", scheme)
			_wall(out, taken, walled, cx, cz, flat)
		elif rule.has("model"):
			var off := Vector2(float(rule["at_m"][0]), float(rule["at_m"][1])) if rule.has("at_m") else Vector2(float(rule["at"][0]), float(rule["at"][1])) * flat
			var turned := Basis(Vector3.UP, facing) * Vector3(off.x, 0.0, off.y)  # (polish1 F1b) a place that faces a way turns its plan with it
			var at := Vector2(cx + turned.x, cz + turned.z)
			var turn := deg_to_rad(float(rule.get("turn", 0.0))) + facing
			if String(rule.get("face", "")) == "in":
				turn = atan2(at.x - cx, at.y - cz)
			_put(out, taken, String(rule["model"]).replace("$", scheme), at.x, at.y, turn, String(rule.get("station", "")), true, slopes)
		else:
			var models: Array = rules["extras"].get(scheme, []) if rule.has("extras") else rule["models"]
			var count := int(rule.get("extras", rule.get("count", 0)))
			var metres := rule.has("ring_m")
			var ring: Variant = rule.get("ring_m", rule.get("ring", 0.5))
			var r0 := float(ring[0]) if ring is Array else float(ring)
			var r1 := float(ring[1]) if ring is Array else float(ring)
			if not metres:
				r0 *= flat
				r1 *= flat
			var even := bool(rule.get("even", false))
			if models.is_empty():
				continue
			for i in count:
				for attempt in (400 if rule.has("station") else 5):  # (polish1 E5) a station (the coach house) tries hard to find room (400: inside the wall too, polish1 F2)
					var h1 := FantasyTerrain.hash01(seed_x, seed_z, salt + i * 13 + attempt * 5)
					var h2 := FantasyTerrain.hash01(seed_x, seed_z, salt + i * 13 + attempt * 5 + 1)
					var h3 := FantasyTerrain.hash01(seed_x, seed_z, salt + i * 13 + attempt * 5 + 2)
					var a := (float(i) + (0.5 + (h1 - 0.5) * 0.3 if attempt == 0 else h1)) * TAU / float(count) if even else h1 * TAU
					var r := lerpf(r0, r1, sqrt(h2))
					var x := cx + cos(a) * r
					var z := cz + sin(a) * r
					var model := String(models[i % models.size()] if even else models[int(h3 * 997.0 + float(i)) % models.size()]).replace("$", scheme)
					var turn := h3 * TAU
					match String(rule.get("face", "any")):
						"in":
							turn = atan2(cos(a), sin(a))
						"out":
							turn = atan2(-cos(a), -sin(a))
					if _put(out, taken, model, x, z, turn, String(rule.get("station", "")), false, slopes):
						break
	return out


# (polish1 F1b) Which way a place's plan faces (its -z): a crossing looks out of the country, a ferry or ship landing
# toward the nearest open water (which is where its pier goes); every other place faces north (0).
func _facing(place: Dictionary) -> float:
	if String(place["kind"]) != "crossing" and not place.has("harbour"):  # (polish pass) a harbour faces its sea too
		return 0.0
	var cx := float(place["pos"][0])
	var cz := float(place["pos"][1])
	var spawn: Array = terrain.data["spawn"]
	var way := (Vector2(cx, cz) - Vector2(float(spawn[0]), float(spawn[1]))).normalized()
	if String(place.get("crossing", "")) in ["ferry", "voyage"] or place.has("harbour"):
		var best := INF
		for k in 32:
			var dir := Vector2.from_angle(TAU * float(k) / 32.0)
			var shore := _water_along(cx, cz, dir, "salt", PIER_LOOK_M, PIER_OPEN_M)
			if shore < best:
				best = shore
				way = dir
	return atan2(-way.x, -way.y)


# Metres from (x, z) along dir to the first water of that kind ("" = any), INF when none within `most`. `open` = the
# water must go on for that many metres more (the open sea, not a pool or a creek in the shore).
func _water_along(x: float, z: float, dir: Vector2, kind: String, most: float, open: float = 0.0) -> float:
	var m := 2.0
	while m <= most:
		var w := terrain.water_at(x + dir.x * m, z + dir.y * m)
		if w != "" and (kind == "" or w == kind):
			var on := true
			var k := 4.0
			while on and k <= open:
				on = terrain.water_at(x + dir.x * (m + k), z + dir.y * (m + k)) == w
				k += 4.0
			if on:
				return m
		m += 2.0
	return INF


# (polish1 F1b) What a crossing has that a plan cannot say: a ferry or ship landing's PIER from the shore out over the
# sea with its boat moored at the end (ferry_boat, or cog_ship for a voyage); a ford's STEPPING STONES across the river it fords. These stand at water level
# ("y"); a pier's collider is only as high as its deck ("deck_h").
func _crossing_extras(out: Array, place: Dictionary, facing: float) -> void:
	var cx := float(place["pos"][0])
	var cz := float(place["pos"][1])
	var dir := Vector2(-sin(facing), -cos(facing))
	var side := Vector2(dir.y, -dir.x)
	match String(place.get("crossing", "")):
		"ferry", "voyage":
			var shore := _water_along(cx, cz, dir, "salt", PIER_LOOK_M, PIER_OPEN_M)
			if shore == INF:
				return
			var long := 2 if String(place["crossing"]) == "ferry" else 3  # docks of 8 m end to end
			for k in long:
				var at := Vector2(cx, cz) + dir * (shore - 3.0 + 4.0 + 8.0 * float(k))
				out.append({"model": "dock", "x": at.x, "z": at.y, "turn": facing, "solid": true, "station": "", "y": terrain.sea, "deck_h": DOCK_DECK})
			var ship := String(place["crossing"]) == "voyage"  # a cog for a voyage, the ferry barge for a ferry, moored alongside the pier's end
			var along := (7.5 if ship else 4.5)
			var end := Vector2(cx, cz) + dir * (shore - 3.0 + 8.0 * float(long))
			var boat := end + dir * (along + 1.0)  # off the pier's end, unless a side has water all along the boat
			for way: float in [1.0, -1.0]:
				var beside := end - dir * along + side * way * (3.9 if ship else 3.2)
				if terrain.water_at(beside.x, beside.y) == "salt" and terrain.water_at(beside.x + dir.x * along, beside.y + dir.y * along) == "salt" \
						and terrain.water_at(beside.x - dir.x * along, beside.y - dir.y * along) == "salt":
					boat = beside
					break
			out.append({"model": "cog_ship" if ship else "ferry_boat", "x": boat.x, "z": boat.y, "turn": facing, "solid": true, "station": "",
				"y": terrain.sea - (1.1 if ship else 0.35), "deck_h": 2.55 if ship else 0.95})
		"ford":
			var river := _water_along(cx, cz, dir, "fresh", FORD_LOOK_M)
			var way := dir
			if river == INF:  # (polish pass) the river may run beside the ford, not straight out of the country: the nearest way to it
				for n in 16:
					var try_way := Vector2.from_angle(TAU * float(n) / 16.0)
					var m := _water_along(cx, cz, try_way, "fresh", FORD_LOOK_M)
					if m < river:
						river = m
						way = try_way
			if river == INF:
				return
			var turn := atan2(-way.x, -way.y)
			var x0 := cx + way.x * river
			var z0 := cz + way.y * river
			var near: Vector3 = terrain.country_shape.river_near(x0, z0) if terrain.country_shape != null else Vector3(INF, 0.0, 0.0)
			var level := near.z if near.x < INF else terrain.height(x0, z0)
			var across := maxf(near.y * 2.0 + 4.0, 6.0) if near.x < INF else 8.0
			var k := 0.0
			while k < across:  # stones of 3.8 m end to end from bank to bank
				var at := Vector2(x0, z0) + way * (k - 2.0 + 1.9)
				out.append({"model": "path_stones", "x": at.x, "z": at.y, "turn": turn, "solid": false, "station": "", "y": maxf(level + 0.04, terrain.height(at.x, at.y) + 0.02)})
				k += 3.8



# (polish pass, director 2026-12-02: Brinemouth's harbour quarter) A place with "harbour": {"quay", "piers", "ships",
# "boats", "cargo"} gets a stone quay along its shore (quay_wall segments of 8 m, stairs down to the water at both
# ends, the top QUAY_RISE over the sea), timber piers out from it with the ships moored alongside on their outer side,
# rowing boats along the quay's face, a treadwheel crane and goods on the quay. The place faces its sea (_facing).
func _harbour_extras(out: Array, place: Dictionary, facing: float) -> void:
	var spec: Dictionary = place["harbour"]
	var cx := float(place["pos"][0])
	var cz := float(place["pos"][1])
	var dir := Vector2(-sin(facing), -cos(facing))
	var side := Vector2(dir.y, -dir.x)
	var shore := _water_along(cx, cz, dir, "salt", PIER_LOOK_M, PIER_OPEN_M)
	if shore == INF:
		return
	var top := terrain.sea + QUAY_RISE
	var line := Vector2(cx, cz) + dir * (shore + 0.5)  # the quay's middle; its face stands 2 m further out
	var count := int(spec.get("quay", 5))
	for k in count:
		var at := line + side * (8.0 * (float(k) - float(count - 1) * 0.5))
		var model := "quay_stairs" if k == 0 or k == count - 1 else "quay_wall"
		out.append({"model": model, "x": at.x, "z": at.y, "turn": facing, "solid": true, "station": "", "y": top - QUAY_TOP, "deck_h": QUAY_TOP})
	var piers := int(spec.get("piers", 1))
	var ships: Array = spec.get("ships", [])
	var reach := 8.0 * float(count) * 0.5
	for i in piers:
		var off := reach * (2.0 * (float(i) + 1.0) / float(piers + 1) - 1.0)
		var away := 1.0 if off >= 0.0 else -1.0  # its ship lies on the side away from the middle
		var pieces := int(spec.get("pier_long", 3))
		for k in pieces:
			var at := line + dir * (2.0 + 4.0 + 8.0 * float(k)) + side * off
			out.append({"model": "quay_pier", "x": at.x, "z": at.y, "turn": facing, "solid": true, "station": "", "y": top - PIER_TOP, "deck_h": PIER_TOP})
		if i < ships.size():
			var ship := String(ships[i])
			var half := float(_size(ship)["w"]) * 0.5
			var at := line + dir * (2.0 + 4.0 * float(pieces)) + side * (off + away * (2.2 + half))
			var long := float(_size(ship)["d"]) * 0.5
			if terrain.water_at(at.x + dir.x * long, at.y + dir.y * long) == "salt" and terrain.water_at(at.x - dir.x * long, at.y - dir.y * long) == "salt":
				var cog := ship == "cog_ship"
				out.append({"model": ship, "x": at.x, "z": at.y, "turn": facing, "solid": true, "station": "", "y": terrain.sea - (1.1 if cog else 0.9), "deck_h": 2.55 if cog else 2.0})
	var boats := int(spec.get("boats", 0))
	for b in boats:  # rowing boats along the face, between the middle piers
		var along := (float(b) - float(boats - 1) * 0.5) * 4.6
		var at := line + dir * 4.4 + side * along
		if terrain.water_at(at.x, at.y) == "salt":
			out.append({"model": "boat", "x": at.x, "z": at.y, "turn": facing + PI * 0.5 + 0.15 * float(b % 2), "solid": false, "station": "", "y": terrain.sea - 0.3})
	var crane := line - dir * 0.6 + side * (reach * 0.2)
	out.append({"model": "harbour_crane", "x": crane.x, "z": crane.y, "turn": facing, "solid": true, "station": "", "y": top})
	for c in int(spec.get("cargo", 0)):  # goods waiting on the quay
		var at := line - dir * 1.6 + side * (reach * (-0.55 + 0.5 * float(c)))
		out.append({"model": "cargo_pile", "x": at.x, "z": at.y, "turn": facing + PI * 0.5 * float(c % 2), "solid": true, "station": "", "y": top})


# Adds one thing if it fits (does not overlap what stands, not in water; on a slope only when `slopes` allows a
# little). `forced` things (named with "at") are always added.
func _put(out: Array, taken: Array, model: String, x: float, z: float, turn: float, station: String, forced: bool, slopes: bool) -> bool:
	var size := _size(model)
	var solid := bool(size["solid"])
	var radius := maxf(float(size["w"]), float(size["d"])) * 0.45
	if not forced:
		if terrain.water_at(x, z) != "":
			return false
		if slopes and radius > 1.5 and terrain.normal(x, z).y < 0.95:
			return false
		for other: Array in taken:
			var reach := float(other[2]) + radius + 0.35 if solid else float(other[2]) * 0.8
			if absf(x - float(other[0])) < reach and absf(z - float(other[1])) < reach and Vector2(x - float(other[0]), z - float(other[1])).length() < reach:
				return false
		if station == "coach":  # (polish1 F2) walls are not in `taken`: a coach house stood across the town wall
			var side := _wall_side(out, x, z, radius + 1.0)
			if side < 0:
				return false
			if side == 2:  # outside the wall: it faces away from it, onto the road
				turn += PI
	if solid or radius > 1.2:
		taken.append([x, z, radius])
	if station == "coach":  # (polish1 F2) the coach house comes last and could stand over small props (nets at Sweetwater): those go
		for i in range(out.size() - 1, -1, -1):
			var item: Dictionary = out[i]
			if not bool(item["solid"]) and String(item["station"]) == "" and Vector2(x - float(item["x"]), z - float(item["z"])).length() < radius:
				out.remove_at(i)
	out.append({"model": model, "x": x, "z": z, "turn": turn, "solid": solid, "station": station})
	return true


# (polish1 F2) Where a circle of `radius` round (x, z) lies against a place's wall ring (the stretches already in `out`,
# marked "run"): 0 no wall, 1 wholly inside, 2 wholly outside, -1 across it.
func _wall_side(out: Array, x: float, z: float, radius: float) -> int:
	var middle := Vector2.ZERO
	var runs := 0
	for item: Dictionary in out:
		if bool(item.get("run", false)):
			middle += Vector2(float(item["x"]), float(item["z"]))
			runs += 1
	if runs == 0:
		return 0
	middle /= runs
	var ring := 0.0
	for item: Dictionary in out:
		if bool(item.get("run", false)):
			ring += Vector2(float(item["x"]), float(item["z"])).distance_to(middle)
	ring /= runs
	var d := Vector2(x, z).distance_to(middle)
	if d + radius < ring - 1.5:
		return 1
	return 2 if d - radius > ring + 1.5 else -1


# A wall around a place in stretches as long as the wall model, closed right up to its gates: the stretches of a run
# overlap a little rather than leave a hole. "tower" = a model built into the wall beside each gate.
# "open_to": "salt" leaves out the stretches with the sea within "open_m" metres outside them (a harbour's quay side).
func _wall(out: Array, taken: Array, rule: Dictionary, cx: float, cz: float, flat: float) -> void:
	var model := String(rule["wall"])
	var radius := float(rule["ring"]) * flat
	var length := maxf(float(_size(model)["w"]), 1.0)
	var gates := int(rule.get("gates", 0))
	var runs := maxi(gates, 1)
	var from_gate := 0.0  # metres from a gate's middle to where the wall meets it
	var tower := String(rule.get("tower", ""))
	if gates > 0:
		var gate := _size(String(rule["gate"]))
		from_gate = float(gate["w"]) * 0.5
		if gate.has("walls"):
			from_gate = 0.0
			for piece: Array in gate["walls"]:
				from_gate = maxf(from_gate, absf(float(piece[0])) + float(piece[2]) * 0.5)
		from_gate -= 0.3
	for k in runs:
		var start := PI / 2.0 + float(k) * TAU / float(runs)  # the first gate faces south
		var first := from_gate
		if gates > 0:
			_put(out, taken, String(rule["gate"]), cx + cos(start) * radius, cz + sin(start) * radius, atan2(-cos(start), -sin(start)), "", true, false)
			if tower != "":
				var wide := float(_size(tower)["w"])
				var beside := start + (from_gate + wide * 0.5 - 0.2) / radius
				_put(out, taken, tower, cx + cos(beside) * radius, cz + sin(beside) * radius, atan2(-cos(beside), -sin(beside)), "", true, false)
				first += wide - 0.5
		var span := TAU / float(runs) - (first + from_gate) / radius
		var count := ceili(span * radius / length)
		for i in count:
			var a := start + first / radius + (float(i) + 0.5) * span / float(count)
			var x := cx + cos(a) * radius
			var z := cz + sin(a) * radius
			var open := String(rule.get("open_to", ""))  # (polish pass) a harbour's wall leaves its sea side open
			if open != "" and _water_along(x, z, Vector2(cos(a), sin(a)), open, float(rule.get("open_m", 16.0))) != INF:
				continue
			if terrain.water_at(x, z) == "":
				out.append({"model": model, "x": x, "z": z, "turn": -a - PI / 2.0, "solid": true, "station": "", "run": true})


# --- trees, things to gather, fishing spots (per piece of land) ---

func _free_ground(x: float, z: float) -> bool:
	if terrain.height(x, z) < terrain.sea + 0.6 or terrain.normal(x, z).y < 0.8 or terrain.water_at(x, z) != "":
		return false
	if terrain.trodden(x, z) > 0.2:
		return false
	for p: Dictionary in terrain.places:
		if Vector2(x - float(p["pos"][0]), z - float(p["pos"][1])).length() < float(p.get("flat", 0.0)) * 1.15:
			return false
	var here := site(site_cell(x, z))
	return here.is_empty() or Vector2(x - float(here["x"]), z - float(here["z"])).length() > 22.0


# The trees of one piece of land: [model, x, z, grow, turn].
# (polish1 F3) The land's looks changed (the Hollow Crown repaints): trees and clutter are chosen afresh per chunk.
func forget_nature() -> void:
	_trees.clear()
	_clutter.clear()


func trees(key: Vector2i) -> Array:
	if _trees.has(key):
		return _trees[key]
	var out: Array = []
	for slot in TREE_SLOTS:
		var x := (float(key.x) + FantasyTerrain.hash01(key.x, key.y, slot * 3 + 1)) * _chunk
		var z := (float(key.y) + FantasyTerrain.hash01(key.x, key.y, slot * 3 + 2)) * _chunk
		var region: Dictionary = terrain.region_at(x, z)
		var kinds: Dictionary = region["trees"]
		if region.has("shore_trees") and terrain.height(x, z) < terrain.sea + float(region.get("shore_m", 4.0)):  # (polish pass) mangroves on the low ground by the water
			kinds = region["shore_trees"]
		var total := 0.0
		for id: String in kinds:
			total += float(kinds[id])
		var pick := FantasyTerrain.hash01(key.x, key.y, slot * 3 + 3) * float(TREE_SLOTS)
		if pick >= total or not _free_ground(x, z):
			continue
		for id: String in kinds:
			pick -= float(kinds[id])
			if pick <= 0.0:
				out.append([id, x, z, 0.8 + 0.5 * FantasyTerrain.hash01(key.x, key.y, slot * 3 + 40), FantasyTerrain.hash01(key.x, key.y, slot + 70) * TAU])
				break
	_trees[key] = out
	return out


# The solid clutter of one piece of land (boulders, logs, bushes ...: data/fantasy/world.json regions.clutter,
# {model: how many per chunk}): [model, x, z, grow, turn, radius]. It is why nobody walks backwards across the land
# for ever. Like trees it keeps off steep ground, water, paths, places and sites.
func clutter(key: Vector2i) -> Array:
	if _clutter.has(key):
		return _clutter[key]
	var out: Array = []
	for slot in CLUTTER_SLOTS:
		var x := (float(key.x) + FantasyTerrain.hash01(key.x, key.y, slot * 3 + 301)) * _chunk
		var z := (float(key.y) + FantasyTerrain.hash01(key.x, key.y, slot * 3 + 302)) * _chunk
		var kinds: Dictionary = terrain.region_at(x, z).get("clutter", {})
		var total := 0.0
		for id: String in kinds:
			total += float(kinds[id])
		var pick := FantasyTerrain.hash01(key.x, key.y, slot * 3 + 303) * float(CLUTTER_SLOTS)
		if pick >= total or not _free_ground(x, z):
			continue
		for id: String in kinds:
			pick -= float(kinds[id])
			if pick <= 0.0:
				var grow := 0.75 + 0.6 * FantasyTerrain.hash01(key.x, key.y, slot + 340)
				var size: Dictionary = props.get(id, {})
				out.append([id, x, z, grow, FantasyTerrain.hash01(key.x, key.y, slot + 370) * TAU, 0.21 * (float(size.get("w", 1.0)) + float(size.get("d", 1.0))) * grow])
				break
	if terrain.country_shape != null and not rocks.is_empty():
		out.append_array(_country_rocks(key))
	_clutter[key] = out
	return out


# (polish1 F1a) A country's rock by the lie of the land: crags break out of steep ground (faced downhill, deep in it),
# scree lies on the middle slopes, boulders on gentler ground, more of them the higher it is. Pieces:
# [model, x, z, grow, turn, radius, tilt, sink] (game/fantasy_scatter.gd stands them on the drawn ground).
func _country_rocks(key: Vector2i) -> Array:
	var out: Array = []
	var crag: Dictionary = rocks["crag"]
	var scree: Dictionary = rocks["scree"]
	var lump: Dictionary = rocks["boulder"]
	for slot in int(rocks.get("slots", 12)):
		var x := (float(key.x) + FantasyTerrain.hash01(key.x, key.y, slot * 5 + 601)) * _chunk
		var z := (float(key.y) + FantasyTerrain.hash01(key.x, key.y, slot * 5 + 602)) * _chunk
		var h := terrain.height(x, z)
		if h < terrain.sea + 1.0 or terrain.water_at(x, z) != "" or not _free_ground(x, z):
			continue
		var fall := Vector2(terrain.height(x + 3.0, z) - terrain.height(x - 3.0, z), terrain.height(x, z + 3.0) - terrain.height(x, z - 3.0)) / 6.0
		var steep := fall.length()
		var stone := String((rocks["stone"] as Dictionary).get(String(terrain.region_at(x, z)["id"]), "grey"))
		var roll := FantasyTerrain.hash01(key.x, key.y, slot * 5 + 603)
		var grow_t := FantasyTerrain.hash01(key.x, key.y, slot * 5 + 604)
		var downhill := atan2(fall.x, fall.y)  # the model's front (-z) turned to face down the slope
		var pick: Dictionary = {}
		var model := ""
		if steep >= float(crag["steep"][0]) and steep <= float(crag["steep"][1]) and roll < float(crag["chance"]) * smoothstep(float(crag.get("low", 0.0)), float(crag.get("high", 0.1)), h):
			pick = crag
			model = "crag_" + stone
		elif steep >= float(scree["steep"][0]) and steep <= float(scree["steep"][1]) and roll < float(scree["chance"]):
			pick = scree
			model = "scree_" + stone
		elif steep < float(lump["steep_most"]) and roll < lerpf(float(lump["chance_low"]), float(lump["chance_high"]), smoothstep(float(lump["low"]), float(lump["high"]), h)):
			pick = lump
			model = String((rocks["boulder_models"] as Dictionary).get(stone, "boulder_grey"))  # (polish pass) was read from the parameters' key of the same name: every boulder came out grey
			downhill = roll * 977.0
		var rare := FantasyTerrain.hash01(key.x, key.y, slot * 5 + 605)  # (polish pass) a few crags are cave mouths, a few boulders natural arches
		if pick == crag and rare < float(crag.get("cave", 0.0)):
			model = "cave_" + stone
		elif pick == lump and rare < float(lump.get("arch", 0.0)):
			model = "arch_" + stone
		if model == "" or not props.has(model):
			continue
		var grow := lerpf(float(pick["grow"][0]), float(pick["grow"][1]), grow_t)
		if pick == crag:  # high mountain faces carry bigger outcrops
			grow *= 1.0 + float(crag.get("mountain_grow", 0.0)) * smoothstep(float(crag.get("high", 90.0)), float(crag.get("high", 90.0)) * 2.0, h)
		if model.begins_with("cave_") or model.begins_with("arch_"):  # already big: kept near their modelled size
			grow = lerpf(0.85, 1.2, grow_t)
		var size: Dictionary = props[model]
		out.append([model, x, z, grow, downhill, 0.21 * (float(size.get("w", 1.0)) + float(size.get("d", 1.0))) * grow, float(pick["tilt"]), float(pick["sink"]) * grow])
	return out


# The things to gather on one piece of land: [slot, node id, x, y, z, turn]. Fishing spots sit ON the water of a lake,
# a pond or the sea, a rod's cast from the bank, and give that region's fresh or salt water fish.
func nodes(key: Vector2i) -> Array:
	var out: Array = []
	for slot in NODE_SLOTS:
		var x := (float(key.x) + FantasyTerrain.hash01(key.x, key.y, slot * 3 + 101)) * _chunk
		var z := (float(key.y) + FantasyTerrain.hash01(key.x, key.y, slot * 3 + 102)) * _chunk
		var kinds: Dictionary = terrain.region_at(x, z)["nodes"]
		var total := 0.0
		for id: String in kinds:
			total += float(kinds[id])
		var pick := FantasyTerrain.hash01(key.x, key.y, slot * 3 + 103) * maxf(float(NODE_SLOTS), total)
		if pick >= total or not _free_ground(x, z):
			continue
		for id: String in kinds:
			pick -= float(kinds[id])
			if pick <= 0.0:
				out.append([slot, id, x, terrain.height(x, z), z, FantasyTerrain.hash01(key.x, key.y, slot + 170) * TAU])
				break
	var patches: Array = terrain.data.get("patches", [])
	for pi in patches.size():  # (polish1 item 108) fixed patches (more meadowmint by Hale Farm): slots 900 + 20 per patch
		var patch: Dictionary = patches[pi]
		for k in int(patch["count"]):
			var a := TAU * float(k) / float(patch["count"]) + FantasyTerrain.hash01(pi, k, 401) * 0.8
			var r := float(patch["radius"]) * sqrt(0.15 + 0.85 * FantasyTerrain.hash01(pi, k, 402))
			var x := float(patch["pos"][0]) + cos(a) * r
			var z := float(patch["pos"][1]) + sin(a) * r
			if floori(x / _chunk) == key.x and floori(z / _chunk) == key.y and _free_ground(x, z):
				out.append([900 + pi * 20 + k, String(patch["node"]), x, terrain.height(x, z), z, FantasyTerrain.hash01(pi, k, 403) * TAU])
	var slot := NODE_SLOTS
	if _lake_spots.is_empty() and not terrain.lakes.is_empty():
		_find_lake_spots()
	for spot: Array in _lake_spots.get(key, []):  # (polish pass) found once for all chunks (it walked every lake's bank again for each chunk: 1.4 s at Sunscar's arrival)
		var id := String(terrain.region_at(float(spot[0]), float(spot[1]))["fish"]["fresh"])
		out.append([slot, id, float(spot[0]), float(spot[2]), float(spot[1]), 0.0])
		slot += 1
	for k in 3:  # and along the sea shore: where the water starts
		var x := (float(key.x) + FantasyTerrain.hash01(key.x, key.y, 300 + k)) * _chunk
		var z := (float(key.y) + FantasyTerrain.hash01(key.x, key.y, 310 + k)) * _chunk
		var h := terrain.height(x, z)
		if h < terrain.sea - 0.25 and h > terrain.sea - 1.6 and terrain.water_near(x, z, 6.0) != "" and _shore_near(x, z):
			out.append([slot, String(terrain.region_at(x, z)["fish"]["salt"]), x, terrain.sea + 0.02, z, 0.0])
			slot += 1
	return out


# The fishing spots round every lake, three metres in from the bank, by chunk: _lake_spots[key] = [[x, z, y], ...] in
# the lakes' order (the slots count up in that order, as before).
func _find_lake_spots() -> void:
	_lake_spots[Vector2i(1 << 30, 1 << 30)] = []  # (found: never empty again)
	for lake: Dictionary in terrain.lakes:
		var spots := maxi(int(float(lake["r"]) / 5.0), 3)
		for k in spots:
			var a := float(k) * TAU / float(spots) + 0.4
			var r := float(lake["r"]) - 3.0
			if terrain.country_shape != null:  # (polish1 F1b) a country's lake is no circle: in from its real bank, or no spot
				r = float(lake["r"])
				while r > 0.0 and terrain.water_at(float(lake["x"]) + cos(a) * r, float(lake["z"]) + sin(a) * r) == "":
					r -= 2.0
				r -= 3.0
			var x := float(lake["x"]) + cos(a) * r
			var z := float(lake["z"]) + sin(a) * r
			if r > 0.0:
				var key := Vector2i(floori(x / _chunk), floori(z / _chunk))
				if not _lake_spots.has(key):
					_lake_spots[key] = []
				(_lake_spots[key] as Array).append([x, z, float(lake["level"]) + 0.02])


func _shore_near(x: float, z: float) -> bool:
	for k in 8:
		var a := float(k) * TAU / 8.0
		if terrain.height(x + cos(a) * 4.5, z + sin(a) * 4.5) > terrain.sea + 0.1:
			return true
	return false


# --- walking around things ---

# Small or flimsy things (anything not solid, or under 2.5 m): lower graphics tiers place only a share of them.
func loose(item: Dictionary) -> bool:
	var size := _size(String(item["model"]))
	return not bool(item.get("solid", false)) or maxf(float(size["w"]), float(size["d"])) < 2.5


# The boxes a thing is made of for bumping into, in its own axes: [[x, z, width, depth, height]]. Nothing for what
# is walked over or through (rugs, crop rows ...: "walk_over" in the rules). A gate is its two sides and a walk-in
# house its wall pieces, so the way through stays open.
func boxes(item: Dictionary) -> Array:
	var model := String(item["model"])
	if not props.has(model) or _walk_over.has(model):
		return []  # unknown, or one of the low things nobody bumps into (rules "walk_over": rugs, crop rows, bushes, stumps, small rocks ...)
	var size: Dictionary = props[model]
	var out: Array = []
	if size.has("walls"):
		for piece: Array in size["walls"]:
			out.append([float(piece[0]), float(piece[1]), float(piece[2]), float(piece[3]), float(size["wall_h"])])
		return out
	var fit := 1.0 if item.has("run") else 0.92  # stretches of a wall close up; other things are a little smaller than they look
	return [[float(size["x"]), float(size["z"]), maxf(float(size["w"]) * fit, 0.3), maxf(float(size["d"]) * fit, 0.3), float(size["h"])]]


# True for the low things nobody bumps into (rules "walk_over").
func walked_over(model: String) -> bool:
	return _walk_over.has(model)


# Small, roughly square things get a ROUND collider of this radius, so nobody catches on their corners
# (0 = keep the box: long things, walls, buildings and anything made of several pieces).
func round_radius(item: Dictionary, box: Array) -> float:
	var wide := maxf(float(box[2]), float(box[3]))
	var narrow := minf(float(box[2]), float(box[3]))
	if item.has("run") or (props[String(item["model"])] as Dictionary).has("walls") or wide > 2.6 or wide > narrow * 1.6:
		return 0.0
	return (wide + narrow) * 0.25


# True when a thing's boxes cover a point (with `pad` to spare). Works in any flat axes the thing is given in: the
# map, or a room's own.
func covers(item: Dictionary, point: Vector2, pad: float) -> bool:
	for entry: Array in _map_boxes(item, false):
		var rel := point - Vector2(entry[0], entry[1])
		var local := Vector2(rel.x * float(entry[4]) - rel.y * float(entry[5]), rel.x * float(entry[5]) + rel.y * float(entry[4]))
		if absf(local.x) < float(entry[2]) + pad and absf(local.y) < float(entry[3]) + pad:
			return true
	return false


# The same boxes on the map: [x, z, half width, half depth, cos, sin] each. Creatures never go indoors, so for them
# (`whole`) a walk-in house is its whole footprint.
func _map_boxes(item: Dictionary, whole: bool) -> Array:
	var list := boxes(item)
	var size := _size(String(item["model"]))
	if whole and size.has("inner"):
		list = [[float(size["x"]), float(size["z"]), float(size["w"]), float(size["d"]), float(size["h"])]]
	var turn := float(item["turn"])
	var out: Array = []
	for box: Array in list:
		var ox := float(box[0]) * cos(turn) + float(box[1]) * sin(turn)
		var oz := -float(box[0]) * sin(turn) + float(box[1]) * cos(turn)
		out.append([float(item["x"]) + ox, float(item["z"]) + oz, float(box[2]) * 0.5, float(box[3]) * 0.5, cos(turn), sin(turn)])
	return out


func _remember(items: Array) -> void:
	for item: Dictionary in items:
		if bool(item.get("inside", false)):
			continue  # furniture of a walk-in house: the house itself is already in the way
		for entry: Array in _map_boxes(item, true):
			var reach := maxf(entry[2], entry[3]) + 1.0
			for gz in range(floori((entry[1] - reach) / GRID), floori((entry[1] + reach) / GRID) + 1):
				for gx in range(floori((entry[0] - reach) / GRID), floori((entry[0] + reach) / GRID) + 1):
					var square := Vector2i(gx, gz)
					if not _grid.has(square):
						_grid[square] = []
					(_grid[square] as Array).append(entry)


# Slits nobody could get through but a player could get wedged in: wherever two things of a place or site stand
# closer than `PLUG_GAP` without touching, a round post [x, z, radius] closes the gap. Worked out once per place.
func plugs(id: String, items: Array) -> Array:
	if _plugs.has(id):
		return _plugs[id]
	var found: Array = []
	var all: Array = []  # [box, item index, radius around its middle]
	for i in items.size():
		if loose(items[i]):
			continue  # small things are left out on low graphics tiers: a post beside nothing would be worse than a slit
		for box: Array in _map_boxes(items[i], false):
			all.append([box, i, Vector2(box[2], box[3]).length()])
	for a in all.size():
		var one: Array = all[a][0]
		for b in range(a + 1, all.size()):
			var two: Array = all[b][0]
			var apart := float(all[a][2]) + float(all[b][2]) + PLUG_GAP
			if absf(float(one[0]) - float(two[0])) > apart or absf(float(one[1]) - float(two[1])) > apart or int(all[a][1]) == int(all[b][1]):
				continue
			var near := _closest(one, two)
			var back := _closest(two, one)
			if float(back[0]) < float(near[0]):
				near = back
			if float(near[0]) > 0.08 and float(near[0]) < PLUG_GAP:
				var middle: Vector2 = ((near[1] as Vector2) + (near[2] as Vector2)) * 0.5
				found.append([middle.x, middle.y, PLUG_GAP * 0.5 + 0.25])
	_plugs[id] = found
	return found


# The corner of box `a` closest to box `b`: [distance, the corner, the nearest point of b]. 0 when a corner is inside.
func _closest(a: Array, b: Array) -> Array:
	var best := [INF, Vector2.ZERO, Vector2.ZERO]
	for corner: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
		var lx := corner.x * float(a[2])
		var lz := corner.y * float(a[3])
		var at := Vector2(float(a[0]) + lx * float(a[4]) + lz * float(a[5]), float(a[1]) - lx * float(a[5]) + lz * float(a[4]))
		var rel := at - Vector2(b[0], b[1])
		var local := Vector2(rel.x * float(b[4]) - rel.y * float(b[5]), rel.x * float(b[5]) + rel.y * float(b[4]))  # into b's own axes
		var held := Vector2(clampf(local.x, -float(b[2]), float(b[2])), clampf(local.y, -float(b[3]), float(b[3])))
		var d := local.distance_to(held)
		if d < float(best[0]):
			best = [d, at, Vector2(b[0], b[1]) + Vector2(held.x * float(b[4]) + held.y * float(b[5]), -held.x * float(b[5]) + held.y * float(b[4]))]
	return best


# Makes sure the places and sites around a point are laid out (call for wherever creatures are about to walk).
func prepare(x: float, z: float, reach: float = 160.0) -> void:
	for p: Dictionary in terrain.places:
		if Vector2(x - float(p["pos"][0]), z - float(p["pos"][1])).length() < float(p["flat"]) * 1.3 + reach:
			place_items(p)
	var cell := site_cell(x, z)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			site(cell + Vector2i(dx, dz))


# A point pushed out of whatever solid thing it is inside (`pad` = the walker's own radius).
func push_out(x: float, z: float, pad: float) -> Vector2:
	var at := Vector2(x, z)
	var square := Vector2i(floori(x / GRID), floori(z / GRID))
	if _grid.has(square):
		for entry: Array in _grid[square]:
			var rel := at - Vector2(entry[0], entry[1])
			var local := Vector2(rel.x * float(entry[4]) - rel.y * float(entry[5]), rel.x * float(entry[5]) + rel.y * float(entry[4]))  # into the thing's own axes
			var hw := float(entry[2]) + pad
			var hd := float(entry[3]) + pad
			if absf(local.x) < hw and absf(local.y) < hd:
				if hw - absf(local.x) < hd - absf(local.y):
					local.x = hw * signf(local.x if local.x != 0.0 else 1.0)
				else:
					local.y = hd * signf(local.y if local.y != 0.0 else 1.0)
				rel = Vector2(local.x * float(entry[4]) + local.y * float(entry[5]), -local.x * float(entry[5]) + local.y * float(entry[4]))
				at = Vector2(entry[0], entry[1]) + rel
	for tree: Array in trees(Vector2i(floori(at.x / _chunk), floori(at.y / _chunk))):
		var away := at - Vector2(tree[1], tree[2])
		var reach := 0.35 * float(tree[3]) + pad
		if away.length() < reach:
			at = Vector2(tree[1], tree[2]) + (away.normalized() if away.length() > 0.01 else Vector2.RIGHT) * reach
	for thing: Array in clutter(Vector2i(floori(at.x / _chunk), floori(at.y / _chunk))):
		var away := at - Vector2(thing[1], thing[2])
		var reach := float(thing[5]) + pad
		if away.length() < reach:
			at = Vector2(thing[1], thing[2]) + (away.normalized() if away.length() > 0.01 else Vector2.RIGHT) * reach
	return at


func blocked(x: float, z: float, pad: float) -> bool:
	return push_out(x, z, pad).distance_to(Vector2(x, z)) > 0.01 or terrain.water_at(x, z) != ""


# One step of a creature that walks on the land: from (x, z) by (step_x, step_z). It slides along walls and trees and
# stops at deep water (unless it `swims`). Returns the new x, z.
func walk(x: float, z: float, step_x: float, step_z: float, pad: float, swims: bool) -> Vector2:
	var to := push_out(x + step_x, z + step_z, pad)
	if not swims and _deep(to.x, to.y):
		to = push_out(x + step_x, z, pad)  # try along one side, then the other, else stay
		if _deep(to.x, to.y):
			to = push_out(x, z + step_z, pad)
			if _deep(to.x, to.y):
				return Vector2(x, z)
	return to


func _deep(x: float, z: float) -> bool:
	if terrain.height(x, z) < terrain.sea - WADE:
		return true
	for pool: Vector3 in lava_pools:
		if Vector2(x - pool.x, z - pool.y).length() < pool.z + 0.5:
			return true
	for lake: Dictionary in terrain.lakes:
		if Vector2(x - float(lake["x"]), z - float(lake["z"])).length() < float(lake["r"]) - 1.5:
			return true
	return false

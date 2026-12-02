# Purpose: pure (polish1 F1a): makes one COUNTRY (data/fantasy/countries/<id>.json) into the world data the fantasy
# land runs on (the same keys as data/fantasy/world.json): its shape, size, level band and spawn; the looks of
# world.json's regions as its regions (ground, sky, trees, gatherables), each at the country's level band; its
# CROSSINGS as places (flat ground, a name "To <country>") with what they lead to; (polish1 F3) the country's own
# places, people, roads, named areas and lake names placed by hand in data/fantasy/places/<id>.json (none yet = an empty land);
# (polish1) that file's "crossings_at" may move a crossing's landing (Skerholm's ferries stand in its cove, not on a cliff).
# Dependencies: none. Data: a country file, its places file + the loaded world.json (for the looks, names and folk).
extends RefCounted

const FOLDER := "res://data/fantasy/countries/"
const PLACES := "res://data/fantasy/places/"  # (polish1 F3) hand-placed places per country: not rewritten by the export
const CROSSING_FLAT := 9.0  # metres of level ground at a crossing
const EXIT_FROM_SPAWN := Vector2(10.0, -6.0)  # where the painting home stands, from the country's spawn
const CROSSING_REACH := 30.0  # metres over which a crossing's level ground eases back into the land
const HEART_FLAT := 16.0  # metres of level ground round the spawn (the painting home stands on it too)
const HEART_REACH := 60.0  # ... easing back into the land over this many metres (no pit walls round the spawn)
const HAZE := 0.4  # a country's fog: its looks' fog density times this (the land is seen across kilometres)


static func ids() -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(FOLDER):
		if f.ends_with(".json"):
			out.append(f.get_basename())
	return out


static func load_country(id: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(FOLDER + id + ".json")
	var parsed: Variant = JSON.parse_string(text)
	return parsed if parsed is Dictionary else {}


# (polish1, item 126) Every coach town of every country (the coach's roads across borders): [{"id", "country", "pos"}].
static func coach_towns(kinds: Array) -> Array:
	var out: Array = []
	for id in ids():
		if not FileAccess.file_exists(PLACES + id + ".json"):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PLACES + id + ".json"))
		if not parsed is Dictionary:
			continue
		for p: Dictionary in (parsed as Dictionary).get("places", []):
			if String(p.get("kind", "")) in kinds:
				out.append({"id": String(p["id"]), "country": id, "pos": p["pos"]})
	return out


# (polish1, item 126) How many borders lie between two countries by their crossings (0 = the same, -1 = no way there).
static func hops(from: String, to: String) -> int:
	var seen := {from: 0}
	var queue: Array = [from]
	while not queue.is_empty():
		var at := String(queue.pop_front())
		if at == to:
			return int(seen[at])
		for c: Dictionary in load_country(at).get("crossings", []):
			var next := String(c["to"])
			if not seen.has(next):
				seen[next] = int(seen[at]) + 1
				queue.append(next)
	return -1


static func country_name(id: String, old_world: Dictionary) -> String:
	for region: Dictionary in old_world.get("regions", []):
		if String(region["id"]) == id:
			return String(region.get("name", id))
	return id.replace("_", " ").capitalize()


static func build(country: Dictionary, old_world: Dictionary) -> Dictionary:
	var id := String(country["id"])
	var band := String(country.get("levels", "1-50")).split("-")
	var level := [int(band[0]), int(band[band.size() - 1])]
	var regions: Array = []
	for template: Dictionary in old_world["regions"]:
		var look := template.duplicate(true)
		look["level"] = level
		regions.append(look)
	var own: Dictionary = {}  # (polish1 F3) the hand-placed places, roads, areas and lake names
	if FileAccess.file_exists(PLACES + id + ".json"):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PLACES + id + ".json"))
		own = parsed if parsed is Dictionary else {}
	var moved: Dictionary = own.get("crossings_at", {})  # (polish1) a landing moved by hand ({crossing id: [x, z]}): only where it stands, the land keeps its wall cut
	var places: Array = []
	for c: Dictionary in country.get("crossings", []):
		var to := String(c["to"])
		var harder := int(String(load_country(to).get("levels", "0")).split("-")[0]) > int(band[0])  # "hard country" only on the way into the harder one
		var way := {"ferry": "Ferry to %s", "voyage": "Ship to %s"}.get(String(c["kind"]), "To %s") as String
		places.append({"id": String(c["id"]), "region": id, "pos": moved.get(String(c["id"]), c["pos"]), "kind": "crossing", "flat": CROSSING_FLAT, "reach": CROSSING_REACH, "layout": "crossing_" + String(c["kind"]), "yard": "g_dirt",
			"name": way % country_name(to, old_world), "to": to, "crossing": String(c["kind"]), "hard": bool(c.get("hard", false)) and harder})
	var spawn: Array = country["spawn"]
	var exit := [float(spawn[0]) + EXIT_FROM_SPAWN.x, float(spawn[1]) + EXIT_FROM_SPAWN.y]
	# level ground where the party first stands and the painting home hangs, easing into the land over HEART_REACH m
	places.append({"id": id + "_heart", "region": id, "pos": spawn, "kind": "landing", "flat": HEART_FLAT, "reach": HEART_REACH, "yard": "g_dirt", "name": ""})
	# where the country is easiest: the way in from the easiest neighbour (its levels rise from there), else the spawn
	var low_at: Array = spawn
	var easiest := int(band[0])
	for c: Dictionary in country.get("crossings", []):
		var next := load_country(String(c["to"]))
		var from := int(String(next.get("levels", "99")).split("-")[0])
		if from < easiest:
			easiest = from
			low_at = moved.get(String(c["id"]), c["pos"])
	for p: Dictionary in own.get("places", []):
		var placed := p.duplicate(true)
		placed["region"] = id
		places.append(placed)
	var areas: Array = []
	for a: Dictionary in own.get("areas", []):
		var area := a.duplicate(true)
		area["region"] = id
		areas.append(area)
	var world := {
		"version": int(old_world.get("version", 1)), "country": id, "country_name": country_name(id, old_world),
		"size": float(country["size"]), "seed": int(country.get("seed", 1)), "chunk": int(country.get("chunk", 50)), "sea_level": float(country.get("sea_level", 0.0)),
		"blend": float(old_world.get("blend", 60.0)), "spawn": spawn, "low_at": low_at, "exit_painting": exit,
		"levels": String(country.get("levels", "1-50")), "haze": float(country.get("haze", HAZE)), "grid": float(country.get("grid", 16.0)), "shape": country["shape"], "crossings": country.get("crossings", []),
		"regions": regions, "places": places, "npcs": (own.get("npcs", []) as Array).duplicate(true), "lakes": [], "roads": own.get("roads", []), "areas": areas, "patches": [], "lake_names": own.get("lakes", {}),
		"story_props": own.get("story_props", []),
		"repaint": own.get("repaint", {}),  # (polish1 F3) the Hollow Crown: {"after": quest, "look": keys laid over this country's own look once that quest is done}  # (polish1 F4) props the story brings and takes away (game/fantasy_places.gd add_story_props)
		"name": old_world.get("name", "Aurelind"), "first_hint": old_world.get("first_hint", ""), "guard_folk": old_world.get("guard_folk", {}), "traveller_folk": old_world.get("traveller_folk", {}),
	}
	return world

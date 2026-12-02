# Purpose: developer check of the fantasy world's data and pure rules, no graphics: every id that one file mentions
# exists in the file that defines it, the spell rules resolve the director's examples and every secret, the whole
# quest line can be played to its end in order (simulated), the level curve against the quest rewards, and what the
# terrain looks like in numbers. Writes tools/fantasy_check.log. Run scene tools/fantasy_check.tscn.
# It also lists every text the writers' files are missing, checks the fishing waters, the boss moves and that every
# model a layout names exists, and lays out every place once to count what stands there. Round 4: every town gate
# can be walked through, walls have no other holes, nothing blocks the way into a room.
# Dependencies: core/fantasy_data.gd (rules + writers' text), spell_book.gd, skill_levels.gd, fantasy_bag.gd,
# quest_log.gd, fantasy_terrain.gd, fantasy_layout.gd.
extends Node

const SpellBook = preload("res://core/spell_book.gd")
const CombatRules = preload("res://core/combat_rules.gd")
const GroundRules = preload("res://core/ground_rules.gd")
const SquadRules = preload("res://core/squad_rules.gd")
const SafePlaces = preload("res://core/safe_places.gd")
const SkillLevels = preload("res://core/skill_levels.gd")
const FantasyBag = preload("res://core/fantasy_bag.gd")
const QuestLog = preload("res://core/quest_log.gd")
const FantasyTerrain = preload("res://core/fantasy_terrain.gd")
const FantasyLayout = preload("res://core/fantasy_layout.gd")
const FantasyData = preload("res://core/fantasy_data.gd")
const FantasyInteriors = preload("res://core/fantasy_interiors.gd")

var _lines := PackedStringArray()
var _problems := 0


func _ready() -> void:
	var all := FantasyData.load_all()
	var spells: Dictionary = all["spells"]
	var skilling: Dictionary = all["skilling"]
	var gear: Dictionary = all["gear"]
	var quests: Dictionary = all["quests"]
	var world: Dictionary = all["world"]
	var enemies: Dictionary = all["enemies"]["enemies"]
	for missing: String in all["problems"]:
		_need(false, "writing: " + missing)
	_lines.append("writers' files: %d sections read" % _count_sections(all["text"]))
	_check_round_two(all)
	var items: Dictionary = gear["items"]
	# --- references between files ---
	for id: String in skilling["nodes"]:
		var node: Dictionary = skilling["nodes"][id]
		_need(items.has(String(node["gives"])) or enemies.has(String(node.get("animal", ""))) or node.has("finds"), "node %s gives unknown item %s" % [id, node["gives"]])
		for find: String in node.get("finds", {}):  # a dig's relics (Archaeology)
			_need(items.has(find), "node %s finds unknown item %s" % [id, find])
		_need((skilling["skills"] as Dictionary).has(String(node["skill"])), "node %s uses unknown skill" % id)
	for recipe: Dictionary in skilling["recipes"]:
		for id: String in (recipe["in"] as Dictionary).keys() + (recipe["out"] as Dictionary).keys():
			_need(items.has(id), "recipe %s uses unknown item %s" % [recipe["id"], id])
	for log_id: String in skilling["fire"]["xp_per_log"]:
		_need(items.has(log_id), "fire uses unknown log %s" % log_id)
	for id: String in enemies:
		for drop: String in enemies[id]["drops"]:
			_need(items.has(drop), "enemy %s drops unknown item %s" % [id, drop])
	var place_ids := {}
	for p: Dictionary in world["places"]:
		place_ids[String(p["id"])] = true
		if p.has("boss"):
			_need(enemies.has(String(p["boss"])), "place %s has unknown boss" % p["id"])
	var npc_ids := {}
	for npc: Dictionary in world["npcs"]:
		npc_ids[String(npc["id"])] = true
		_need(place_ids.has(String(npc["place"])), "npc %s stands at unknown place" % npc["id"])
	for region: Dictionary in world["regions"]:
		for id: String in region["enemies"]:
			_need(enemies.has(id), "region %s lists unknown enemy %s" % [region["id"], id])
		for id: String in region["nodes"]:
			_need((skilling["nodes"] as Dictionary).has(id), "region %s lists unknown node %s" % [region["id"], id])
	var book := SpellBook.new(spells)
	for problem in book.problems():
		_need(false, problem)
	var area_terrain := FantasyTerrain.new(world)  # (polish1 item 129) for the named areas
	for quest: Dictionary in quests["quests"]:
		_need(npc_ids.has(String(quest["giver"])), "quest %s has unknown giver" % quest["id"])
		for s: Dictionary in quest["steps"]:
			match String(s["type"]):
				"talk": _need(npc_ids.has(String(s["npc"])), "quest %s talks to unknown npc" % quest["id"])
				"kill":
					_need(enemies.has(String(s["enemy"])), "quest %s kills unknown enemy %s" % [quest["id"], s["enemy"]])
					if s.has("area"):  # (polish1 item 129) a named area that exists, lies in the region that has the enemy, and is not empty
						var area: Dictionary = area_terrain.area_by_id(String(s["area"]))
						_need(not area.is_empty(), "quest %s kills in unknown area %s" % [quest["id"], s["area"]])
						if not area.is_empty():
							_need(String(area["name"]) != "", "area %s has no name in the writing files" % s["area"])
							_need(area_terrain.areas_at(float(area.get("cx", area["x"])), float(area.get("cz", area["z"])) + float(area["inner"]) * 1.5).has(String(s["area"])) or not (area["road"] as PackedVector2Array).is_empty(), "area %s does not hold its own middle" % s["area"])
							var reg: Dictionary = area_terrain.region_at(float(area["x"]), float(area["z"]))
							_need((reg["enemies"] as Array).has(String(s["enemy"])), "area %s lies in %s, where %s does not live" % [s["area"], reg["id"], s["enemy"]])
				"have": _need(items.has(String(s["item"])), "quest %s wants unknown item %s" % [quest["id"], s["item"]])
				"pay": _need(int(s.get("gil", 0)) > 0, "quest %s sells for nothing" % quest["id"])
				"reach": _need(place_ids.has(String(s["place"])), "quest %s reaches unknown place" % quest["id"])
				"skill": _need((skilling["skills"] as Dictionary).has(String(s["skill"])), "quest %s wants unknown skill" % quest["id"])
				"cast":
					if s.has("secret"):
						_need(not book.secret_for(_secret_sequence(spells, String(s["secret"]))).is_empty(), "quest %s casts unknown secret" % quest["id"])
					elif s.has("substance"):
						_need((spells["substances"] as Dictionary).has(String(s["substance"])), "quest %s casts unknown substance" % quest["id"])
		var rewards: Dictionary = quest["rewards"]
		for id: String in rewards.get("items", {}):
			_need(items.has(id), "quest %s rewards unknown item %s" % [quest["id"], id])
		if rewards.has("secret"):
			_need(_secret_sequence(spells, String(rewards["secret"])) != "", "quest %s teaches unknown secret" % quest["id"])
	_lines.append("data problems: %d" % _problems)
	# --- spells: the director's examples and the secrets ---
	for sequence: String in ["W", "WWW", "WFA", "FWA", "AFW", "EEF", "AAAAA", "WFEA", "AWAAWAWWA"]:
		var spell := book.resolve(sequence)
		_lines.append("spell %-10s -> %-18s %-7s dmg %.0f heal %.0f mana %.0f %s" % [sequence, spell["name"], spell["kind"], spell["damage"], spell["heal"], spell["mana"], "(secret)" if String(spell["secret"]) != "" else ""])
	var names := {}
	for a: String in ["W", "F", "E", "A"]:
		for b: String in ["", "W", "F", "E", "A"]:
			for c: String in ["", "W", "F", "E", "A"]:
				for d: String in ["", "W", "F", "E", "A"]:
					names[String(book.resolve(a + b + c + d)["name"])] = true
	_lines.append("different spell names from up to 4 elements: %d; secrets: %d" % [names.size(), (spells["secrets"] as Array).size()])
	# --- quests: play the whole line in order ---
	var out_log := QuestLog.new(quests)
	var skills := SkillLevels.new(skilling)
	var total_xp := 0
	var finished := 0
	var guard := 0
	while guard < 200:
		guard += 1
		var started := false
		for id in out_log.ids():
			if out_log.can_start(id):
				out_log.start(id)
				started = true
		for id: String in out_log.active.keys():
			var steps_left := 50
			while out_log.active.has(id) and steps_left > 0:
				steps_left -= 1
				var s := out_log.step(id)
				var changes: Array = []
				match String(s["type"]):
					"have": changes = out_log.check({String(s["item"]): int(s["count"])}, {})
					"pay": changes = out_log.check({"gil": int(s["gil"])}, {})
					"skill": changes = out_log.check({}, {String(s["skill"]): int(s["level"])})
					"kill":
						for _n in int(s["count"]):
							total_xp += int(enemies[String(s["enemy"])]["xp"])
							changes = out_log.note({"type": "kill", "enemy": s["enemy"], "areas": [String(s.get("area", ""))]})
						if s.has("area"):  # (polish1 item 129) a kill elsewhere does not count
							_need(out_log.note({"type": "kill", "enemy": s["enemy"], "areas": []}).is_empty() or not out_log.active.has(id), "quest %s counted a kill outside %s" % [id, s["area"]])
					"cast":
						for _n in int(s["count"]):
							changes = out_log.note({"type": "cast", "sequence": s.get("sequence", ""), "substance": s.get("substance", ""), "secret": s.get("secret", "")})
					"talk": changes = out_log.note({"type": "talk", "npc": s["npc"]})
					"reach": changes = out_log.note({"type": "reach", "place": s["place"]})
					"fire": changes = out_log.note({"type": "fire"})
					"make": changes = out_log.note({"type": "make", "item": s["item"], "count": int(s["count"])})
				for change: Dictionary in changes:
					if bool(change["finished"]):
						finished += 1
						total_xp += int((change["rewards"] as Dictionary).get("xp", 0))
						if (change["rewards"] as Dictionary).has("pigment") or int(out_log.quest(String(change["quest"]))["chapter"]) == 8:
							skills.xp["magic"] = total_xp
							_lines.append("after %s (%s): Magic xp %d = level %d, advised %d, slots from story %d" % [change["quest"], out_log.quest(String(change["quest"]))["name"], total_xp, skills.level("magic"), int(out_log.quest(String(change["quest"])).get("level", 0)), out_log.pigments()])
		if not started and out_log.active.is_empty():
			break
	_lines.append("quests finished %d of %d; guns unlocked %s; secrets taught %d; chapter now %d" % [finished, out_log.ids().size(), str(out_log.guns_unlocked()), out_log.secrets().size(), out_log.chapter()])
	var saved: Variant = JSON.parse_string(JSON.stringify(out_log.to_dict()))
	var again := QuestLog.new(quests)
	again.from_dict(saved)
	_lines.append("quest log survives a save: %s; edited save (last quest only) keeps %d quests" % [str(again.done.size() == out_log.done.size()), _edited_keeps(quests)])
	# --- skills and bag ---
	_lines.append("xp for level 2 / 10 / 25 / 50: %d / %d / %d / %d" % [skills.xp_for(2), skills.xp_for(10), skills.xp_for(25), skills.xp_for(50)])
	var bag := FantasyBag.new(gear)
	bag.add("oak_staff")
	bag.add("iron_axe")
	_lines.append("bag: starts with %s; better staff and axe equip themselves: %s, axe tier %d" % [str(bag.to_dict()["items"]), bag.equipped["staff"], bag.tool_tier("axe")])
	# --- terrain ---
	var terrain := FantasyTerrain.new(world)
	for region: Dictionary in world["regions"]:
		var lo := INF
		var hi := -INF
		for i in 200:
			var a := float(i) * 2.399
			var r := float(region["radius"]) * sqrt(float(i) / 200.0)
			var h := terrain.height(float(region["center"][0]) + cos(a) * r, float(region["center"][1]) + sin(a) * r)
			lo = minf(lo, h)
			hi = maxf(hi, h)
		_lines.append("terrain %-13s height %.1f .. %.1f m, level at heart %d" % [region["id"], lo, hi, terrain.level_at(float(region["center"][0]), float(region["center"][1]))])
	_check_walkable(terrain, world)
	for region: Dictionary in world["regions"]:  # every region has solid clutter, and every piece of it is a real model
		_need(not (region.get("clutter", {}) as Dictionary).is_empty(), "region %s has no clutter" % region["id"])
		for id: String in region.get("clutter", {}):
			_need(all["props"].has(id) and ResourceLoader.exists("res://assets/models/fantasy/%s.gltf" % id), "clutter %s of %s has no model or no size" % [id, region["id"]])
	var spawn: Array = world["spawn"]
	_lines.append("spawn height %.1f m in %s; corner of the map %.1f m (sea level %.1f)" % [terrain.height(float(spawn[0]), float(spawn[1])), terrain.region_at(float(spawn[0]), float(spawn[1]))["id"], terrain.height(990, 990), terrain.sea])
	_lines.append("FANTASY_CHECK_DONE problems=%d" % _problems)
	var f := FileAccess.open("res://tools/fantasy_check.log", FileAccess.WRITE)
	f.store_string("\n".join(_lines))
	f.close()
	print("\n".join(_lines))
	get_tree().quit()


func _edited_keeps(quests: Dictionary) -> int:
	var out_log := QuestLog.new(quests)
	out_log.from_dict({"done": ["m34"], "active": {}})
	return out_log.done.size()


func _secret_sequence(spells: Dictionary, id: String) -> String:
	for secret: Dictionary in spells["secrets"]:
		if String(secret["id"]) == id:
			return String(secret["sequence"])
	return ""


func _need(ok: bool, what: String) -> void:
	if not ok:
		_problems += 1
		_lines.append("PROBLEM: " + what)


func _count_sections(text: Dictionary) -> int:
	var n := 0
	for kind: String in text:
		n += (text[kind] as Dictionary).size()
	return n


# The combat tools: the numbers are all there and the rules do what the data file says.
func _check_combat(combat: Dictionary) -> void:
	for part: String in ["dodge", "ward", "weakness", "strike", "words"]:
		_need(combat.has(part), "combat.json has no %s" % part)
	var ward: Dictionary = combat["ward"]
	var late := CombatRules.ward(ward, 20.0, 5.0, true, 100.0)
	_need(is_equal_approx(float(late["taken"]), 20.0 * (1.0 - float(ward["block"]))) and is_equal_approx(float(late["mana"]), 20.0 * float(ward["block"]) * float(ward["mana_per_damage"])), "a held ward does not block what the data says")
	var timed := CombatRules.ward(ward, 20.0, 0.0, true, 0.0)
	_need(bool(timed["perfect"]) and float(timed["taken"]) == 0.0 and float(timed["mana"]) == 0.0, "a just-in-time ward is not free and whole")
	_need(float(CombatRules.ward(ward, 20.0, 5.0, false, 100.0)["taken"]) == 20.0, "a ward stops a hit from behind")
	_need(float(CombatRules.ward(ward, 20.0, 5.0, true, 0.0)["taken"]) == 20.0, "a ward with no mana still blocks")
	_need(CombatRules.in_front(Vector2(0, -1), Vector2(0.2, -1), float(ward["arc_deg"])) and not CombatRules.in_front(Vector2(0, -1), Vector2(0, 1), float(ward["arc_deg"])), "the ward's arc is wrong")
	var weakness: Dictionary = combat["weakness"]
	_need(String(CombatRules.elements(weakness, "FW", "F", "W")["kind"]) == "weak", "a weak element in the mix does not count")
	_need(String(CombatRules.elements(weakness, "W", "F", "W")["kind"]) == "strong" and String(CombatRules.elements(weakness, "E", "F", "W")["kind"]) == "", "strong / plain elements are judged wrong")
	for key: String in ["weak", "strong", "perfect"]:
		_need(String(combat["words"].get(key, "")) != "", "no combat word for %s" % key)


# What spells leave on the ground: the rules agree with the data file, and plain spells leave what one expects.
func _check_ground(ground: Dictionary, spells: Dictionary) -> void:
	for part: String in ["spikes", "fire", "water", "shock"]:
		_need(ground.has(part), "ground.json has no %s" % part)
	var water: Dictionary = ground["water"]
	_need(is_equal_approx(GroundRules.pooled(water, 3.0, 4.0), 5.0), "two puddles do not add their areas")
	_need(GroundRules.pooled(water, 50.0, 50.0) == float(water["max_radius"]), "a flood grows past its cap")
	_need(GroundRules.boiled(water, 3.0, 5.0) == 0.0 and GroundRules.boiled(water, 5.0, 3.0) == 4.0, "fire boils a puddle wrongly")
	_need(GroundRules.flooded(water, float(water["flood_radius"])) and not GroundRules.flooded(water, float(water["min_radius"])), "flood size is judged wrong")
	var book := SpellBook.new(spells)
	var expect := {"E": ["spikes"], "EF": ["fire"], "W": ["water"], "FW": [], "AF": ["shock"], "A": []}
	for sequence: String in expect:
		var left := GroundRules.leaves(ground, book.resolve(sequence))
		_need(Array(left) == expect[sequence], "spell %s leaves %s on the ground, expected %s" % [sequence, str(left), str(expect[sequence])])
	var leaving := 0
	for secret: Dictionary in spells["secrets"]:
		if not GroundRules.leaves(ground, book.resolve(String(secret["sequence"]))).is_empty():
			leaving += 1
	print("ground: %d of %d secret spells leave something on the ground" % [leaving, (spells["secrets"] as Array).size()])


# True when some creature bursts into this one (it is the other's special attack, and needs none itself).
func _split_from(enemies: Dictionary, id: String) -> bool:
	for other: String in enemies:
		if String((enemies[other].get("splits", {}) as Dictionary).get("into", "")) == id:
			return true
	return false


# The sculpted land can still be walked: on a 5 m grid, starting at the spawn and never stepping onto water or up or
# down anything steeper than a player can walk (45 degrees), every place is reached and little dry land is cut off.
# Also says how much of each region is cliff.
func _check_walkable(terrain: FantasyTerrain, world: Dictionary) -> void:
	var cell := 10.0  # 5.0 until the world grew to 6 km (round 5): the same test took nine times as long
	var side := int(terrain.size / cell)
	var half := terrain.size * 0.5
	var started := Time.get_ticks_msec()
	var heights := PackedFloat32Array()
	heights.resize(side * side)
	for gz in side:
		for gx in side:
			heights[gz * side + gx] = terrain.height(-half + (float(gx) + 0.5) * cell, -half + (float(gz) + 0.5) * cell)
	var took := Time.get_ticks_msec() - started
	_lines.append("terrain: %d height samples in %d ms (%.1f microseconds each)" % [side * side, took, float(took) * 1000.0 / float(side * side)])
	var seen := PackedByteArray()
	seen.resize(side * side)
	var spawn: Array = world["spawn"]
	var first := int((float(spawn[1]) + half) / cell) * side + int((float(spawn[0]) + half) / cell)
	var open := PackedInt32Array([first])
	seen[first] = 1
	while not open.is_empty():
		var at := open[open.size() - 1]
		open.remove_at(open.size() - 1)
		var gx := at % side
		for next: int in [at - 1 if gx > 0 else -1, at + 1 if gx < side - 1 else -1, at - side, at + side]:
			if next < 0 or next >= side * side or seen[next] == 1:
				continue
			if heights[next] < terrain.sea - 0.3 or absf(heights[next] - heights[at]) > cell:
				continue
			seen[next] = 1
			open.append(next)
	for p: Dictionary in world["places"]:
		var i := int((float(p["pos"][1]) + half) / cell) * side + int((float(p["pos"][0]) + half) / cell)
		_need(seen[i] == 1, "terrain: %s cannot be walked to from the spawn" % p["id"])
	var dry := PackedInt32Array()
	var reached := PackedInt32Array()
	var cliff := PackedInt32Array()
	dry.resize(terrain.regions.size())
	reached.resize(terrain.regions.size())
	cliff.resize(terrain.regions.size())
	for gz in range(1, side - 1, 2):
		for gx in range(1, side - 1, 2):
			var i := gz * side + gx
			if heights[i] < terrain.sea - 0.3:
				continue
			var region := terrain.region_index(-half + (float(gx) + 0.5) * cell, -half + (float(gz) + 0.5) * cell)
			dry[region] += 1
			reached[region] += int(seen[i])
			if maxf(maxf(absf(heights[i - 1] - heights[i]), absf(heights[i + 1] - heights[i])), maxf(absf(heights[i - side] - heights[i]), absf(heights[i + side] - heights[i]))) > cell:
				cliff[region] += 1
	for r in terrain.regions.size():
		var share := float(reached[r]) / maxf(float(dry[r]), 1.0)
		_lines.append("terrain %-13s %2.0f %% cliff, %3.0f %% of its dry land can be walked to" % [terrain.regions[r]["id"], 100.0 * float(cliff[r]) / maxf(float(dry[r]), 1.0), 100.0 * share])
		_need(share > 0.8, "terrain: only %.0f %% of %s can be walked to" % [100.0 * share, terrain.regions[r]["id"]])


# Squad rules: a mixed pack round one target is planned the way data/fantasy/squad.json says.
func _check_squad(squad: Dictionary, enemies: Dictionary) -> void:
	for id: String in enemies:
		if not bool(enemies[id].get("boss", false)) and not enemies[id].has("temper"):  # wild animals have no squad
			_need(String(enemies[id].get("role", "")) in ["front", "flank", "swarm", "ranged", "air"], "enemy %s has no squad role" % id)
	var target := SquadRules.Target.new()
	var pack: Array = []
	var roles := ["front", "flank", "flank", "swarm", "swarm", "ranged", "ranged"]
	for i in roles.size():
		var m := SquadRules.Member.new()
		m.role = roles[i]
		m.pos = Vector2(float(i) - 3.0, 20.0)  # all coming from the south, side by side
		m.reach = 2.0
		m.prefer = 12.0 if roles[i] == "ranged" else 0.0
		m.weak = "F"
		m.strong = "W"
		pack.append(m)
	var base := Vector2(0, 1).angle()
	SquadRules.plan(squad, pack, target, base, [], 0.0)
	var striking := 0
	for m: SquadRules.Member in pack:
		if m.role != "ranged" and m.attack:
			striking += 1
	_need(striking == int(squad["engaged_melee"]), "squad: %d melee creatures strike at once, the data says %d" % [striking, int(squad["engaged_melee"])])
	_need((pack[0] as SquadRules.Member).mode == "press", "squad: the front creature waits")
	_need(is_equal_approx((pack[5] as SquadRules.Member).goal.length(), 12.0) and (pack[5] as SquadRules.Member).mode == "shoot", "squad: a shooter does not keep its distance")
	var flank_a: Vector2 = (pack[1] as SquadRules.Member).goal
	var flank_b: Vector2 = (pack[2] as SquadRules.Member).goal
	_need(flank_a.x * flank_b.x < 0.0 and flank_a.y < 0.5 and flank_b.y < 0.5, "squad: the two flankers do not take opposite sides (%s, %s)" % [str(flank_a), str(flank_b)])
	target.busy = true
	SquadRules.plan(squad, pack, target, base, [], 0.0)
	striking = 0
	for m: SquadRules.Member in pack:
		if m.role != "ranged" and m.attack:
			striking += 1
	_need(striking == mini(int(squad["engaged_melee_low"]), 5), "squad: a busy target is not rushed")
	target.busy = false
	target.letters = "F"  # everybody here fears fire
	SquadRules.plan(squad, pack, target, base, [], 0.0)
	_need(not (pack[1] as SquadRules.Member).attack and (pack[1] as SquadRules.Member).goal.length() > float(squad["circle_range"]) + 1.0, "squad: a creature does not shy from the element it is weak to")
	_need((pack[0] as SquadRules.Member).attack, "squad: the front gives way to fear")
	var afraid: Array = [pack[1], pack[2]]  # two flankers alone, both afraid: they still come, or the player could hold them off for ever
	SquadRules.plan(squad, afraid, target, base, [], 0.0)
	_need((pack[1] as SquadRules.Member).attack or (pack[2] as SquadRules.Member).attack, "squad: a pack that fears the element stops fighting altogether")
	target.letters = ""
	var fire := Vector3((pack[0] as SquadRules.Member).goal.x, (pack[0] as SquadRules.Member).goal.y, 3.0)
	SquadRules.plan(squad, pack, target, base, [fire], 0.0)
	_need((pack[0] as SquadRules.Member).goal.distance_to(Vector2(fire.x, fire.y)) >= 3.0, "squad: a creature is sent to stand in fire")


# Fishing waters, boss moves, tribes, layouts.
func _check_round_two(all: Dictionary) -> void:
	var world: Dictionary = all["world"]
	var nodes: Dictionary = all["skilling"]["nodes"]
	var enemies: Dictionary = all["enemies"]["enemies"]
	for region: Dictionary in world["regions"]:
		for water: String in ["fresh", "salt"]:
			var id := String(region["fish"].get(water, ""))
			if id != "":
				_need(nodes.has(id), "region %s fishes unknown node %s" % [region["id"], id])
				_need(not nodes.has(id) or String(nodes[id].get("water", "")) in [water, "lava"], "region %s: %s is not a %s water spot" % [region["id"], id, water])
	var kinds := ["slam", "charge", "summon", "zones", "volley", "pull", "rain", "beam", "blink", "leap", "hook", "fan", "crawler", "guard", "step", "cry"]
	var bosses := 0
	for id: String in enemies:
		var moves: Array = enemies[id].get("moves", [])
		if bool(enemies[id].get("boss", false)):
			bosses += 1
			_need(moves.size() >= 2, "boss %s has fewer than two special attacks" % id)
		for move: Dictionary in moves:
			_need(String(move["kind"]) in kinds, "%s: unknown move kind %s" % [id, move["kind"]])
			_need(String(move["kind"]) != "summon" or enemies.has(String(move.get("enemy", ""))), "%s summons an unknown creature" % id)
		if not bool(enemies[id].get("boss", false)) and not enemies[id].has("temper"):  # wild animals have no special attack
			_need(moves.size() == 1 or enemies[id].has("splits") or enemies.has(id) and _split_from(enemies, id), "creature %s has no attack of its own" % id)
		_need(not enemies[id].has("splits") or enemies.has(String(enemies[id]["splits"]["into"])), "%s splits into an unknown creature" % id)
		_need(String(enemies[id].get("walks", "")) in ["land", "swim", "fly"], "enemy %s has no way of moving" % id)
		var weak := String(enemies[id].get("weak", ""))
		var strong := String(enemies[id].get("strong", ""))
		_need(all["spells"]["elements"].has(weak) and all["spells"]["elements"].has(strong) and weak != strong, "enemy %s needs a weak and a different strong element" % id)
	_check_combat(all["combat"])
	_check_ground(all["ground"], all["spells"])
	_check_squad(all["squad"], enemies)
	_check_safe(all["squad"]["safe"], all["world"])
	var tribes: Dictionary = all["enemies"]["tribes"]
	for banner: String in tribes["camps"]:
		_need(enemies.has(banner + "_warrior"), "tribe %s has no warrior" % banner)
	var terrain := FantasyTerrain.new(world)
	var layout := FantasyLayout.new(terrain, all["layouts"], all["props"], nodes)
	layout.interiors = FantasyInteriors.new(all["interiors"], all["props"])  # before anything is laid out: walk-in houses get their furniture
	var props: Dictionary = all["props"]
	var total := 0
	for place: Dictionary in world["places"]:
		var items := layout.place_items(place)
		total += items.size()
		for item: Dictionary in items:
			_need(props.has(String(item["model"])), "place %s uses a model without a size: %s" % [place["id"], item["model"]])
			_need(FileAccess.file_exists("res://assets/models/fantasy/%s.gltf" % item["model"]), "missing model file %s" % item["model"])
		_lines.append("  %-16s %-13s %3d things" % [place["id"], place["kind"], items.size()])
	# interiors: every room's furniture is a model, every loot table gives known items, the main story has its walk-in houses
	var inside: Dictionary = all["interiors"]
	var items: Dictionary = all["gear"]["items"]
	for kind: String in inside["rooms"]:
		for piece: Dictionary in inside["rooms"][kind]["items"]:
			_need(props.has(String(piece["model"])), "room %s uses unknown model %s" % [kind, piece["model"]])
			_need(not piece.has("loot") or (inside["loot"] as Dictionary).has(piece["loot"]), "room %s uses unknown loot table %s" % [kind, piece.get("loot", "")])
	for table: String in inside["loot"]:
		for id: String in inside["loot"][table]["items"]:
			_need(items.has(id), "loot table %s gives unknown item %s" % [table, id])
	for start: String in inside["buildings"]:
		for kind: String in inside["buildings"][start]:
			_need((inside["rooms"] as Dictionary).has(kind), "building %s is an unknown kind of room %s" % [start, kind])
	var rules: FantasyInteriors = layout.interiors
	var doors := 0
	var walk_ins := 0
	var chests := 0
	for place: Dictionary in world["places"]:
		var own := 0
		for item: Dictionary in layout.place_items(place):
			if rules.walk_in(String(item["model"])):
				own += 1
			elif not bool(item.get("inside", false)) and rules.kind_of(String(item["model"]), float(item["x"]), float(item["z"])) != "":
				doors += 1
			if String(item.get("loot", "")) != "":
				chests += 1
		walk_ins += own
		var story := false
		for npc: Dictionary in world["npcs"]:
			if bool(npc.get("indoors", false)) and String(npc["place"]) == String(place["id"]):
				story = true
		_need(not story or own == 1, "place %s needs exactly one walk-in house for its main-story people (has %d)" % [place["id"], own])
	_lines.append("interiors: %d walk-in houses with %d containers, %d buildings with a door to a room, %d kinds of room, %d loot tables" % [walk_ins, chests, doors, (inside["rooms"] as Dictionary).size(), (inside["loot"] as Dictionary).size()])
	var spots := {"fresh": 0, "salt": 0, "lava": 0}
	var sites := 0
	var site_reach := int(float(world["size"]) * 0.5 / float(all["layouts"]["site_cell"]))  # the whole map, whatever its size
	for cz in range(-site_reach, site_reach + 1):
		for cx in range(-site_reach, site_reach + 1):
			if not layout.site(Vector2i(cx, cz)).is_empty():
				sites += 1
	var chunk_reach := int(float(world["size"]) * 0.5 / float(world["chunk"]))
	for kz in range(-chunk_reach, chunk_reach + 1):
		for kx in range(-chunk_reach, chunk_reach + 1):
			for entry: Array in layout.nodes(Vector2i(kx, kz)):
				var water := String(nodes[String(entry[1])].get("water", ""))
				if water != "":
					spots[water] = int(spots[water]) + 1
	_lines.append("layout: %d things in %d places, %d roadside sites, fishing spots %s, %d bosses with special attacks" % [total, (world["places"] as Array).size(), sites, str(spots), bosses])
	_need(int(spots["fresh"]) > 0 and int(spots["salt"]) > 0, "no fishing spots were placed on fresh or salt water")
	_check_ways(all, layout)
	_check_outfits(world)
	var left_out := (load("res://tools/export_cover.gd") as GDScript).call("missing") as PackedStringArray  # what a release would lack
	for line in left_out:
		_need(false, line)
	_lines.append("export: %d data files would be missing from a release" % left_out.size())
	# every fantasy sound can be found (and muted) on the Sounds page of the settings
	var listed := {}
	for group: Dictionary in (JSON.parse_string(FileAccess.get_file_as_string("res://data/sound_list.json")) as Dictionary)["groups"]:
		for sound: Dictionary in group["sounds"]:
			listed[String(sound["id"])] = true
	for id: String in all["sounds"]["sounds"]:
		_need(listed.has(id), "sound %s is missing from data/sound_list.json" % id)
	_need(listed.has("ambience_town") and FileAccess.file_exists("res://assets/audio/fantasy/%s.wav" % all["sounds"]["town"]["file"]), "the town ambience has no file or no line on the Sounds page")
	for id: String in all["sounds"]["ambience"]:
		_need(listed.has("ambience_" + id), "ambience %s is missing from data/sound_list.json" % id)
	# the gun side's sounds: each has its file and its line on the Sounds page; every gun and enemy names one that exists
	var game_sounds: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://data/sounds.json")) as Dictionary)["sounds"]
	for id: String in game_sounds:
		_need(listed.has(id), "sound %s is missing from data/sound_list.json" % id)
		_need(ResourceLoader.exists("res://assets/audio/game/%s.wav" % id), "sound %s has no file in assets/audio/game" % id)
	for id: String in ["dry_fire", "explosion", "atk_windup"]:
		_need(game_sounds.has(id), "data/sounds.json has no %s (named in code)" % id)
	var guns: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://data/weapons.json")) as Dictionary)["weapons"]
	for id: String in guns:
		_need(game_sounds.has(String(guns[id].get("sound", ""))) and game_sounds.has(String(guns[id].get("reload_sound", ""))), "weapon %s has no shot or reload sound" % id)
	var arena: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://data/enemies.json")) as Dictionary)["enemies"]
	for id: String in arena:
		_need(game_sounds.has(String(arena[id].get("attack_sound", ""))), "enemy %s has no attack sound" % id)
	for id: String in enemies:
		_need(game_sounds.has(String(enemies[id].get("attack_sound", ""))), "creature %s has no attack sound" % id)


# Round 4, item 28: every rigged outfit's pieces exist for both bodies, and every person of the world has clothes.
# Safe places (core/safe_places.gd): creatures are turned back at every town, village and the farm.
func _check_safe(rule: Dictionary, world: Dictionary) -> void:
	var safe := SafePlaces.new()
	safe.setup(world["places"], rule)
	var spawn := Vector2(float(world["spawn"][0]), float(world["spawn"][1]))
	_need(safe.place_at(spawn) >= 0, "the starting point is not inside a safe place")
	var reach := float(rule["margin"]) + float(rule["retreat"])
	var kinds: Array = rule["kinds"]
	var safe_count := 0
	for place: Dictionary in world["places"]:
		var middle := Vector2(float(place["pos"][0]), float(place["pos"][1]))
		var edge := float(place["flat"])
		if not kinds.has(String(place["kind"])):
			_need(safe.place_at(middle) < 0 or String(place["kind"]) != "arena", "arena %s lies inside a safe place: its boss could not fight" % place["id"])
			continue
		safe_count += 1
		var inside := safe.turn_back(middle + Vector2(3, 0), middle)
		_need(is_equal_approx(inside.distance_to(middle), edge + reach), "%s: a creature inside is not sent out to the retreat ring" % place["id"])
		var chasing := safe.turn_back(middle + Vector2(edge + float(rule["margin"]) + 4.0, 0), middle)
		_need(is_equal_approx(chasing.distance_to(middle), edge + reach), "%s: a creature chasing somebody inside does not back off" % place["id"])
		var resting := middle + Vector2(0, edge + reach + 2.0)
		_need(safe.turn_back(resting, middle) == resting, "%s: a creature that has backed off does not stand still" % place["id"])
	_need(not safe.turn_back(Vector2(9000, 9000), Vector2(9010, 9000)).is_finite(), "safe places turn back a creature far from any of them")
	_lines.append("safe places: %d (creatures kept %d m beyond the flat ground, backing off %d m more)" % [safe_count, int(rule["margin"]), int(rule["retreat"])])


func _check_outfits(world: Dictionary) -> void:
	var rig: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/characters.json"))
	var outfits: Dictionary = rig["outfits"]
	var wear: Dictionary = rig.get("wear", {})
	var pieces := 0
	for id: String in outfits:
		var outfit: Dictionary = outfits[id]
		for piece: String in outfit.get("wear", []):
			_need(wear.has(piece), "outfit %s wears '%s', which is not in the wear table" % [id, piece])
			var entry: Dictionary = wear.get(piece, {})
			if entry.has("sewn"):
				for body: String in ["female", "male"]:
					pieces += 1
					var file := String(entry["sewn"]) % [String(outfit.get("base", "peasant")), body]
					_need(FileAccess.file_exists(file), "outfit %s: the sewn piece %s is missing (run tools/tailor.py)" % [id, file])
			elif entry.has("model"):
				_need(FileAccess.file_exists("res://assets/models/fantasy/%s.gltf" % String(entry["model"])), "outfit %s: the model of %s is missing (run tools/blender/wear.py)" % [id, piece])
	var roles: Dictionary = (rig["npc"] as Dictionary).get("outfits", {})
	for old: String in roles:
		_need(outfits.has(String(roles[old])), "people in '%s' are given the outfit '%s', which does not exist" % [old, roles[old]])
	var plain := {}
	for person: Dictionary in world.get("npcs", []):
		var old := String((person.get("look", {}) as Dictionary).get("outfit", ""))
		if not roles.has(old):
			plain[old] = true
	_lines.append("outfits: %d rigged outfits, %d sewn pieces checked, %d trades with clothes of their own; plain settler clothes for: %s" % [outfits.size(), pieces, roles.size(), ", ".join(PackedStringArray(plain.keys()))])


# Round 4: what can be bumped into. Every gate of a walled place can be walked through and there is no other way
# through its wall; no furniture stands where a room is entered; how many slits between buildings were closed.
func _check_ways(all: Dictionary, layout: FantasyLayout) -> void:
	var world: Dictionary = all["world"]
	var props: Dictionary = all["props"]
	var closed := 0
	var began := Time.get_ticks_msec()
	for place: Dictionary in world["places"]:
		closed += layout.plugs(String(place["id"]), layout.place_items(place)).size()
		for rule: Dictionary in all["layouts"]["kinds"].get(String(place["kind"]), []):
			if not rule.has("wall") or int(rule.get("gates", 0)) == 0:
				continue
			var cx := float(place["pos"][0])
			var cz := float(place["pos"][1])
			var radius := float(rule["ring"]) * float(place["flat"])
			var gates := int(rule["gates"])
			for k in gates:
				var a := PI / 2.0 + float(k) * TAU / float(gates)
				var stopped := 0
				for step in range(-14, 15):  # 7 m each side of the wall
					var r := radius + float(step) * 0.5
					if layout.push_out(cx + cos(a) * r, cz + sin(a) * r, 0.45).distance_to(Vector2(cx + cos(a) * r, cz + sin(a) * r)) > 0.01:
						stopped += 1
				_need(stopped == 0, "%s: gate %d cannot be walked through (%d blocked steps)" % [place["id"], k, stopped])
			var gate: Dictionary = props[String(rule["gate"]).replace("$", "amber")]  # (polish pass) every region's gate is as wide
			var passage := float(gate["w"]) * 0.5
			var leaks := 0
			var steps := int(TAU * radius / 0.2)
			for i in steps:
				var a := float(i) * TAU / float(steps)
				var by_gate := false
				for k in gates:
					if absf(angle_difference(a, PI / 2.0 + float(k) * TAU / float(gates))) * radius < passage:
						by_gate = true
				var x := cx + cos(a) * radius
				var z := cz + sin(a) * radius
				if not by_gate and layout.terrain.water_at(x, z) == "" and layout.push_out(x, z, 0.4).distance_to(Vector2(x, z)) < 0.01:
					leaks += 1
			_need(leaks == 0, "%s: the wall has %d holes that are not gates" % [place["id"], leaks])
	_lines.append("ways: %d slits between buildings closed with posts (worked out in %d ms for all places)" % [closed, Time.get_ticks_msec() - began])
	var rules: FantasyInteriors = layout.interiors
	var inside: Dictionary = all["interiors"]
	var left_out := 0
	var rooms := 0
	for model: String in props:  # every building that has a room, at the size its room really is
		var kinds := {}
		for start: String in inside["buildings"]:
			if model.begins_with(start) and not rules.walk_in(model):
				for kind: String in inside["buildings"][start]:
					kinds[kind] = true
		var half := rules.half_size(model)
		for kind: String in kinds:
			rooms += 1
			for piece: Dictionary in rules.furniture(kind, half):
				if layout.covers(piece, rules.entry(half), 0.5):
					left_out += 1
					_need(String(piece["loot"]) == "" and String(piece["station"]) == "", "room %s in %s: %s stands where the room is entered" % [kind, model, piece["model"]])
	_lines.append("rooms: %d building and room pairs; %d plain pieces of furniture are left out because they would stand in the way in" % [rooms, left_out])
	var doors := 0
	var shut := 0
	for place: Dictionary in world["places"]:  # the spot from which a building is entered must be free to stand on
		var items := layout.place_items(place)
		for item: Dictionary in items:
			var model := String(item["model"])
			if bool(item.get("inside", false)) or rules.walk_in(model) or rules.kind_of(model, float(item["x"]), float(item["z"])) == "":
				continue
			doors += 1
			var spot := rules.door(item)
			if layout.push_out(spot.x, spot.y, 0.35).distance_to(spot) > float(inside["door_reach"]) - 0.5:
				shut += 1
				_lines.append("  door of %s in %s cannot be reached" % [model, place["id"]])
	_need(shut == 0, "%d doors cannot be reached" % shut)
	var plain := 0  # the low graphics tiers' building models: each must be the plain form of a model that exists
	for file in DirAccess.get_files_at("res://assets/models/fantasy/plain"):
		if file.ends_with(".gltf"):
			plain += 1
			_need(props.has(file.trim_suffix(".gltf")), "plain model %s has no full model" % file)
	var tiers := PackedStringArray()
	for tier: Dictionary in (JSON.parse_string(FileAccess.get_file_as_string("res://data/graphics.json")) as Dictionary)["graphics"]:
		if int((tier["fantasy"] as Dictionary).get("plain_buildings", 0)) > 0:
			tiers.append(String(tier["id"]))
	_need(plain > 0 or tiers.is_empty(), "graphics tiers ask for plain buildings but there are none (run the three tools/blender/fantasy_*.py scripts)")
	for option: Dictionary in (JSON.parse_string(FileAccess.get_file_as_string("res://data/graphics.json")) as Dictionary)["options"]:
		var first: Dictionary = (option["choices"] as Array)[0]
		_need(String(first["id"]) == "preset" and first.size() == 2, "graphics option %s: its first choice must be the plain \"preset\"" % option["id"])
		_need(String(option.get("label", "")) != "" and String(option.get("about", "")) != "", "graphics option %s has no label or description" % option["id"])
	_lines.append("plain buildings: %d models, shown on the tiers %s" % [plain, ", ".join(tiers)])
	_lines.append("doors: %d buildings are entered from a spot in front of their own wall; %d of the spots are out of reach" % [doors, shut])

# Purpose: pure quest state of the fantasy world: which quests are open, on which step, which are finished, and what
# finishing them gives. The game reports events (a kill, a cast, arriving somewhere, talking) and bag/skill state; this
# decides what advances. One log is shared by the whole party and kept by the host. No nodes.
# Dependencies: none. Data: data/fantasy/quests.json.
extends RefCounted

const GIL := "gil"  # the purse's key in the bag handed to check(): not an item

var active := {}  # quest id -> {"step": index, "n": progress of that step}
var done: Array[String] = []
var slain := {}  # (polish1 item 132) bosses (one-kill steps' enemies) the party has killed: a later quest needing one is passed

var here := ""  # (polish1 F4) the country being walked ("" = the old single world): rumours point only at its quests
var _quests := {}  # id -> quest
var _bosses := {}  # enemies a quest asks to kill once (the region bosses)
var _order: Array[String] = []


func _init(quest_data: Dictionary) -> void:
	here = String(quest_data.get("here", ""))
	for entry: Dictionary in quest_data["quests"]:
		_quests[String(entry["id"])] = entry
		_order.append(String(entry["id"]))
		for s: Dictionary in entry["steps"]:
			if String(s["type"]) == "kill" and int(s.get("count", 1)) <= 1:
				_bosses[String(s["enemy"])] = true


func ids() -> Array[String]:
	return _order


func quest(id: String) -> Dictionary:
	return _quests.get(id, {})


func is_done(id: String) -> bool:
	return done.has(id)


func can_start(id: String) -> bool:
	if not _quests.has(id) or active.has(id) or done.has(id):
		return false
	for needed: String in _quests[id]["requires"]:
		if not done.has(needed):
			return false
	return true


# Quests an NPC can hand out right now.
func offers(npc: String) -> Array[String]:
	var out: Array[String] = []
	for id in _order:
		if String(_quests[id]["giver"]) == npc and can_start(id):
			out.append(id)
	return out


func start(id: String) -> bool:
	if not can_start(id):
		return false
	active[id] = {"step": 0, "n": 0}
	return true


# The step an open quest is on ({} when it is not open).
func step(id: String) -> Dictionary:
	if not active.has(id):
		return {}
	var steps: Array = _quests[id]["steps"]
	return steps[int(active[id]["step"])]


func step_text(id: String) -> String:
	var s := step(id)
	if s.is_empty():
		return ""
	var goal := int(s.get("count", 1))
	return String(s["text"]) if goal <= 1 or String(s["type"]) in ["have", "skill"] else "%s (%d/%d)" % [s["text"], int(active[id]["n"]), goal]


# Reports something that happened. event = {"type": "kill", "enemy": id, "areas": [named areas it died in]} | {"type": "cast", "sequence", "substance",
# "secret"} | {"type": "reach", "place": id} | {"type": "talk", "npc": id} | {"type": "fire"} | {"type": "make", "item", "count"}. Returns the changes:
# [{"quest": id, "finished": bool, "rewards": {...} when finished}].
func note(event: Dictionary) -> Array:
	var changes: Array = []
	if String(event.get("type", "")) == "kill" and _bosses.has(String(event.get("enemy", ""))):
		slain[String(event["enemy"])] = true
	for id: String in active.keys():
		var s := step(id)
		if String(s["type"]) != String(event.get("type", "")) or not _matches(s, event):
			continue
		active[id]["n"] = int(active[id]["n"]) + maxi(int(event.get("count", 1)), 1)
		if int(active[id]["n"]) >= int(s.get("count", 1)):
			changes.append(_advance(id))
		else:
			changes.append({"quest": id, "finished": false})
	return changes


func _matches(s: Dictionary, event: Dictionary) -> bool:
	match String(s["type"]):
		"kill":  # (polish1 item 129) a step bound to a named area counts kills inside it only (event "areas": where the kill was)
			if bool(s.get("echo", false)) and not bool(event.get("echo", false)):
				return false  # (polish1 F4) a step that asks for a boss's echo: the boss itself does not count
			return String(s["enemy"]) == String(event.get("enemy", "")) and (not s.has("area") or (event.get("areas", []) as Array).has(String(s["area"])))
		"reach":
			return String(s["place"]) == String(event.get("place", ""))
		"talk":
			return String(s["npc"]) == String(event.get("npc", ""))
		"fire":
			return true
		"make":  # (polish1 item 115) made at a station after the step began: carrying one already is not enough
			return String(s["item"]) == String(event.get("item", ""))
		"cast":
			if s.has("secret"):
				return String(s["secret"]) == String(event.get("secret", ""))
			if s.has("sequence"):
				return String(s["sequence"]) == String(event.get("sequence", ""))
			return String(s["substance"]) == String(event.get("substance", "")) and String(event.get("secret", "")) == ""
	return false


# Checks the steps that depend on what a player carries or has learned ("have", "skill", "pay"). bag = {item: count},
# levels = {skill: level}. Returns changes like note(); a finished "have" step with take lists it under "take".
# (polish1 F4) A "pay" step {"type": "pay", "gil": n} is a SALE: it passes when the purse (bag[GIL]) holds the price,
# which is listed under "take" as GIL. Taking the quest is agreeing to the price.
func check(bag: Dictionary, levels: Dictionary) -> Array:
	var changes: Array = []
	var moved := true
	while moved:  # one quest may pass several such steps in a row
		moved = false
		for id: String in active.keys():
			var s := step(id)
			var ok := false
			var take := {}
			if String(s["type"]) == "have":
				ok = int(bag.get(String(s["item"]), 0)) >= int(s["count"])
				if ok and bool(s.get("take", false)):
					take[String(s["item"])] = int(s["count"])
					bag[String(s["item"])] = int(bag[String(s["item"])]) - int(s["count"])
			elif String(s["type"]) == "pay":
				ok = int(bag.get(GIL, 0)) >= int(s["gil"])
				if ok:
					take[GIL] = int(s["gil"])
					bag[GIL] = int(bag[GIL]) - int(s["gil"])
			elif String(s["type"]) == "skill":
				ok = int(levels.get(String(s["skill"]), 1)) >= int(s["level"])
			elif String(s["type"]) == "kill" and int(s.get("count", 1)) <= 1 and slain.has(String(s["enemy"])) and not bool(s.get("echo", false)):
				ok = true  # this boss already fell (in an earlier quest, or before this one was taken): it counts
			if ok:
				var change := _advance(id)
				change["take"] = take
				changes.append(change)
				moved = true
	return changes


# Online: a party member says their own bag, skills or purse pass the step this quest is on. Only "have", "skill" and "pay" steps
# can be passed this way (kills and bosses are decided by the host). Returns changes like note().
func claim(id: String, step_index: int) -> Array:
	if not active.has(id) or int(active[id]["step"]) != step_index:
		return []
	if not (String(step(id)["type"]) in ["have", "skill", "pay"]):
		return []
	return [_advance(id)]


func _advance(id: String) -> Dictionary:
	var steps: Array = _quests[id]["steps"]
	active[id] = {"step": int(active[id]["step"]) + 1, "n": 0}
	if int(active[id]["step"]) < steps.size():
		return {"quest": id, "finished": false}
	active.erase(id)
	done.append(id)
	return {"quest": id, "finished": true, "rewards": _quests[id]["rewards"]}


# Admin command: finishes a quest outright (its requirements are finished too). Returns the rewards of each, in order.
func force_finish(id: String) -> Array:
	var given: Array = []
	if not _quests.has(id) or done.has(id):
		return given
	for needed: String in _quests[id]["requires"]:
		given.append_array(force_finish(needed))
	active.erase(id)
	done.append(id)
	given.append({"quest": id, "finished": true, "rewards": _quests[id]["rewards"]})
	return given


func reset() -> void:
	active = {}
	done = []
	slain = {}


# How many element slots the story has added (one per finished quest that returns a pigment).
func pigments() -> int:
	var n := 0
	for id in done:
		if bool((_quests[id]["rewards"] as Dictionary).get("pigment", false)):
			n += 1
	return n


# Ids of the long spells the party has been taught.
func secrets() -> Array[String]:
	var out: Array[String] = []
	for id in done:
		var secret := String((_quests[id]["rewards"] as Dictionary).get("secret", ""))
		if secret != "":
			out.append(secret)
	return out


func guns_unlocked() -> bool:
	for id in done:
		if bool((_quests[id]["rewards"] as Dictionary).get("unlock_guns", false)):
			return true
	return false


# (polish1 item 127) Quests nobody has taken yet that can be started now, the main line first: their hints point the way.
func rumours(limit: int) -> Array[String]:
	var main: Array[String] = []
	var side: Array[String] = []
	for id in _order:
		if can_start(id) and (here == "" or String(_quests[id].get("country", here)) == here):
			(main if int(_quests[id]["chapter"]) > 0 else side).append(id)
	var out: Array[String] = main + side
	return out.slice(0, limit)


# The last main-line chapter in the data (8 in the old world; one per country step in the countries, the Greenwald
# return included).
func last_chapter() -> int:
	var last := 1
	for id in _order:
		last = maxi(last, int(_quests[id]["chapter"]))
	return last


# The main-line chapter the party is in (1 to last_chapter(); last_chapter() + 1 = finished).
func chapter() -> int:
	var at := 1
	for id in _order:
		var q: Dictionary = _quests[id]
		if int(q["chapter"]) > 0 and not done.has(id):
			return int(q["chapter"])
		at = maxi(at, int(q["chapter"]) + 1)
	return at


func to_dict() -> Dictionary:
	return {"v": 1, "active": active.duplicate(true), "done": done.duplicate(), "slain": slain.keys()}


# Loads a save, keeping only what the quest data allows (known ids, steps in range, requirements met).
func from_dict(saved: Variant) -> void:
	reset()
	if not saved is Dictionary:
		return
	var src: Dictionary = saved
	if src.get("slain") is Array:
		for e: Variant in src["slain"]:
			if _bosses.has(String(e)):
				slain[String(e)] = true
	if src.get("done") is Array:
		for id: Variant in src["done"]:
			if _quests.has(String(id)) and not done.has(String(id)):
				done.append(String(id))
	var later: Array = (src.get("active", {}) as Dictionary).keys() if src.get("active") is Dictionary else []
	for id in _order:  # (2026-11-23) a "link" quest added after a save: done when a quest needing it is done or under way
		if bool(_quests[id].get("link", false)) and not done.has(id):
			for other in _order:
				if (_quests[other]["requires"] as Array).has(id) and (done.has(other) or later.has(other)):
					done.append(id)
					break
	var kept: Array[String] = []
	var grew := true
	while grew:  # a finished quest whose requirements are not finished was edited in: drop it. Repeated until nothing
		grew = false  # more is kept: a quest may need one listed after it (Greenwald's return needs Sunscar's end)
		for id in _order:
			if done.has(id) and not kept.has(id):
				var ok := true
				for needed: String in _quests[id]["requires"]:
					ok = ok and kept.has(needed)
				if ok:
					kept.append(id)
					grew = true
	done = kept
	if src.get("active") is Dictionary:
		for id: Variant in src["active"]:
			var key := String(id)
			var entry: Variant = src["active"][id]
			if can_start(key) and entry is Dictionary:
				var steps: Array = _quests[key]["steps"]
				var at := clampi(int((entry as Dictionary).get("step", 0)), 0, steps.size() - 1)
				active[key] = {"step": at, "n": clampi(int((entry as Dictionary).get("n", 0)), 0, int((steps[at] as Dictionary).get("count", 1)))}

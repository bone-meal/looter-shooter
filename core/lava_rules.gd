# Purpose: (polish pass, director 2026-12-02: lava burns over time) whether a spot of the fantasy world stands in lava:
# a lava lake of the land (core/fantasy_terrain.gd water "lava", feet within `above` metres of its surface) or a lava
# pool the story has put down (pools = [Vector3(x, z, radius)] shown now). Pure: no nodes.
# Dependencies: core/fantasy_terrain.gd (handed in).
extends RefCounted


static func in_lava(terrain: RefCounted, pools: Array, x: float, y: float, z: float, above: float) -> bool:
	for pool: Vector3 in pools:
		if Vector2(x - pool.x, z - pool.y).length() < pool.z and y <= float(terrain.call("height", x, z)) + above:
			return true
	if String(terrain.call("water_at", x, z)) != "lava":
		return false
	return y <= lava_level(terrain, x, z) + above


# The surface of the lava lake at a point (-INF = none there).
static func lava_level(terrain: RefCounted, x: float, z: float) -> float:
	var lakes: Array = terrain.get("lakes")
	var shape: RefCounted = terrain.get("country_shape")
	if shape != null:
		var at := int(shape.call("lake_at", x, z))
		return float(lakes[at]["level"]) if at >= 0 else -INF
	for lake: Dictionary in lakes:
		if Vector2(x - float(lake["x"]), z - float(lake["z"])).length() < float(lake["r"]) - 0.5:
			return float(lake["level"])
	return -INF

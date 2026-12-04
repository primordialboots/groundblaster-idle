class_name RouteState
extends RefCounted
## Saved route progress (TECHNICAL_DESIGN, Tunnel Map). The map itself is
## never saved: it is rebuilt from world_seed, layer id and pass number.

## Seed of this save's world. 0 = not chosen yet.
var world_seed: int = 0
## Layer (biome) the current pass belongs to. &"" = no pass yet.
var layer_id: StringName = &""
## 1-based pass number through layer_id.
var pass_number: int = 0
## Lane the miner digs in now.
var lane: int = 1
## Lane taken per row in this pass (index = row).
var taken: Array[int] = []
## The player's planned lane for the next Junction. -1 = none.
var planned_lane: int = -1
## Layer id -> passes started.
var passes: Dictionary = {}
var policy := RoutePolicy.new()


func to_dict() -> Dictionary:
	var pass_counts := {}
	for id in passes:
		pass_counts[String(id)] = int(passes[id])
	return {
		"world_seed": world_seed,
		"layer": String(layer_id),
		"pass": pass_number,
		"lane": lane,
		"taken": taken.duplicate(),
		"passes": pass_counts,
		"policy": policy.to_dict(),
	}


## Restores from save data. Unknown layers drop the pass, so the miner
## starts a fresh pass of whatever layer it is in.
static func from_dict(data: Variant, known_layer_ids: Array, known_trait_ids: Array) -> RouteState:
	var route := RouteState.new()
	if not data is Dictionary:
		return route
	route.world_seed = maxi(int(_int(data.get("world_seed"), 0)), 0)
	route.policy = RoutePolicy.from_dict(data.get("policy"), known_trait_ids)
	var passes = data.get("passes", {})
	if passes is Dictionary:
		for key in passes:
			var id := StringName(str(key))
			if id in known_layer_ids:
				route.passes[id] = maxi(_int(passes[key], 0), 0)
	var layer := StringName(str(data.get("layer", "")))
	if layer in known_layer_ids:
		route.layer_id = layer
		route.pass_number = maxi(_int(data.get("pass"), 1), 1)
		route.lane = clampi(_int(data.get("lane"), 1), 0, 7)
		var taken = data.get("taken", [])
		if taken is Array:
			for entry in taken:
				route.taken.append(clampi(_int(entry, 1), 0, 7))
	return route


static func _int(value: Variant, fallback: int) -> int:
	if value is int or value is float:
		var f := float(value)
		if is_nan(f) or is_inf(f):
			return fallback
		return int(f)
	return fallback

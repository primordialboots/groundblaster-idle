class_name RoutePolicy
extends RefCounted
## The Route Preference (GAME_DESIGN §6): the player's Trait order and
## switches. Used by RouteChooser in active play and offline alike.

const UNSTABLE_ID := &"unstable_tunnel"
const DEFAULT_ORDER: Array[StringName] = [&"rich_vein", &"calm_passage", &"unstable_tunnel"]
## Score of an avoided Trait: low enough that any other route wins.
const AVOID_SCORE := -1000.0

## Trait ids, most wanted first.
var trait_order: Array[StringName] = DEFAULT_ORDER.duplicate()
var avoid_unstable: bool = false
## At the bottom of a biome whose boss is beaten, start a new pass through
## the same biome instead of going on to the next (GAME_DESIGN §6).
var stay_in_biome: bool = false


## Higher is better. Unlisted Traits score 0.
func score(t: RouteTraitData) -> float:
	if t == null:
		return 0.0
	if avoid_unstable and t.id == UNSTABLE_ID:
		return AVOID_SCORE
	var index := trait_order.find(t.id)
	if index < 0:
		return 0.0
	return float(trait_order.size() - index)


func to_dict() -> Dictionary:
	return {
		"order": trait_order.map(func(id: StringName) -> String: return String(id)),
		"avoid_unstable": avoid_unstable,
		"stay_in_biome": stay_in_biome,
	}


## Restores from save data; unknown Trait ids are dropped.
static func from_dict(data: Variant, known_trait_ids: Array) -> RoutePolicy:
	var policy := RoutePolicy.new()
	if not data is Dictionary:
		return policy
	var order = data.get("order")
	if order is Array:
		var ids: Array[StringName] = []
		for entry in order:
			var id := StringName(str(entry))
			if id in known_trait_ids and not id in ids:
				ids.append(id)
		if not ids.is_empty():
			policy.trait_order = ids
	policy.avoid_unstable = bool(data.get("avoid_unstable", false))
	policy.stay_in_biome = bool(data.get("stay_in_biome", false))
	return policy

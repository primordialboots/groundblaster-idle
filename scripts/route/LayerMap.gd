class_name LayerMap
extends RefCounted
## The Tunnel Map of one pass through one layer (GAME_DESIGN §6): a grid
## of lanes x rows, one Trait per section. Generated from a seed, never saved.

var layer_id: StringName
var lanes: int
var rows: int
var seed_value: int
var _traits: Array[RouteTraitData] = []


func _init(p_layer_id: StringName, p_lanes: int, p_rows: int, p_seed: int) -> void:
	layer_id = p_layer_id
	lanes = maxi(p_lanes, 1)
	rows = maxi(p_rows, 1)
	seed_value = p_seed
	_traits.resize(lanes * rows)


func in_bounds(row: int, lane: int) -> bool:
	return row >= 0 and row < rows and lane >= 0 and lane < lanes


func trait_at(row: int, lane: int) -> RouteTraitData:
	if not in_bounds(row, lane):
		return null
	return _traits[row * lanes + lane]


func set_trait(row: int, lane: int, value: RouteTraitData) -> void:
	if in_bounds(row, lane):
		_traits[row * lanes + lane] = value


## Trait ids per row, for tests and debugging.
func to_ids() -> Array:
	var result := []
	for r in rows:
		var row := []
		for l in lanes:
			var t := trait_at(r, l)
			row.append(t.id if t != null else &"")
		result.append(row)
	return result

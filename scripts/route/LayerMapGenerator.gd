class_name LayerMapGenerator
extends RefCounted
## Builds a LayerMap from a layer and a seed (TECHNICAL_DESIGN, Tunnel Map).
## Rules: side-by-side sections never share a Trait, and every row has at
## least one baseline Trait (Calm Passage). Same seed, same map.


static func generate(layer: LayerData, seed_value: int) -> LayerMap:
	var lanes := maxi(layer.lane_count, 1)
	var map := LayerMap.new(layer.id, lanes, layer.row_count(), seed_value)
	if layer.allowed_traits.is_empty():
		return map
	var rng := Rng.new(seed_value if seed_value != 0 else 1)
	var baseline := _baseline(layer)
	for row in map.rows:
		for lane in lanes:
			var left := map.trait_at(row, lane - 1)
			map.set_trait(row, lane, _pick(layer, rng, left))
		if baseline != null and not _row_has(map, row, baseline):
			# Put the baseline in a lane whose neighbours are not baseline.
			var lane := rng.randi_range(0, lanes - 1)
			map.set_trait(row, lane, baseline)
	return map


## Weighted pick that avoids `exclude` when any other Trait is allowed.
static func _pick(layer: LayerData, rng: Rng, exclude: RouteTraitData) -> RouteTraitData:
	var weights: Array[float] = []
	var any_other := false
	for i in layer.allowed_traits.size():
		var t := layer.allowed_traits[i]
		var w := layer.get_trait_weight(i)
		if t == exclude:
			w = 0.0
		elif w > 0.0:
			any_other = true
		weights.append(w)
	if not any_other:
		return exclude if exclude != null else layer.allowed_traits[0]
	var index := rng.weighted_index(weights)
	return layer.allowed_traits[maxi(index, 0)]


static func _baseline(layer: LayerData) -> RouteTraitData:
	for t in layer.allowed_traits:
		if t != null and t.is_baseline:
			return t
	return null


static func _row_has(map: LayerMap, row: int, value: RouteTraitData) -> bool:
	for lane in map.lanes:
		if map.trait_at(row, lane) == value:
			return true
	return false


## Stable seed for a pass through a layer: FNV-1a over the inputs, so it
## does not depend on Godot's internal hash between engine versions.
static func pass_seed(world_seed: int, layer_id: StringName, pass_number: int) -> int:
	var text := "%d|%s|%d" % [world_seed, String(layer_id), pass_number]
	var h := 2166136261
	for b in text.to_utf8_buffer():
		h = ((h ^ b) * 16777619) & 0xFFFFFFFF
	return h if h != 0 else 1

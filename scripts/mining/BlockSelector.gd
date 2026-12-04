class_name BlockSelector
extends RefCounted
## Picks which layer applies at a depth and which block comes next.

var layers: Array[LayerData] = []
## Depth factor for block health and rewards. null = no scaling.
var depth_scaling: DepthScalingData


func _init(layer_list: Array[LayerData], p_depth_scaling: DepthScalingData = null) -> void:
	depth_scaling = p_depth_scaling
	layers = layer_list.duplicate()
	layers.sort_custom(func(a: LayerData, b: LayerData) -> bool: return a.start_depth < b.start_depth)


## Layer containing depth. Past the last layer's end, the last layer continues
## (no boss gate until Milestone 3).
func layer_for_depth(depth: float) -> LayerData:
	var result: LayerData = null
	for layer in layers:
		if depth >= layer.start_depth:
			result = layer
		if layer.contains_depth(depth):
			return layer
	if result == null and not layers.is_empty():
		result = layers[0]
	return result


func pick_block(depth: float, rng: Rng) -> BlockData:
	var layer := layer_for_depth(depth)
	if layer == null or layer.block_pool.is_empty():
		push_error("BlockSelector: no layer or empty block pool at depth %s" % depth)
		return null
	var weights: Array[float] = []
	for i in layer.block_pool.size():
		weights.append(layer.get_weight_at(i, depth))
	var index := rng.weighted_index(weights)
	if index < 0:
		index = 0
	return layer.block_pool[index]


## Block health multiplier at depth (1.0 without depth scaling).
func health_multiplier(depth: float) -> float:
	return depth_scaling.health_multiplier(depth) if depth_scaling != null else 1.0


## Applies the depth reward factor to one block's drops.
func scale_drops(drops: Dictionary, depth: float, rng: Rng) -> Dictionary:
	return depth_scaling.scale_drops(drops, depth, rng) if depth_scaling != null else drops

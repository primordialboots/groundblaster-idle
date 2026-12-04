extends TestCase
## Validates the authored .tres content in resources/.


func _load_all(dir_path: String) -> Array[Resource]:
	var result: Array[Resource] = []
	for file in DirAccess.get_files_at(dir_path):
		if file.ends_with(".tres"):
			result.append(load(dir_path.path_join(file)))
	return result


func test_blocks_are_valid_and_unique() -> void:
	var ids := {}
	var blocks := _load_all("res://resources/blocks")
	assert_true(blocks.size() >= 9, "Surface and Stone Depths blocks")
	for res in blocks:
		var b := res as BlockData
		assert_true(b != null, "block resource type")
		if b == null:
			continue
		assert_false(ids.has(b.id), "duplicate block id %s" % b.id)
		ids[b.id] = true
		assert_eq(String(b.id), res.resource_path.get_file().get_basename(), "id matches file name")
		assert_true(b.max_health > 0.0, "%s health" % b.id)
		assert_true(b.depth_value > 0.0, "%s depth_value" % b.id)
		assert_true(b.loot_table != null, "%s loot table" % b.id)


func test_resource_types_unique() -> void:
	var ids := {}
	for res in _load_all("res://resources/resource_types"):
		var r := res as ResourceTypeData
		assert_true(r != null)
		assert_false(ids.has(r.id), "duplicate resource id %s" % r.id)
		ids[r.id] = true
	for required in [&"gold", &"roots", &"copper", &"iron", &"stone", &"silver"]:
		assert_true(ids.has(required), "missing resource %s" % required)


func test_layers_have_weighted_pools() -> void:
	for res in _load_all("res://resources/layers"):
		var layer := res as LayerData
		assert_true(layer != null)
		assert_false(layer.block_pool.is_empty(), "%s pool" % layer.id)
		assert_eq(layer.block_weights.size(), layer.block_pool.size(), "%s weights" % layer.id)
		if not layer.block_weights_bottom.is_empty():
			assert_eq(layer.block_weights_bottom.size(), layer.block_pool.size(), "%s bottom weights" % layer.id)
		assert_true(layer.end_depth >= layer.start_depth, "%s depth range" % layer.id)


func test_loot_tables_reference_resources() -> void:
	for res in _load_all("res://resources/loot_tables"):
		var t := res as LootTableData
		assert_true(t != null)
		for e in t.entries:
			assert_true(e.resource != null, "%s entry resource" % t.id)
			assert_true(e.max_quantity >= e.min_quantity, "%s quantity range" % t.id)


## Resources a layer's blocks can drop.
func _layer_drops(layer: LayerData) -> Dictionary:
	var ids := {}
	for b in layer.block_pool:
		for e in b.loot_table.entries:
			ids[e.resource.id] = true
	return ids


func test_biome_resources_are_exclusive() -> void:
	# docs/ART_DIRECTION.md: Copper and Iron only in Surface, Stone and
	# Silver only in Stone Depths, so earlier biomes stay worth revisiting.
	var surface := _layer_drops(load("res://resources/layers/surface.tres"))
	var depths := _layer_drops(load("res://resources/layers/stone_depths.tres"))
	for id in [&"roots", &"copper", &"iron"]:
		assert_true(surface.has(id), "Surface drops %s" % id)
		assert_false(depths.has(id), "Stone Depths must not drop %s" % id)
	for id in [&"stone", &"silver"]:
		assert_true(depths.has(id), "Stone Depths drops %s" % id)
		assert_false(surface.has(id), "Surface must not drop %s" % id)


func test_ground_gets_tougher_with_depth() -> void:
	var surface: LayerData = load("res://resources/layers/surface.tres")
	var depths: LayerData = load("res://resources/layers/stone_depths.tres")
	var avg := func(layer: LayerData, depth: float) -> float:
		var total := 0.0
		var weight := 0.0
		for i in layer.block_pool.size():
			var w := layer.get_weight_at(i, depth)
			total += w * layer.block_pool[i].max_health
			weight += w
		return total / weight
	var top: float = avg.call(surface, surface.start_depth)
	var bottom: float = avg.call(surface, surface.end_depth)
	var next: float = avg.call(depths, depths.start_depth)
	assert_true(bottom > top * 1.3, "Surface hardens towards its gate (%.1f -> %.1f)" % [top, bottom])
	assert_true(next > bottom * 1.5, "Stone Depths starts clearly tougher (%.1f -> %.1f)" % [bottom, next])

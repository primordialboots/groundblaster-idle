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
	assert_true(blocks.size() >= 3, "dirt plus two ores")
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
	for required in [&"gold", &"copper", &"iron"]:
		assert_true(ids.has(required), "missing resource %s" % required)


func test_layers_have_weighted_pools() -> void:
	for res in _load_all("res://resources/layers"):
		var layer := res as LayerData
		assert_true(layer != null)
		assert_false(layer.block_pool.is_empty(), "%s pool" % layer.id)
		assert_eq(layer.block_weights.size(), layer.block_pool.size(), "%s weights" % layer.id)
		assert_true(layer.end_depth >= layer.start_depth, "%s depth range" % layer.id)


func test_loot_tables_reference_resources() -> void:
	for res in _load_all("res://resources/loot_tables"):
		var t := res as LootTableData
		assert_true(t != null)
		for e in t.entries:
			assert_true(e.resource != null, "%s entry resource" % t.id)
			assert_true(e.max_quantity >= e.min_quantity, "%s quantity range" % t.id)

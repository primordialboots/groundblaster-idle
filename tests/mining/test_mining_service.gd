extends TestCase
## GAME_DESIGN §5 / TECHNICAL_DESIGN §13 mining tests.


func _gold() -> ResourceTypeData:
	var r := ResourceTypeData.new()
	r.id = &"gold"
	return r


func _block(hp: float, gold_per_break: int = 1, depth_value: float = 1.0) -> BlockData:
	var entry := LootEntryData.new()
	entry.resource = _gold()
	entry.min_quantity = gold_per_break
	entry.max_quantity = gold_per_break
	var table := LootTableData.new()
	table.entries = [entry] as Array[LootEntryData]
	var b := BlockData.new()
	b.id = &"test_block"
	b.max_health = hp
	b.depth_value = depth_value
	b.loot_table = table
	return b


func _stats(power: float, hps: float, crit: float = 0.0, mult: float = 2.0) -> MinerStats:
	var s := MinerStats.new()
	s.dig_power = power
	s.dig_hits_per_second = hps
	s.crit_dig_chance = crit
	s.crit_dig_multiplier = mult
	return s


func _run(block: BlockData, stats: MinerStats, seed_value: int = 1) -> MiningRun:
	var layer := LayerData.new()
	layer.id = &"test_layer"
	layer.start_depth = 0
	layer.end_depth = 99
	layer.block_pool = [block] as Array[BlockData]
	var layers: Array[LayerData] = [layer]
	return MiningRun.new(MineState.new(), stats, BlockSelector.new(layers), Rng.new(seed_value))


func test_hit_reduces_health_by_dig_power() -> void:
	var state := BlockState.new(_block(10.0))
	var result := MiningService.hit(state, _stats(3.0, 1.0), Rng.new(1))
	assert_near(state.health, 7.0)
	assert_near(result.damage, 3.0)
	assert_false(result.broke_block)


func test_block_breaks_exactly_at_zero() -> void:
	var state := BlockState.new(_block(10.0))
	var stats := _stats(5.0, 1.0)
	var rng := Rng.new(1)
	assert_false(MiningService.hit(state, stats, rng).broke_block, "first hit")
	var second := MiningService.hit(state, stats, rng)
	assert_true(second.broke_block, "second hit should break")
	assert_near(state.health, 0.0)


func test_broken_block_ignores_further_hits() -> void:
	var state := BlockState.new(_block(1.0))
	var stats := _stats(5.0, 1.0)
	var rng := Rng.new(1)
	assert_true(MiningService.hit(state, stats, rng).broke_block)
	var again := MiningService.hit(state, stats, rng)
	assert_false(again.broke_block)
	assert_true(again.drops.is_empty(), "no second drop roll")


func test_exactly_one_drop_resolution_per_block() -> void:
	var run := _run(_block(10.0, 1), _stats(4.0, 10.0))
	var breaks := [0]
	run.block_broken.connect(func(_b: BlockData, _d: Dictionary) -> void: breaks[0] += 1)
	run.advance(30.0)  # 300 hits, 3 hits per block
	assert_eq(breaks[0], 100)
	assert_eq(run.state.wallet.get_amount(&"gold"), 100)
	assert_eq(run.state.blocks_broken, 100)


func test_depth_increments_by_block_depth_value() -> void:
	var run := _run(_block(1.0, 1, 2.0), _stats(5.0, 1.0))
	run.advance(3.0)
	assert_near(run.state.depth, 6.0)


func test_dig_power_and_dig_speed_have_distinct_effects() -> void:
	var block := _block(10.0)
	# Base: power 5 -> 2 hits per block, 1 hit/s -> 2 s per block.
	var base := _run(block, _stats(5.0, 1.0))
	base.advance(20.0)
	assert_eq(base.state.blocks_broken, 10, "base")
	# Double power: 1 hit per block, same hit rate.
	var power := _run(block, _stats(10.0, 1.0))
	var power_hits := power.advance(20.0)
	assert_eq(power_hits, 20, "power does not change hit count")
	assert_eq(power.state.blocks_broken, 20, "power halves hits per block")
	# Double speed: still 2 hits per block, twice as many hits.
	var speed := _run(block, _stats(5.0, 2.0))
	var speed_hits := speed.advance(20.0)
	assert_eq(speed_hits, 40, "speed doubles hit count")
	assert_eq(speed.state.blocks_broken, 20, "speed halves time per block")


func test_critical_hit_multiplies_damage() -> void:
	var state := BlockState.new(_block(100.0))
	var result := MiningService.hit(state, _stats(5.0, 1.0, 1.0, 3.0), Rng.new(1))
	assert_true(result.was_critical)
	assert_near(result.damage, 15.0)


func test_expected_damage_includes_crits() -> void:
	assert_near(_stats(10.0, 1.0, 0.5, 2.0).expected_damage_per_hit(), 15.0)


func test_same_seed_gives_same_result() -> void:
	var a := _run(_block(10.0), _stats(4.0, 5.0, 0.3), 42)
	var b := _run(_block(10.0), _stats(4.0, 5.0, 0.3), 42)
	a.advance(60.0)
	b.advance(60.0)
	assert_eq(a.state.blocks_broken, b.state.blocks_broken)
	assert_near(a.state.depth, b.state.depth)


func test_hit_timer_carries_fractional_time() -> void:
	var run := _run(_block(100.0), _stats(1.0, 2.0))
	var hits := 0
	for i in 10:
		hits += run.advance(0.1)
	assert_eq(hits, 2, "1 s at 2 hits/s across small frames")


func test_huge_delta_is_capped() -> void:
	var run := _run(_block(1.0), _stats(5.0, 10.0))
	var hits := run.advance(1000000.0)
	assert_eq(hits, MiningRun.MAX_HITS_PER_ADVANCE)


func test_non_positive_delta_does_nothing() -> void:
	var run := _run(_block(1.0), _stats(5.0, 10.0))
	assert_eq(run.advance(0.0), 0)
	assert_eq(run.advance(-5.0), 0)
	assert_eq(run.state.blocks_broken, 0)


func test_upcoming_queue_stays_full() -> void:
	var run := _run(_block(1.0), _stats(5.0, 10.0))
	run.advance(5.0)
	assert_eq(run.upcoming.size(), MiningRun.DEFAULT_LOOKAHEAD)
	assert_true(run.current_block != null)

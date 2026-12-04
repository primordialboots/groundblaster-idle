extends TestCase
## Tunnel Map tests (TECHNICAL_DESIGN, Tunnel Map tests; GAME_DESIGN §6).


func _trait(id: StringName, baseline: bool = false) -> RouteTraitData:
	var t := RouteTraitData.new()
	t.id = id
	t.is_baseline = baseline
	return t


func _shipped_layer() -> LayerData:
	return load("res://resources/layers/surface.tres")


func _map_from_ids(rows: Array) -> LayerMap:
	var cache := {}
	var map := LayerMap.new(&"test", rows[0].size(), rows.size(), 1)
	for r in rows.size():
		for l in rows[r].size():
			var id: StringName = rows[r][l]
			if not cache.has(id):
				cache[id] = _trait(id, id == &"calm_passage")
			map.set_trait(r, l, cache[id])
	return map


func test_same_seed_same_map_and_passes_differ() -> void:
	var layer := _shipped_layer()
	var a := LayerMapGenerator.generate(layer, 1234).to_ids()
	var b := LayerMapGenerator.generate(layer, 1234).to_ids()
	assert_eq(a, b, "same seed, same map")
	var different := 0
	for p in range(1, 11):
		var seed_value := LayerMapGenerator.pass_seed(77, layer.id, p)
		if LayerMapGenerator.generate(layer, seed_value).to_ids() != a:
			different += 1
	assert_true(different >= 8, "passes give varied maps (%d/10 differ)" % different)
	assert_true(LayerMapGenerator.pass_seed(77, &"surface", 1) != LayerMapGenerator.pass_seed(77, &"stone_depths", 1), "layers differ")
	assert_eq(LayerMapGenerator.pass_seed(77, &"surface", 3), LayerMapGenerator.pass_seed(77, &"surface", 3))


func test_generator_rules_hold() -> void:
	var layer := _shipped_layer()
	for s in range(1, 300):
		var map := LayerMapGenerator.generate(layer, s * 7919)
		assert_eq(map.rows, 4)
		assert_eq(map.lanes, 3)
		for r in map.rows:
			var calm := false
			for l in map.lanes:
				var t := map.trait_at(r, l)
				assert_true(t != null, "every section has a Trait")
				if t.is_baseline:
					calm = true
				if l > 0:
					assert_true(t != map.trait_at(r, l - 1), "seed %d row %d: neighbours differ" % [s, r])
			assert_true(calm, "seed %d row %d has a Calm Passage" % [s, r])


func test_chooser_follows_preference_and_keeps_lane_on_tie() -> void:
	var map := _map_from_ids([
		[&"calm_passage", &"rich_vein", &"calm_passage"],
		[&"rich_vein", &"calm_passage", &"unstable_tunnel"],
	])
	var policy := RoutePolicy.new()
	# Row 1 from the middle lane: left is Rich Vein (best), right Unstable.
	assert_eq(RouteChooser.choose(map, 1, 1, policy), 0)
	policy.trait_order = [&"unstable_tunnel", &"rich_vein", &"calm_passage"] as Array[StringName]
	assert_eq(RouteChooser.choose(map, 1, 1, policy), 2)
	policy.avoid_unstable = true
	assert_eq(RouteChooser.choose(map, 1, 1, policy), 0, "avoid switch beats the order")
	# Tie: from lane 0 at row 0 the options are lanes 0 and 1; make them equal.
	policy = RoutePolicy.new()
	policy.trait_order = [] as Array[StringName]
	assert_eq(RouteChooser.choose(map, 0, 0, policy), 0, "tie keeps the lane")
	assert_eq(RouteChooser.choose(map, 0, 2, policy), 2, "tie keeps the lane")


func test_chooser_lookahead_sees_further() -> void:
	var map := _map_from_ids([
		[&"rich_vein", &"unstable_tunnel", &"calm_passage"],
		[&"calm_passage", &"unstable_tunnel", &"rich_vein"],
		[&"calm_passage", &"calm_passage", &"rich_vein"],
	])
	var policy := RoutePolicy.new()
	# Start in lane 1 entering row 0. One row: Rich Vein on the left.
	assert_eq(RouteChooser.choose(map, 0, 1, policy, 1), 0)
	# Three rows: right gives Calm + Rich + Rich (2+3+3 = 8); left at best 7.
	assert_eq(RouteChooser.choose(map, 0, 1, policy, 3), 2)
	# Deterministic: same inputs, same answer.
	for i in 5:
		assert_eq(RouteChooser.choose(map, 0, 1, policy, 3), 2)


func test_traits_change_blocks_and_rewards() -> void:
	var rich: RouteTraitData = load("res://resources/traits/rich_vein.tres")
	var unstable: RouteTraitData = load("res://resources/traits/unstable_tunnel.tres")
	var ore := BlockData.new()
	ore.tags = [&"ore"] as Array[StringName]
	var plain := BlockData.new()
	plain.tags = [&"ground"] as Array[StringName]
	assert_near(rich.weight_mult_for(ore), 2.0)
	assert_near(rich.weight_mult_for(plain), 1.0)
	var rng := Rng.new(5)
	var gold_plain := 0
	var gold_ore := 0
	var copper := 0
	var unstable_gold := 0
	for i in 2000:
		gold_plain += int(rich.apply_to_drops({&"gold": 10}, plain, rng).get(&"gold", 0))
		gold_ore += int(rich.apply_to_drops({&"gold": 10, &"copper": 1}, ore, rng).get(&"gold", 0))
		copper += int(rich.apply_to_drops({&"copper": 1}, ore, rng).get(&"copper", 0))
		unstable_gold += int(unstable.apply_to_drops({&"gold": 10}, plain, rng).get(&"gold", 0))
	assert_near(gold_plain / 2000.0, 6.0, 0.01, "Rich Vein: less gold from plain ground")
	assert_near(gold_ore / 2000.0, 10.0, 0.01, "ore keeps its gold")
	assert_eq(copper, 2000)
	assert_near(unstable_gold / 2000.0, 15.0, 0.01, "Unstable: +50% rewards")


func test_rich_vein_doubles_ore_share_in_block_picks() -> void:
	var layer := LayerData.new()
	var ore := BlockData.new()
	ore.id = &"ore"
	ore.tags = [&"ore"] as Array[StringName]
	var plain := BlockData.new()
	plain.id = &"plain"
	layer.block_pool = [plain, ore] as Array[BlockData]
	layer.block_weights = [3.0, 1.0] as Array[float]
	var selector := BlockSelector.new([layer] as Array[LayerData])
	var rich: RouteTraitData = load("res://resources/traits/rich_vein.tres")
	var rng := Rng.new(9)
	var normal_ore := 0
	var rich_ore := 0
	for i in 4000:
		if selector.pick_block(1.0, rng).id == &"ore":
			normal_ore += 1
		if selector.pick_block(1.0, rng, rich).id == &"ore":
			rich_ore += 1
	assert_near(normal_ore / 4000.0, 0.25, 0.03)
	assert_near(rich_ore / 4000.0, 0.4, 0.03, "weights 3:2 with Rich Vein")


## A sim on the shipped layers with fast stats, so it crosses Junctions.
func _sim(state: MineState, seed_value: int = 42) -> RunSimulation:
	var layers: Array[LayerData] = [load("res://resources/layers/surface.tres"), load("res://resources/layers/stone_depths.tres")]
	var base := MinerBaseStatsData.new()
	base.dig_power = 1000.0
	base.dig_hits_per_second = 10.0
	return RunSimulation.new(state, MinerStats.from_base(base), BlockSelector.new(layers), Rng.new(seed_value), CombatBalanceData.new(), XpCurveData.new())


func test_run_crosses_junctions_and_records_route() -> void:
	var state := MineState.new()
	var sim := _sim(state)
	var passed: Array = []
	sim.junction_passed.connect(func(row: int, from: int, to: int, _t: RouteTraitData) -> void:
		passed.append([row, from, to])
		assert_true(absi(to - from) <= 1, "one lane step at most"))
	assert_eq(state.route.layer_id, &"surface")
	assert_eq(state.route.pass_number, 1)
	assert_eq(state.route.lane, 1, "starts in the middle lane")
	var t := 0.0
	while not sim.mining.at_bottom() and t < 60.0:
		sim.advance(RunSimulation.STEP)
		t += RunSimulation.STEP
	assert_true(state.depth >= 99.0, "reached the gate (%.0f)" % state.depth)
	assert_eq(passed.size(), 3, "three Junctions in a 4-row layer")
	assert_eq(state.route.taken.size(), 4, "a lane per row")
	for p in passed:
		assert_eq(state.route.taken[p[0]], p[2])
	# Following the policy: every choice matches the chooser.
	var map := sim.navigator.current_map()
	for p in passed:
		assert_eq(p[2], RouteChooser.choose(map, p[0], p[1], state.route.policy, 1))


func test_player_plan_overrides_preference() -> void:
	var state := MineState.new()
	var sim := _sim(state)
	assert_true(sim.navigator.plan(0), "left is reachable from the middle")
	assert_false(sim.navigator.plan(5), "out of range")
	var first_to := [-1]
	sim.junction_passed.connect(func(_r: int, _f: int, to: int, _t: RouteTraitData) -> void:
		if first_to[0] < 0:
			first_to[0] = to)
	sim.advance(10.0)
	assert_eq(first_to[0], 0)
	assert_eq(state.route.planned_lane, -1, "plan used up")


func test_same_seed_same_route() -> void:
	var a := MineState.new()
	var b := MineState.new()
	_sim(a, 7).advance(30.0)
	_sim(b, 7).advance(30.0)
	assert_eq(a.route.world_seed, b.route.world_seed)
	assert_eq(a.route.taken, b.route.taken)


func test_trait_applies_to_current_block_health() -> void:
	var state := MineState.new()
	var sim := _sim(state)
	var t := sim.navigator.current_trait()
	assert_true(t != null, "Surface has a Trait at 0 m")
	var block := sim.mining.current_block
	var expected := block.data.max_health * sim.selector.health_multiplier(state.depth) * t.block_health_mult
	assert_near(block.max_health, expected)


func test_route_survives_save_and_load() -> void:
	var state := MineState.new()
	var sim := _sim(state)
	state.route.policy.avoid_unstable = true
	sim.advance(6.0)
	var data: Dictionary = JSON.parse_string(JSON.stringify(SaveSchema.to_dict(state, 1)))
	var loaded := MineState.new()
	var known_layers := [&"surface", &"stone_depths"]
	var known_traits := [&"calm_passage", &"rich_vein", &"unstable_tunnel"]
	assert_eq(SaveSchema.apply(data, loaded, [], {}, [], known_layers, known_traits), "")
	assert_eq(loaded.route.world_seed, state.route.world_seed)
	assert_eq(loaded.route.layer_id, state.route.layer_id)
	assert_eq(loaded.route.pass_number, state.route.pass_number)
	assert_eq(loaded.route.lane, state.route.lane)
	assert_eq(loaded.route.taken, state.route.taken)
	assert_true(loaded.route.policy.avoid_unstable)
	# Same map after loading: the navigator rebuilds it from the seed.
	var reloaded := _sim(loaded, 99)
	assert_eq(reloaded.navigator.current_map().to_ids(), sim.navigator.current_map().to_ids())
	assert_eq(loaded.route.pass_number, state.route.pass_number, "loading does not start a new pass")


func test_v2_save_migrates_to_a_valid_route() -> void:
	var v2 := {
		"version": 2, "saved_at": 5,
		"mine": {"depth": 60.0, "max_depth": 60.0, "blocks_broken": 60},
		"resources": {}, "upgrades": {},
		"player": {"level": 2, "xp": 0, "talent_points": 0, "life": 50.0},
		"bosses_defeated": [], "settings": {},
	}
	var migrated := SaveMigrations.migrate(v2)
	assert_eq(int(migrated["version"]), 3)
	var state := MineState.new()
	assert_eq(SaveSchema.apply(migrated, state, [], {}, [], [&"surface", &"stone_depths"], []), "")
	var sim := _sim(state)
	assert_eq(state.route.layer_id, &"surface")
	assert_eq(state.route.pass_number, 1)
	assert_true(state.route.world_seed != 0)
	assert_eq(state.route.taken.size(), 3, "rows 0-2 filled up to the miner's row at 60 m")
	assert_true(sim.navigator.current_trait() != null)


func test_unknown_route_data_is_dropped() -> void:
	var route := RouteState.from_dict({"layer": "nowhere", "pass": 4, "lane": 99, "policy": {"order": ["ghost", "rich_vein"]}}, [&"surface"], [&"rich_vein"])
	assert_eq(route.layer_id, &"")
	assert_eq(route.policy.trait_order, [&"rich_vein"] as Array[StringName])
	var clamped := RouteState.from_dict({"layer": "surface", "pass": -3, "lane": 99}, [&"surface"], [])
	assert_eq(clamped.pass_number, 1)
	assert_eq(clamped.lane, 7)


func test_entering_next_layer_starts_a_pass_there() -> void:
	var state := MineState.new()
	state.defeated_bosses[&"burrowing_golem"] = true
	var sim := _sim(state)
	var t := 0.0
	while state.route.layer_id != &"stone_depths" and t < 60.0:
		sim.advance(RunSimulation.STEP)
		t += RunSimulation.STEP
	assert_true(state.depth >= 100.0)
	assert_eq(state.route.layer_id, &"stone_depths")
	assert_eq(int(state.route.passes[&"surface"]), 1)
	assert_eq(int(state.route.passes[&"stone_depths"]), 1)
	assert_eq(state.route.lane, 1, "new pass starts in the middle lane")


func test_lane_change_digs_sideways_without_depth() -> void:
	var state := MineState.new()
	var sim := _sim(state)
	var lane := state.route.lane
	assert_true(sim.choose_lane(lane - 1), "plan a lane change")
	# Mine until the Junction is taken.
	var turned := [false]
	sim.junction_passed.connect(func(_r: int, f: int, t: int, _tr: RouteTraitData) -> void: turned[0] = f != t)
	while not turned[0]:
		sim.advance(0.05)
	assert_eq(sim.mining.side_blocks_left, 2, "two sideways blocks")
	var depth := state.depth
	var broken := state.blocks_broken
	while sim.mining.side_blocks_left > 0:
		sim.advance(0.05)
	assert_eq(state.blocks_broken - broken, 2)
	assert_near(state.depth, depth, 0.0001, "sideways blocks give no depth")
	sim.advance(0.5)
	assert_true(state.depth > depth, "then digging down again")


func test_going_straight_costs_nothing_extra() -> void:
	var state := MineState.new()
	var sim := _sim(state)
	assert_true(sim.choose_lane(state.route.lane))
	var done := [false]
	sim.junction_passed.connect(func(_r: int, _f: int, _t: int, _tr: RouteTraitData) -> void: done[0] = true)
	while not done[0]:
		sim.advance(0.05)
	assert_eq(sim.mining.side_blocks_left, 0)


func test_choice_window_and_countdown() -> void:
	var state := MineState.new()
	var layers: Array[LayerData] = [load("res://resources/layers/surface.tres"), load("res://resources/layers/stone_depths.tres")]
	var base := MinerBaseStatsData.new()
	base.dig_power = 5.0
	base.crit_dig_chance = 0.0
	var sim := RunSimulation.new(state, MinerStats.from_base(base), BlockSelector.new(layers), Rng.new(3), CombatBalanceData.new(), XpCurveData.new())
	var first := sim.mining.seconds_to_junction()
	assert_false(is_inf(first), "a Junction is ahead")
	assert_false(sim.choice_open(), "far away at the start (%.1f s)" % first)
	sim.advance(1.0)
	assert_true(sim.mining.seconds_to_junction() < first, "counts down")
	while not sim.choice_open():
		sim.advance(0.5)
	assert_true(sim.mining.seconds_to_junction() <= RunSimulation.CHOICE_WINDOW_SECONDS)
	var options := sim.navigator.junction_options(state.depth)
	assert_true(options.size() >= 2)
	var chosen := 0
	for o in options:
		if o["chosen"]:
			chosen += 1
	assert_eq(chosen, 1, "exactly one option is the current choice")


func test_lantern_sets_chooser_reach() -> void:
	var u: UpgradeData = load("res://resources/upgrades/lantern.tres")
	assert_eq(u.get_stat_id(), StatIds.LANTERN_RANGE)
	var base: MinerBaseStatsData = load("res://resources/balance/miner_base_stats.tres")
	var stats := MinerStats.from_base(base)
	assert_near(stats.lantern_range, 1.0, 0.0001, "level 0: only the next Junction")
	var state := MineState.new()
	var layers: Array[LayerData] = [load("res://resources/layers/surface.tres")]
	var sim := RunSimulation.new(state, stats, BlockSelector.new(layers), Rng.new(4), CombatBalanceData.new(), XpCurveData.new())
	assert_eq(sim.navigator.lookahead_rows, 1)
	StatCalculator.apply(base, u.modifiers_for_level(2), stats)
	sim.on_stats_changed()
	assert_eq(sim.navigator.lookahead_rows, 3, "two Lantern levels light two more rows")
	assert_eq(StatIds.format_value(StatIds.LANTERN_RANGE, 3.0), "3 rows")

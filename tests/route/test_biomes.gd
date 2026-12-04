extends TestCase
## Biomes as levels (GAME_DESIGN §6): passes, travel, "Stay in this biome".


func _sim(state: MineState) -> RunSimulation:
	var layers: Array[LayerData] = [load("res://resources/layers/surface.tres"), load("res://resources/layers/stone_depths.tres")]
	var base := MinerBaseStatsData.new()
	base.dig_power = 100000.0
	base.dig_hits_per_second = 10.0
	return RunSimulation.new(state, MinerStats.from_base(base), BlockSelector.new(layers), Rng.new(5), CombatBalanceData.new(), XpCurveData.new())


func _run_until(sim: RunSimulation, done: Callable, limit: float = 120.0) -> void:
	var t := 0.0
	while not done.call() and t < limit:
		sim.advance(RunSimulation.STEP)
		t += RunSimulation.STEP


func _beat_all(state: MineState) -> void:
	state.defeated_bosses[&"burrowing_golem"] = true
	state.defeated_bosses[&"stone_warden"] = true


func test_only_first_biome_unlocked_at_start() -> void:
	var sim := _sim(MineState.new())
	var unlocked := sim.unlocked_layers()
	assert_eq(unlocked.size(), 1)
	assert_eq(unlocked[0].id, &"surface")
	var stone := sim.selector.layers[1]
	assert_false(sim.travel_to(stone), "locked biome")
	assert_eq(sim.state.current_layer.id, &"surface")


func test_beaten_boss_unlocks_and_travel_starts_new_pass() -> void:
	var state := MineState.new()
	var sim := _sim(state)
	# Beaten after the run started (cap still at the old gate).
	state.defeated_bosses[&"burrowing_golem"] = true
	var stone := sim.selector.layers[1]
	var reasons: Array = []
	sim.pass_started.connect(func(_l: LayerData, _n: int, r: RunSimulation.PassReason) -> void: reasons.append(r))
	assert_true(sim.travel_to(stone))
	assert_near(state.depth, 100.0, 0.001, "top of Stone Depths")
	assert_eq(state.current_layer.id, &"stone_depths")
	assert_eq(state.route.layer_id, &"stone_depths")
	assert_eq(state.route.pass_number, 1)
	assert_eq(reasons, [RunSimulation.PassReason.TRAVELLED])
	# Back to Surface: a second Surface pass.
	assert_true(sim.travel_to(sim.selector.layers[0]))
	assert_near(state.depth, 0.0, 0.001)
	assert_eq(state.route.pass_number, 2)
	sim.advance(1.0)
	assert_true(state.depth > 0.0, "mines after travelling")


func test_continues_into_next_biome_when_gate_open() -> void:
	var state := MineState.new()
	state.defeated_bosses[&"burrowing_golem"] = true
	var sim := _sim(state)
	_run_until(sim, func() -> bool: return state.current_layer.id == &"stone_depths")
	assert_eq(state.current_layer.id, &"stone_depths")
	assert_eq(int(state.route.passes[&"surface"]), 1, "no repeat pass")


func test_stay_in_biome_repeats_the_pass() -> void:
	var state := MineState.new()
	state.defeated_bosses[&"burrowing_golem"] = true
	state.route.policy.stay_in_biome = true
	var sim := _sim(state)
	var reasons: Array = []
	sim.pass_started.connect(func(_l: LayerData, _n: int, r: RunSimulation.PassReason) -> void: reasons.append(r))
	_run_until(sim, func() -> bool: return int(state.route.passes.get(&"surface", 0)) >= 2)
	assert_eq(int(state.route.passes[&"surface"]), 2)
	assert_eq(state.current_layer.id, &"surface", "stayed")
	assert_eq(reasons, [RunSimulation.PassReason.STAYED])
	assert_false(state.route.passes.has(&"stone_depths"))
	# Switching it off mid-pass lets the miner go on at the bottom.
	state.route.policy.stay_in_biome = false
	sim.on_policy_changed()
	_run_until(sim, func() -> bool: return state.current_layer.id == &"stone_depths")
	assert_eq(state.current_layer.id, &"stone_depths")
	assert_eq(int(state.route.passes[&"surface"]), 2)


func test_last_biome_repeats_and_never_passes_its_bottom() -> void:
	var state := MineState.new()
	_beat_all(state)
	var sim := _sim(state)
	assert_true(sim.travel_to(sim.selector.layers[1]))
	var reasons: Array = []
	sim.pass_started.connect(func(_l: LayerData, _n: int, r: RunSimulation.PassReason) -> void: reasons.append(r))
	_run_until(sim, func() -> bool: return int(state.route.passes.get(&"stone_depths", 0)) >= 2)
	assert_eq(int(state.route.passes[&"stone_depths"]), 2)
	assert_eq(reasons, [RunSimulation.PassReason.LAST_BIOME])
	assert_true(state.max_depth <= 200.0 + 0.001, "no content past the last biome")
	assert_eq(sim.gate_boss(), null, "no boss ahead")


func test_closed_gate_lets_player_challenge_from_the_biome() -> void:
	var state := MineState.new()
	var sim := _sim(state)
	assert_false(sim.at_gate())
	_run_until(sim, func() -> bool: return int(state.route.passes.get(&"surface", 0)) >= 2)
	assert_true(state.depth < 100.0, "new pass from the top")
	assert_true(sim.at_gate(), "gate reached once")
	assert_true(sim.can_challenge_boss())


func test_old_deep_save_lands_in_deepest_unlocked_biome() -> void:
	var state := MineState.new()
	state.depth = 1400.0
	state.defeated_bosses[&"burrowing_golem"] = true
	var sim := _sim(state)
	assert_eq(state.current_layer.id, &"stone_depths")
	assert_true(state.depth <= 200.0)
	sim.advance(0.2)
	assert_true(state.depth < 200.0, "starts a new pass")
	assert_eq(state.route.layer_id, &"stone_depths")
	var locked := MineState.new()
	locked.depth = 150.0
	var sim2 := _sim(locked)
	assert_eq(locked.current_layer.id, &"surface", "Stone Depths is still locked")
	assert_true(locked.depth <= 100.0)
	assert_true(sim2.at_gate())


func test_stay_switch_survives_save() -> void:
	var route := RouteState.new()
	route.policy.stay_in_biome = true
	var back := RouteState.from_dict(route.to_dict(), [], [])
	assert_true(back.policy.stay_in_biome)
	assert_false(RouteState.from_dict({}, [], []).policy.stay_in_biome)


func test_shipped_biomes_have_bosses_and_exclusive_ores() -> void:
	var stone := load("res://resources/layers/stone_depths.tres") as LayerData
	assert_true(stone.boss != null, "Stone Depths has a boss")
	assert_eq(stone.boss.id, &"stone_warden")
	assert_near(stone.gate_depth(), 200.0, 0.001)
	assert_true(stone.boss.reward_table != null)

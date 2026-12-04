extends TestCase
## Milestone 4a tempo rules (GAME_DESIGN §5): depth scaling, the shifting
## block mix, the upgrade sawtooth and the pace meter.


func _block(id: StringName, health: float) -> BlockData:
	var b := BlockData.new()
	b.id = id
	b.max_health = health
	return b


func _stats(power: float, speed: float = 2.0) -> MinerStats:
	var base := MinerBaseStatsData.new()
	base.dig_power = power
	base.dig_hits_per_second = speed
	base.crit_dig_chance = 0.0
	return MinerStats.from_base(base)


func test_depth_scaling_multiplies_health() -> void:
	var d := DepthScalingData.new()
	d.health_growth_per_m = 0.01
	assert_near(d.health_multiplier(0.0), 1.0)
	assert_near(d.health_multiplier(50.0), 1.5)
	assert_near(d.health_multiplier(-10.0), 1.0, 0.0001, "never below 1")


func test_block_state_keeps_scaled_max_health() -> void:
	var state := BlockState.new(_block(&"rock", 10.0), 1.5)
	assert_near(state.max_health, 15.0)
	assert_near(state.health, 15.0)
	state.health = 7.5
	assert_near(state.damage_fraction(), 0.5)


func test_run_applies_depth_factor_to_new_blocks() -> void:
	var layer := LayerData.new()
	layer.end_depth = 999
	layer.encounter_interval_blocks = 0
	layer.block_pool = [_block(&"rock", 10.0)] as Array[BlockData]
	var d := DepthScalingData.new()
	d.health_growth_per_m = 0.01
	var state := MineState.new()
	state.depth = 100.0
	var run := MiningRun.new(state, _stats(5.0), BlockSelector.new([layer] as Array[LayerData], d), Rng.new(3))
	assert_near(run.current_block.max_health, 20.0)


func test_reward_scaling_keeps_average_and_only_scaled_ids() -> void:
	var d := DepthScalingData.new()
	d.reward_growth_per_m = 0.005  # x1.25 at 50 m
	var rng := Rng.new(7)
	var gold := 0
	var roots := 0
	for i in 4000:
		var out := d.scale_drops({&"gold": 2, &"roots": 2}, 50.0, rng)
		gold += int(out[&"gold"])
		roots += int(out[&"roots"])
	assert_eq(roots, 8000, "roots are not scaled")
	assert_near(gold / 4000.0, 2.5, 0.05, "gold scales by x1.25 on average")


func test_block_mix_shifts_with_depth() -> void:
	var layer := LayerData.new()
	layer.start_depth = 0
	layer.end_depth = 99
	layer.block_pool = [_block(&"soft", 1.0), _block(&"hard", 1.0)] as Array[BlockData]
	layer.block_weights = [90.0, 10.0] as Array[float]
	layer.block_weights_bottom = [10.0, 90.0] as Array[float]
	assert_near(layer.get_weight_at(0, 0.0), 90.0)
	assert_near(layer.get_weight_at(0, 50.0), 50.0)
	assert_near(layer.get_weight_at(1, 100.0), 90.0)
	var selector := BlockSelector.new([layer] as Array[LayerData])
	var rng := Rng.new(11)
	var hard_top := 0
	var hard_bottom := 0
	for i in 2000:
		if selector.pick_block(1.0, rng).id == &"hard":
			hard_top += 1
		if selector.pick_block(99.0, rng).id == &"hard":
			hard_bottom += 1
	assert_true(hard_top < 400, "mostly soft at the top (%d hard)" % hard_top)
	assert_true(hard_bottom > 1600, "mostly hard at the bottom (%d hard)" % hard_bottom)


func test_empty_bottom_weights_keep_the_mix() -> void:
	var layer := LayerData.new()
	layer.block_pool = [_block(&"a", 1.0)] as Array[BlockData]
	layer.block_weights = [3.0] as Array[float]
	assert_near(layer.get_weight_at(0, 80.0), 3.0)


func _sawtooth_upgrade() -> UpgradeData:
	var u := UpgradeData.new()
	u.id = &"pick"
	u.stat = "dig_power"
	u.effect_per_level = 0.15
	u.effect_compounds = true
	u.milestone_every = 10
	u.milestone_multiplier = 2.0
	return u


func _power_at(u: UpgradeData, level: int) -> float:
	var base := MinerBaseStatsData.new()
	base.dig_power = 5.0
	return MinerStats.from_base(base, u.modifiers_for_level(level)).dig_power


func test_every_level_is_at_least_15_percent() -> void:
	var u := _sawtooth_upgrade()
	for level in range(0, 30):
		var gain := _power_at(u, level + 1) / _power_at(u, level)
		assert_true(gain >= 1.15 - 0.0001, "level %d -> %d gains x%.3f" % [level, level + 1, gain])


func test_every_tenth_level_doubles() -> void:
	var u := _sawtooth_upgrade()
	assert_near(_power_at(u, 10) / _power_at(u, 9), 2.0 * 1.15, 0.0001)
	assert_eq(u.milestone_count(9), 0)
	assert_eq(u.milestone_count(10), 1)
	assert_eq(u.milestone_count(25), 2)
	assert_true(u.next_is_milestone(9))
	assert_false(u.next_is_milestone(10))


func test_preview_includes_milestone_jump() -> void:
	var u := _sawtooth_upgrade()
	var state := MineState.new()
	state.upgrade_levels[&"pick"] = 9
	var service := UpgradeService.new([u] as Array[UpgradeData], state)
	var base := MinerBaseStatsData.new()
	base.dig_power = 5.0
	var now := MinerStats.from_base(base, service.collect_modifiers()).dig_power
	var next := service.preview_stats(base, &"pick").dig_power
	assert_near(next / now, 2.3, 0.0001)


func test_hits_to_break() -> void:
	assert_eq(MiningService.hits_to_break(10.0, _stats(5.0)), 2)
	assert_eq(MiningService.hits_to_break(11.0, _stats(5.0)), 3)
	assert_eq(MiningService.hits_to_break(3.0, _stats(5.0)), 1, "breakpoint: one hit")
	assert_near(MiningService.expected_time_to_break(_block(&"r", 10.0), _stats(5.0), 30.0), 3.0)


func test_pace_meter() -> void:
	var p := PaceMeter.new(30.0)
	assert_near(p.metres_per_minute(), 0.0)
	for i in 61:
		p.record(float(i), float(i) * 0.25)  # 0.25 m/s = 15 m/min
	assert_near(p.metres_per_minute(), 15.0, 0.001)
	assert_true(p.span() <= 31.0, "window is bounded")
	p.record(61.0, 0.0)  # knocked back: restart
	assert_near(p.metres_per_minute(), 0.0)


func test_pickaxe_look_tiers() -> void:
	var look: ToolLookData = load("res://resources/balance/pickaxe_look.tres")
	assert_true(look.max_tier() >= 4, "at least five looks")
	assert_eq(look.tier_names.size(), look.head_colors.size(), "a name per look")
	assert_eq(look.clamp_tier(99), look.max_tier())
	assert_true(look.head_color(0) != look.head_color(1), "tiers look different")
	assert_eq(look.tier_for_level(9), 0)
	assert_eq(look.tier_for_level(10), 1)
	var weapon: ToolLookData = load("res://resources/balance/weapon_look.tres")
	assert_eq(weapon.upgrade_id, &"weapon_forging")
	assert_eq(weapon.tier_for_level(5), 1)
	assert_eq(weapon.tier_names.size(), weapon.head_colors.size())


func test_weapon_forging_makes_the_boss_easier() -> void:
	var u: UpgradeData = load("res://resources/upgrades/weapon_forging.tres")
	var boss: BossData = load("res://resources/bosses/burrowing_golem.tres")
	var balance: CombatBalanceData = load("res://resources/balance/combat_balance.tres")
	var base: MinerBaseStatsData = load("res://resources/balance/miner_base_stats.tres")
	var weak := MinerStats.from_base(base)
	var strong := MinerStats.from_base(base, u.modifiers_for_level(5))
	assert_near(strong.damage / weak.damage, pow(1.15, 5), 0.0001)
	assert_true(CombatService.estimate_difficulty(strong, strong.max_life, boss, balance) <= CombatService.estimate_difficulty(weak, weak.max_life, boss, balance), "stronger blade never makes the boss harder")

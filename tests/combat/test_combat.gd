extends TestCase
## Combat, XP, encounters and the boss gate (GAME_DESIGN §8, §9, §11, §17 M3;
## TECHNICAL_DESIGN §13 combat tests).


func _balance(recovery: float = 5.0) -> CombatBalanceData:
	var b := CombatBalanceData.new()
	b.armor_constant = 100.0
	b.recovery_seconds = recovery
	return b


func _gold() -> ResourceTypeData:
	var r := ResourceTypeData.new()
	r.id = &"gold"
	return r


func _table(amount: int) -> LootTableData:
	var e := LootEntryData.new()
	e.resource = _gold()
	e.min_quantity = amount
	e.max_quantity = amount
	var t := LootTableData.new()
	t.entries = [e] as Array[LootEntryData]
	return t


func _enemy(life: float, damage: float, interval: float = 1.0, xp: int = 5, gold: int = 1) -> EnemyData:
	var e := EnemyData.new()
	e.id = &"test_enemy"
	e.max_life = life
	e.damage = damage
	e.attack_interval = interval
	e.xp_reward = xp
	e.loot_table = _table(gold)
	return e


func _boss(life: float, damage: float) -> BossData:
	var b := BossData.new()
	b.id = &"test_boss"
	b.display_name = "Test Boss"
	b.max_life = life
	b.damage = damage
	b.attack_interval = 1.0
	b.xp_reward = 50
	b.loot_table = _table(10)
	b.reward_table = _table(100)
	return b


func _stats(damage: float = 10.0, attack_speed: float = 1.0, life: float = 100.0, regen: float = 0.0) -> MinerStats:
	var s := MinerStats.new()
	s.dig_power = 100.0
	s.dig_hits_per_second = 10.0
	s.damage = damage
	s.attack_speed = attack_speed
	s.crit_chance = 0.0
	s.crit_multiplier = 1.0
	s.max_life = life
	s.armor = 0.0
	s.life_regen = regen
	return s


func _block() -> BlockData:
	var b := BlockData.new()
	b.id = &"dirt"
	b.max_health = 1.0
	b.loot_table = _table(1)
	return b


func _layers(enemy: EnemyData, interval: int, boss: BossData = null) -> Array[LayerData]:
	var a := LayerData.new()
	a.id = &"a"
	a.start_depth = 0
	a.end_depth = 19
	a.block_pool = [_block()] as Array[BlockData]
	if enemy != null:
		a.enemy_pool = [enemy] as Array[EnemyData]
	a.encounter_interval_blocks = interval
	a.boss = boss
	var b := LayerData.new()
	b.id = &"b"
	b.start_depth = 20
	b.end_depth = 99
	b.block_pool = [_block()] as Array[BlockData]
	b.encounter_interval_blocks = 0
	return [a, b] as Array[LayerData]


func _sim(layers: Array[LayerData], stats: MinerStats, balance: CombatBalanceData = null) -> RunSimulation:
	return RunSimulation.new(MineState.new(), stats, BlockSelector.new(layers), Rng.new(7),
		balance if balance != null else _balance(), XpCurveData.new())


# --- Formulas -------------------------------------------------------------

func test_armor_mitigation() -> void:
	var b := _balance()
	assert_near(CombatService.mitigate(10.0, 0.0, b), 10.0)
	assert_near(CombatService.mitigate(10.0, 100.0, b), 5.0)


func test_encounter_victory_and_timers() -> void:
	var state := MineState.new()
	state.miner_life = 100.0
	var enc := CombatEncounter.new(_enemy(30.0, 1.0))
	var outcome := CombatEncounter.Outcome.ONGOING
	var steps := 0
	while outcome == CombatEncounter.Outcome.ONGOING and steps < 1000:
		outcome = enc.step(0.05, _stats(10.0, 1.0), state, _balance(), Rng.new(1))
		steps += 1
	assert_eq(outcome, CombatEncounter.Outcome.VICTORY)
	assert_near(enc.elapsed, 3.0, 0.051, "3 hits at 1 attack/s")


func test_miner_strikes_first_on_tie() -> void:
	var state := MineState.new()
	state.miner_life = 1.0
	var enc := CombatEncounter.new(_enemy(10.0, 50.0, 1.0))
	var outcome := CombatEncounter.Outcome.ONGOING
	while outcome == CombatEncounter.Outcome.ONGOING:
		outcome = enc.step(0.05, _stats(10.0, 1.0), state, _balance(), Rng.new(1))
	assert_eq(outcome, CombatEncounter.Outcome.VICTORY)


func test_too_strong_enemy_defeats_miner() -> void:
	var state := MineState.new()
	state.miner_life = 20.0
	var enc := CombatEncounter.new(_enemy(1000.0, 10.0, 1.0))
	var outcome := CombatEncounter.Outcome.ONGOING
	while outcome == CombatEncounter.Outcome.ONGOING:
		outcome = enc.step(0.05, _stats(1.0, 1.0, 20.0), state, _balance(), Rng.new(1))
	assert_eq(outcome, CombatEncounter.Outcome.DEFEAT)
	assert_near(state.miner_life, 0.0)


func test_difficulty_preview() -> void:
	var b := _balance()
	var strong := _stats(50.0, 2.0, 200.0)
	assert_eq(CombatService.estimate_difficulty(strong, 200.0, _enemy(100.0, 5.0), b), CombatService.Difficulty.EASY)
	var weak := _stats(1.0, 1.0, 10.0)
	assert_eq(CombatService.estimate_difficulty(weak, 10.0, _enemy(100.0, 5.0), b), CombatService.Difficulty.DANGEROUS)


# --- XP -------------------------------------------------------------------

func test_level_up_at_threshold_awards_points_once() -> void:
	var curve := XpCurveData.new()
	curve.base_xp = 10.0
	curve.growth = 2.0
	var s := MineState.new()
	assert_eq(XpService.add_xp(s, 9, curve), 0)
	assert_eq(s.level, 1)
	assert_eq(XpService.add_xp(s, 1, curve), 1, "exactly at 10")
	assert_eq(s.level, 2)
	assert_eq(s.xp, 0)
	assert_eq(s.talent_points, 1)
	# 20 for level 3, 40 for level 4: 65 XP = two levels + 5
	assert_eq(XpService.add_xp(s, 65, curve), 2)
	assert_eq(s.level, 4)
	assert_eq(s.xp, 5)
	assert_eq(s.talent_points, 3)


# --- Run simulation -------------------------------------------------------

func test_encounter_pauses_mining_and_resumes_after_victory() -> void:
	var sim := _sim(_layers(_enemy(30.0, 1.0), 5), _stats(10.0, 1.0))
	var started := [0]
	sim.encounter_started.connect(func(_e: CombatEncounter) -> void: started[0] += 1)
	sim.advance(0.5)  # 10 hits/s, 1 hp blocks: 5 blocks -> encounter
	assert_eq(sim.mode, RunSimulation.Mode.COMBAT)
	var blocks := sim.state.blocks_broken
	sim.advance(1.0)
	assert_eq(sim.state.blocks_broken, blocks, "no mining during combat")
	sim.advance(2.1)
	assert_eq(sim.mode, RunSimulation.Mode.MINING, "victory after 3 hits")
	sim.advance(0.3)
	assert_true(sim.state.blocks_broken > blocks, "mining resumed")
	assert_eq(started[0], 1)


func test_victory_rewards_exactly_once() -> void:
	var sim := _sim(_layers(_enemy(10.0, 1.0, 1.0, 7, 50), 1000), _stats(10.0, 1.0))
	var ends := [0]
	sim.encounter_ended.connect(func(_e: CombatEncounter, _v: bool, _d: Dictionary) -> void: ends[0] += 1)
	var gold_before := sim.state.wallet.get_amount(&"gold")
	sim._start_encounter(sim.state.current_layer.enemy_pool[0])
	sim.advance(3.0)
	assert_eq(ends[0], 1)
	assert_eq(sim.state.xp, 7)
	# 50 from the enemy plus 1 per block mined after the fight.
	var mined := sim.state.blocks_broken
	assert_eq(sim.state.wallet.get_amount(&"gold") - gold_before, 50 + mined)


func test_unbeatable_enemy_blocks_progress() -> void:
	var sim := _sim(_layers(_enemy(100000.0, 50.0), 3), _stats(1.0, 1.0, 100.0), _balance(2.0))
	sim.advance(600.0)
	assert_near(sim.state.depth, 3.0, 0.001, "never passes the enemy")
	assert_true(sim.mode != RunSimulation.Mode.MINING, "fighting or recovering, not mining past it")


func test_regular_defeat_recovers_and_retries_without_losses() -> void:
	var sim := _sim(_layers(_enemy(100000.0, 200.0), 2), _stats(1.0, 1.0, 100.0), _balance(5.0))
	sim.advance(0.2)
	assert_eq(sim.mode, RunSimulation.Mode.COMBAT)
	var gold := sim.state.wallet.get_amount(&"gold")
	var depth := sim.state.depth
	sim.advance(1.0)
	assert_eq(sim.mode, RunSimulation.Mode.RECOVERING)
	assert_eq(sim.state.wallet.get_amount(&"gold"), gold, "nothing lost")
	assert_near(sim.state.depth, depth, 0.001, "no knockback by default")
	sim.advance(5.0)
	assert_eq(sim.mode, RunSimulation.Mode.COMBAT, "fights the same enemy again")
	assert_near(sim.state.miner_life, 100.0, 0.001, "life refilled after recovery")


func test_closed_gate_starts_new_pass_in_same_biome() -> void:
	var sim := _sim(_layers(null, 0, _boss(10.0, 1.0)), _stats())
	var reasons: Array = []
	sim.pass_started.connect(func(l: LayerData, _n: int, r: RunSimulation.PassReason) -> void: reasons.append([l.id, r]))
	sim.advance(10.0)
	assert_true(sim.state.max_depth >= 20.0, "reached the gate")
	assert_true(sim.state.depth < 20.0, "back up for a new pass")
	assert_true(sim.at_gate(), "boss can be challenged from this biome now")
	assert_eq(sim.state.current_layer.id, &"a", "still in the gated biome")
	assert_true(reasons.size() >= 1)
	assert_eq(reasons[0], [&"a", RunSimulation.PassReason.GATE_CLOSED])
	assert_true(int(sim.state.route.passes[&"a"]) >= 2)
	var gold := sim.state.wallet.get_amount(&"gold")
	sim.advance(2.0)
	assert_true(sim.state.wallet.get_amount(&"gold") > gold, "keeps farming")


func test_boss_only_when_player_chooses_and_at_gate() -> void:
	var sim := _sim(_layers(null, 0, _boss(10.0, 1.0)), _stats())
	assert_false(sim.challenge_boss(), "gate not reached yet")
	sim.advance(10.0)
	assert_eq(sim.mode, RunSimulation.Mode.MINING, "never starts on its own")
	assert_true(sim.challenge_boss())
	assert_eq(sim.mode, RunSimulation.Mode.COMBAT)
	assert_true(sim.encounter.is_boss())


func test_boss_victory_unlocks_next_layer() -> void:
	var sim := _sim(_layers(null, 0, _boss(10.0, 1.0)), _stats())
	var unlocked := [null]
	sim.boss_defeated.connect(func(_b: BossData, l: LayerData) -> void: unlocked[0] = l)
	sim.advance(10.0)
	var gold := sim.state.wallet.get_amount(&"gold")
	sim.challenge_boss()
	sim.advance(1.05)
	assert_true(sim.state.is_boss_defeated(&"test_boss"))
	assert_eq((unlocked[0] as LayerData).id, &"b")
	assert_true(sim.state.wallet.get_amount(&"gold") >= gold + 110, "loot + guaranteed reward")
	sim.advance(2.0)
	assert_true(sim.state.depth > 20.0, "digs past the old gate")
	assert_eq(sim.state.current_layer.id, &"b")
	assert_eq(sim.gate_boss(), null)


func test_boss_defeat_keeps_everything_and_gate_stays() -> void:
	var sim := _sim(_layers(null, 0, _boss(100000.0, 500.0)), _stats(1.0, 1.0, 100.0), _balance(3.0))
	sim.advance(10.0)
	var gold := sim.state.wallet.get_amount(&"gold")
	sim.challenge_boss()
	sim.advance(1.5)
	assert_eq(sim.mode, RunSimulation.Mode.RECOVERING)
	assert_true(sim.state.wallet.get_amount(&"gold") >= gold, "nothing lost")
	sim.advance(3.5)
	assert_eq(sim.mode, RunSimulation.Mode.MINING, "back to farming, no automatic retry")
	assert_true(sim.at_gate())
	assert_false(sim.state.is_boss_defeated(&"test_boss"))


func test_old_save_past_gate_is_clamped() -> void:
	var state := MineState.new()
	state.depth = 4000.0
	var sim := RunSimulation.new(state, _stats(), BlockSelector.new(_layers(null, 0, _boss(10.0, 1.0))), Rng.new(1), _balance(), XpCurveData.new())
	assert_true(sim.state.depth <= 20.0, "back inside the unlocked biome")
	assert_eq(sim.state.current_layer.id, &"a")
	assert_true(sim.at_gate())


func test_shipped_combat_content_is_valid() -> void:
	var surface := load("res://resources/layers/surface.tres") as LayerData
	assert_true(surface.boss != null, "surface has a boss")
	# Tim (4 Dec 2026): no small monsters for now, only bosses. The
	# encounter code stays for later use (encounter_interval_blocks = 0).
	for path in ["res://resources/layers/surface.tres", "res://resources/layers/stone_depths.tres"]:
		var layer := load(path) as LayerData
		assert_eq(layer.encounter_interval_blocks, 0, "%s has no regular encounters" % layer.id)
	assert_eq(surface.enemy_weights.size(), surface.enemy_pool.size())
	# Until gear (M4) and talents (M5) exist, nothing raises combat stats,
	# so the boss must be beatable with base stats.
	var stats := MinerStats.from_base(load("res://resources/balance/miner_base_stats.tres"))
	var balance := load("res://resources/balance/combat_balance.tres") as CombatBalanceData
	var d := CombatService.estimate_difficulty(stats, stats.max_life, surface.boss, balance)
	assert_true(d != CombatService.Difficulty.DANGEROUS, "boss beatable at base stats")
	for e in surface.enemy_pool:
		assert_eq(CombatService.estimate_difficulty(stats, stats.max_life, e, balance), CombatService.Difficulty.EASY, "%s easy at base" % e.id)


func test_blocks_until_encounter_predicts_the_fight() -> void:
	var sim := _sim(_layers(_enemy(30.0, 1.0), 4), _stats())
	assert_eq(sim.blocks_until_encounter(), 4)
	var predicted := sim.blocks_until_encounter()
	var broken_at_start := [0]
	sim.encounter_started.connect(func(_e: CombatEncounter) -> void: broken_at_start[0] = sim.state.blocks_broken)
	sim.advance(1.0)
	assert_eq(broken_at_start[0], predicted, "fight starts after the marked block")
	assert_eq(sim.blocks_until_encounter(), 4, "counter reset for the next one")
	var none := _sim(_layers(null, 0), _stats())
	assert_eq(none.blocks_until_encounter(), -1)

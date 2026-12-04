extends TestCase
## Upgrade costs and purchases (TECHNICAL_DESIGN §13 progression tests).


func _res(id: StringName) -> ResourceTypeData:
	var r := ResourceTypeData.new()
	r.id = id
	return r


func _cost(id: StringName, base: float, growth: float, start: int = 0) -> UpgradeCostData:
	var c := UpgradeCostData.new()
	c.resource = _res(id)
	c.base_amount = base
	c.growth = growth
	c.start_level = start
	return c


func _power_upgrade(max_level: int = 0) -> UpgradeData:
	var u := UpgradeData.new()
	u.id = &"power"
	u.stat = "dig_power"
	u.effect_kind = StatModifier.Kind.FLAT
	u.effect_per_level = 1.0
	u.costs = [_cost(&"gold", 10.0, 2.0), _cost(&"copper", 3.0, 1.0, 2)] as Array[UpgradeCostData]
	u.max_level = max_level
	return u


func _service(u: UpgradeData) -> UpgradeService:
	var list: Array[UpgradeData] = [u]
	return UpgradeService.new(list, MineState.new())


func test_cost_grows_per_level() -> void:
	var u := _power_upgrade()
	assert_eq(u.cost_for_level(0), {&"gold": 10})
	assert_eq(u.cost_for_level(1), {&"gold": 20})
	assert_eq(u.cost_for_level(3), {&"gold": 80, &"copper": 3})


func test_cannot_buy_without_resources() -> void:
	var s := _service(_power_upgrade())
	assert_eq(s.purchase(&"power"), UpgradeService.Status.CANNOT_AFFORD)
	assert_eq(s.get_level(&"power"), 0)


func test_purchase_spends_and_levels_up_once() -> void:
	var s := _service(_power_upgrade())
	s.state.wallet.add(&"gold", 25)
	var fired := [0]
	s.upgrade_purchased.connect(func(_u: UpgradeData, _l: int) -> void: fired[0] += 1)
	assert_eq(s.purchase(&"power"), UpgradeService.Status.OK)
	assert_eq(s.get_level(&"power"), 1)
	assert_eq(s.state.wallet.get_amount(&"gold"), 15)
	assert_eq(fired[0], 1)


func test_multi_resource_cost_is_all_or_nothing() -> void:
	var s := _service(_power_upgrade())
	s.state.upgrade_levels[&"power"] = 2
	s.state.wallet.add(&"gold", 1000)
	assert_eq(s.purchase(&"power"), UpgradeService.Status.CANNOT_AFFORD, "needs copper too")
	assert_eq(s.state.wallet.get_amount(&"gold"), 1000)


func test_max_level_blocks_purchase() -> void:
	var s := _service(_power_upgrade(1))
	s.state.wallet.add(&"gold", 1000)
	assert_eq(s.purchase(&"power"), UpgradeService.Status.OK)
	assert_eq(s.purchase(&"power"), UpgradeService.Status.MAXED)
	assert_eq(s.get_level(&"power"), 1)


func test_unlock_depth() -> void:
	var u := _power_upgrade()
	u.unlock_depth = 50.0
	var s := _service(u)
	s.state.wallet.add(&"gold", 1000)
	assert_eq(s.check(&"power"), UpgradeService.Status.LOCKED)
	s.state.depth = 60.0
	s.state.depth = 0.0  # unlock uses the deepest point reached
	assert_eq(s.check(&"power"), UpgradeService.Status.OK)


func test_unknown_upgrade() -> void:
	var s := _service(_power_upgrade())
	assert_eq(s.purchase(&"nope"), UpgradeService.Status.UNKNOWN)


func test_modifiers_reflect_levels() -> void:
	var s := _service(_power_upgrade())
	s.state.upgrade_levels[&"power"] = 3
	var stats := MinerStats.from_base(MinerBaseStatsData.new(), s.collect_modifiers())
	assert_near(stats.dig_power, MinerBaseStatsData.new().dig_power + 3.0)


func test_upgrades_measurably_change_mining_rate() -> void:
	# GAME_DESIGN §17 M2 acceptance: upgrades measurably change mining rate.
	var block := BlockData.new()
	block.id = &"rock"
	block.max_health = 20.0
	var layer := LayerData.new()
	layer.block_pool = [block] as Array[BlockData]
	var layers: Array[LayerData] = [layer]
	var base := MinerBaseStatsData.new()
	base.crit_dig_chance = 0.0
	base.dig_power = 5.0
	base.dig_hits_per_second = 2.0

	var before_state := MineState.new()
	var before := MiningRun.new(before_state, MinerStats.from_base(base), BlockSelector.new(layers), Rng.new(1))
	before.advance(60.0)

	var u := _power_upgrade()
	var list: Array[UpgradeData] = [u]
	var after_state := MineState.new()
	var service := UpgradeService.new(list, after_state)
	after_state.upgrade_levels[&"power"] = 5  # 5 + 5 = 10 power: 2 hits per block instead of 4
	var after := MiningRun.new(after_state, MinerStats.from_base(base, service.collect_modifiers()), BlockSelector.new(layers), Rng.new(1))
	after.advance(60.0)

	assert_eq(before_state.blocks_broken, 30)
	assert_eq(after_state.blocks_broken, 60)


func test_shipped_upgrades_are_valid() -> void:
	var ids := {}
	for file in DirAccess.get_files_at("res://resources/upgrades"):
		if not file.ends_with(".tres"):
			continue
		var u := load("res://resources/upgrades/" + file) as UpgradeData
		assert_true(u != null, file)
		assert_false(ids.has(u.id), "duplicate upgrade id %s" % u.id)
		ids[u.id] = true
		assert_eq(String(u.id), file.get_basename(), "id matches file name")
		assert_true(u.get_stat_id() in StatIds.ALL, "%s stat" % u.id)
		assert_false(u.costs.is_empty(), "%s has costs" % u.id)
		assert_false(u.cost_for_level(0).is_empty(), "%s level 1 costs something" % u.id)
	assert_true(ids.has(&"pickaxe_head") and ids.has(&"sharpening_station"))

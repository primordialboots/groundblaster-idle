extends TestCase
## TECHNICAL_DESIGN §5.3 order: base, flat, additive %, multiplicative.


func test_no_modifiers_returns_base() -> void:
	var mods: Array[StatModifier] = []
	assert_near(StatCalculator.final_value(5.0, StatIds.DIG_POWER, mods), 5.0)


func test_order_flat_then_percent_then_multiply() -> void:
	var mods: Array[StatModifier] = [
		StatModifier.new(StatIds.DIG_POWER, StatModifier.Kind.MULTIPLY, 0.5),
		StatModifier.new(StatIds.DIG_POWER, StatModifier.Kind.ADD_PERCENT, 0.1),
		StatModifier.new(StatIds.DIG_POWER, StatModifier.Kind.FLAT, 5.0),
		StatModifier.new(StatIds.DIG_POWER, StatModifier.Kind.ADD_PERCENT, 0.1),
	]
	# (10 + 5) * (1 + 0.2) * 1.5 = 27
	assert_near(StatCalculator.final_value(10.0, StatIds.DIG_POWER, mods), 27.0)


func test_multipliers_compound() -> void:
	var mods: Array[StatModifier] = [
		StatModifier.new(StatIds.DIG_POWER, StatModifier.Kind.MULTIPLY, 1.0),
		StatModifier.new(StatIds.DIG_POWER, StatModifier.Kind.MULTIPLY, 1.0),
	]
	assert_near(StatCalculator.final_value(2.0, StatIds.DIG_POWER, mods), 8.0)


func test_modifiers_only_touch_their_stat() -> void:
	var mods: Array[StatModifier] = [StatModifier.new(StatIds.DIG_POWER, StatModifier.Kind.FLAT, 3.0)]
	var base := MinerBaseStatsData.new()
	var stats := MinerStats.from_base(base, mods)
	assert_near(stats.dig_power, base.dig_power + 3.0)
	assert_near(stats.dig_hits_per_second, base.dig_hits_per_second)


func test_dig_speed_never_drops_to_zero() -> void:
	var mods: Array[StatModifier] = [StatModifier.new(StatIds.DIG_HITS_PER_SECOND, StatModifier.Kind.ADD_PERCENT, -5.0)]
	var stats := MinerStats.from_base(MinerBaseStatsData.new(), mods)
	assert_true(stats.dig_hits_per_second >= MinerStats.MIN_HITS_PER_SECOND)

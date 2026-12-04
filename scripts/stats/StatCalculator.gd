class_name StatCalculator
extends RefCounted
## The single stat formula used by active play and (later) offline simulation.
## Order (TECHNICAL_DESIGN §5.3):
##   final = (base + sum(FLAT)) * (1 + sum(ADD_PERCENT)) * product(1 + MULTIPLY)
## then the clamps enforced by MinerStats' setters.


static func final_value(base_value: float, stat: StringName, modifiers: Array[StatModifier]) -> float:
	var flat := 0.0
	var add_percent := 0.0
	var multiplier := 1.0
	for m in modifiers:
		if m.stat != stat:
			continue
		match m.kind:
			StatModifier.Kind.FLAT:
				flat += m.value
			StatModifier.Kind.ADD_PERCENT:
				add_percent += m.value
			StatModifier.Kind.MULTIPLY:
				multiplier *= 1.0 + m.value
	return (base_value + flat) * maxf(1.0 + add_percent, 0.0) * maxf(multiplier, 0.0)


## Writes final values for every stat into stats.
static func apply(base: MinerBaseStatsData, modifiers: Array[StatModifier], stats: MinerStats) -> void:
	stats.dig_power = final_value(base.dig_power, StatIds.DIG_POWER, modifiers)
	stats.dig_hits_per_second = final_value(base.dig_hits_per_second, StatIds.DIG_HITS_PER_SECOND, modifiers)
	stats.crit_dig_chance = final_value(base.crit_dig_chance, StatIds.CRIT_DIG_CHANCE, modifiers)
	stats.crit_dig_multiplier = final_value(base.crit_dig_multiplier, StatIds.CRIT_DIG_MULTIPLIER, modifiers)

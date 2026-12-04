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


## Writes final values for every stat into stats, then emits stats.changed once.
static func apply(base: MinerBaseStatsData, modifiers: Array[StatModifier], stats: MinerStats) -> void:
	for stat in StatIds.ALL:
		stats.set_stat(stat, final_value(float(base.get(String(stat))), stat, modifiers))
	stats.notify_changed()

class_name MinerStats
extends RefCounted
## Final mining stats used by MiningService. Computed by StatCalculator from
## MinerBaseStatsData plus modifiers (upgrades now; gear and talents later).

signal changed

const MIN_HITS_PER_SECOND := 0.01

var dig_power: float = 1.0:
	set(value):
		dig_power = maxf(value, 0.0)
		changed.emit()
var dig_hits_per_second: float = 1.0:
	set(value):
		dig_hits_per_second = maxf(value, MIN_HITS_PER_SECOND)
		changed.emit()
var crit_dig_chance: float = 0.0:
	set(value):
		crit_dig_chance = clampf(value, 0.0, 1.0)
		changed.emit()
var crit_dig_multiplier: float = 1.0:
	set(value):
		crit_dig_multiplier = maxf(value, 1.0)
		changed.emit()


static func from_base(base: MinerBaseStatsData, modifiers: Array[StatModifier] = []) -> MinerStats:
	var stats := MinerStats.new()
	StatCalculator.apply(base, modifiers, stats)
	return stats


func get_stat(stat: StringName) -> float:
	match stat:
		StatIds.DIG_POWER:
			return dig_power
		StatIds.DIG_HITS_PER_SECOND:
			return dig_hits_per_second
		StatIds.CRIT_DIG_CHANCE:
			return crit_dig_chance
		StatIds.CRIT_DIG_MULTIPLIER:
			return crit_dig_multiplier
	push_error("MinerStats: unknown stat %s" % stat)
	return 0.0


func seconds_per_hit() -> float:
	return 1.0 / dig_hits_per_second


## Average damage per hit including crits; for estimates and offline batching.
func expected_damage_per_hit() -> float:
	return dig_power * (1.0 + crit_dig_chance * (crit_dig_multiplier - 1.0))

class_name MinerStats
extends RefCounted
## Final mining stats used by MiningService.
## Milestone 1 holds base values only; modifiers (TECHNICAL_DESIGN §5.3)
## from upgrades, gear and talents are added in Milestone 2+.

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


static func from_base(base: MinerBaseStatsData) -> MinerStats:
	var stats := MinerStats.new()
	stats.dig_power = base.dig_power
	stats.dig_hits_per_second = base.dig_hits_per_second
	stats.crit_dig_chance = base.crit_dig_chance
	stats.crit_dig_multiplier = base.crit_dig_multiplier
	return stats


func seconds_per_hit() -> float:
	return 1.0 / dig_hits_per_second


## Average damage per hit including crits; for estimates and offline batching.
func expected_damage_per_hit() -> float:
	return dig_power * (1.0 + crit_dig_chance * (crit_dig_multiplier - 1.0))

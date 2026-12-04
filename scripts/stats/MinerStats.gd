class_name MinerStats
extends RefCounted
## Final miner stats used by MiningService and CombatService. Computed by
## StatCalculator from MinerBaseStatsData plus modifiers (upgrades now; gear
## and talents later). Property names match StatIds.

signal changed

const MIN_HITS_PER_SECOND := 0.01
const MIN_ATTACK_SPEED := 0.01

# Mining
var dig_power: float = 1.0
var dig_hits_per_second: float = 1.0
var crit_dig_chance: float = 0.0
var crit_dig_multiplier: float = 1.0
# Combat
var damage: float = 1.0
var attack_speed: float = 1.0
var crit_chance: float = 0.0
var crit_multiplier: float = 1.0
var max_life: float = 1.0
var armor: float = 0.0
var life_regen: float = 0.0
# Exploration
var lantern_range: float = 1.0


static func from_base(base: MinerBaseStatsData, modifiers: Array[StatModifier] = []) -> MinerStats:
	var stats := MinerStats.new()
	StatCalculator.apply(base, modifiers, stats)
	return stats


## Sets one stat with its clamp. Does not emit `changed` (see notify_changed).
func set_stat(stat: StringName, value: float) -> void:
	match stat:
		StatIds.DIG_HITS_PER_SECOND:
			value = maxf(value, MIN_HITS_PER_SECOND)
		StatIds.ATTACK_SPEED:
			value = maxf(value, MIN_ATTACK_SPEED)
		StatIds.CRIT_DIG_CHANCE, StatIds.CRIT_CHANCE:
			value = clampf(value, 0.0, 1.0)
		StatIds.CRIT_DIG_MULTIPLIER, StatIds.CRIT_MULTIPLIER:
			value = maxf(value, 1.0)
		StatIds.MAX_LIFE, StatIds.LANTERN_RANGE:
			value = maxf(value, 1.0)
		_:
			value = maxf(value, 0.0)
	if not stat in StatIds.ALL:
		push_error("MinerStats: unknown stat %s" % stat)
		return
	set(String(stat), value)


func get_stat(stat: StringName) -> float:
	if not stat in StatIds.ALL:
		push_error("MinerStats: unknown stat %s" % stat)
		return 0.0
	return get(String(stat))


func notify_changed() -> void:
	changed.emit()


func seconds_per_hit() -> float:
	return 1.0 / dig_hits_per_second


## Average damage per hit including crits; for estimates and offline batching.
func expected_damage_per_hit() -> float:
	return dig_power * (1.0 + crit_dig_chance * (crit_dig_multiplier - 1.0))


func seconds_per_attack() -> float:
	return 1.0 / attack_speed


## Average combat damage per attack including crits, before enemy armor.
func expected_attack_damage() -> float:
	return damage * (1.0 + crit_chance * (crit_multiplier - 1.0))

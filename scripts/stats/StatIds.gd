class_name StatIds
extends RefCounted
## Stable ids for every stat a modifier can target. Each id is also the
## property name on MinerStats and MinerBaseStatsData.

const DIG_POWER := &"dig_power"
const DIG_HITS_PER_SECOND := &"dig_hits_per_second"
const CRIT_DIG_CHANCE := &"crit_dig_chance"
const CRIT_DIG_MULTIPLIER := &"crit_dig_multiplier"
const DAMAGE := &"damage"
const ATTACK_SPEED := &"attack_speed"
const CRIT_CHANCE := &"crit_chance"
const CRIT_MULTIPLIER := &"crit_multiplier"
const MAX_LIFE := &"max_life"
const ARMOR := &"armor"
const LIFE_REGEN := &"life_regen"
## Tunnel Map rows lit ahead (the Lantern, GAME_DESIGN §6).
const LANTERN_RANGE := &"lantern_range"

const ALL: Array[StringName] = [
	DIG_POWER, DIG_HITS_PER_SECOND, CRIT_DIG_CHANCE, CRIT_DIG_MULTIPLIER,
	DAMAGE, ATTACK_SPEED, CRIT_CHANCE, CRIT_MULTIPLIER, MAX_LIFE, ARMOR, LIFE_REGEN,
	LANTERN_RANGE,
]

const DISPLAY_NAMES := {
	DIG_POWER: "Dig Power",
	DIG_HITS_PER_SECOND: "Dig Speed",
	CRIT_DIG_CHANCE: "Critical Dig Chance",
	CRIT_DIG_MULTIPLIER: "Critical Dig Damage",
	DAMAGE: "Damage",
	ATTACK_SPEED: "Attack Speed",
	CRIT_CHANCE: "Critical Chance",
	CRIT_MULTIPLIER: "Critical Damage",
	MAX_LIFE: "Max Life",
	ARMOR: "Armor",
	LIFE_REGEN: "Life Regeneration",
	LANTERN_RANGE: "Lantern Range",
}


static func display_name(stat: StringName) -> String:
	return DISPLAY_NAMES.get(stat, String(stat))


## Formats a final stat value for the UI.
static func format_value(stat: StringName, value: float) -> String:
	match stat:
		DIG_HITS_PER_SECOND:
			return "%.2f hits/s" % value
		ATTACK_SPEED:
			return "%.2f /s" % value
		LANTERN_RANGE:
			return "%d row%s" % [int(roundf(value)), "" if int(roundf(value)) == 1 else "s"]
		LIFE_REGEN:
			return "%.1f /s" % value
		CRIT_DIG_CHANCE, CRIT_CHANCE:
			return "%.1f%%" % (value * 100.0)
		CRIT_DIG_MULTIPLIER, CRIT_MULTIPLIER:
			return "x%.2f" % value
		_:
			return "%.1f" % value if not is_equal_approx(value, roundf(value)) else "%d" % int(roundf(value))

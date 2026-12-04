class_name StatIds
extends RefCounted
## Stable ids for every stat a modifier can target.

const DIG_POWER := &"dig_power"
const DIG_HITS_PER_SECOND := &"dig_hits_per_second"
const CRIT_DIG_CHANCE := &"crit_dig_chance"
const CRIT_DIG_MULTIPLIER := &"crit_dig_multiplier"

const ALL: Array[StringName] = [DIG_POWER, DIG_HITS_PER_SECOND, CRIT_DIG_CHANCE, CRIT_DIG_MULTIPLIER]

const DISPLAY_NAMES := {
	DIG_POWER: "Dig Power",
	DIG_HITS_PER_SECOND: "Dig Speed",
	CRIT_DIG_CHANCE: "Critical Dig Chance",
	CRIT_DIG_MULTIPLIER: "Critical Dig Damage",
}


static func display_name(stat: StringName) -> String:
	return DISPLAY_NAMES.get(stat, String(stat))


## Formats a final stat value for the UI.
static func format_value(stat: StringName, value: float) -> String:
	match stat:
		DIG_HITS_PER_SECOND:
			return "%.2f hits/s" % value
		CRIT_DIG_CHANCE:
			return "%.1f%%" % (value * 100.0)
		CRIT_DIG_MULTIPLIER:
			return "x%.2f" % value
		_:
			return "%.1f" % value if not is_equal_approx(value, roundf(value)) else "%d" % int(roundf(value))

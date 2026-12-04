class_name StatModifier
extends RefCounted
## One change to one stat, from an upgrade, item or talent.

enum Kind {
	FLAT,          ## + value
	ADD_PERCENT,   ## + value as a fraction, summed with other ADD_PERCENT (0.1 = +10%)
	MULTIPLY,      ## x (1 + value), each applied separately
}

var stat: StringName
var kind: Kind
var value: float
## Where it came from, for tooltips/debugging (e.g. "upgrade:pickaxe_head").
var source: String


func _init(p_stat: StringName = &"", p_kind: Kind = Kind.FLAT, p_value: float = 0.0, p_source: String = "") -> void:
	stat = p_stat
	kind = p_kind
	value = p_value
	source = p_source

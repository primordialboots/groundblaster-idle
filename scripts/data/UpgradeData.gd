class_name UpgradeData
extends Resource
## A permanent upgrade bought with resources (GAME_DESIGN §12).
## Each level adds one StatModifier of `effect_kind` x `effect_per_level`.

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var icon: Texture2D

@export_group("Effect")
@export_enum("dig_power", "dig_hits_per_second", "crit_dig_chance", "crit_dig_multiplier", "damage", "attack_speed", "crit_chance", "crit_multiplier", "max_life", "armor", "life_regen") var stat: String = "dig_power"
@export var effect_kind: StatModifier.Kind = StatModifier.Kind.FLAT
@export var effect_per_level: float = 1.0

@export_group("Cost and limits")
@export var costs: Array[UpgradeCostData] = []
## 0 = no maximum.
@export var max_level: int = 0
## Unlock condition: minimum depth reached (metres).
@export var unlock_depth: float = 0.0
## Order in the upgrades panel.
@export var sort_order: int = 0


func get_stat_id() -> StringName:
	return StringName(stat)


func is_maxed(level: int) -> bool:
	return max_level > 0 and level >= max_level


## Cost of the next level when currently at `level`: resource id -> amount.
func cost_for_level(level: int) -> Dictionary:
	var result := {}
	for line in costs:
		if line == null or line.resource == null:
			continue
		var amount := line.amount_at(level)
		if amount > 0:
			result[line.resource.id] = int(result.get(line.resource.id, 0)) + amount
	return result


## Modifier for owning `level` levels.
func modifier_for_level(level: int) -> StatModifier:
	return StatModifier.new(get_stat_id(), effect_kind, effect_per_level * level, "upgrade:%s" % id)

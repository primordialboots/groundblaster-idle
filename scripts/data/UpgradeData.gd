class_name UpgradeData
extends Resource
## A permanent upgrade bought with resources (GAME_DESIGN §12).
## Each level adds `effect_per_level` of `effect_kind`, or compounds it when
## `effect_compounds` is set. Every `milestone_every` levels the stat is also
## multiplied by `milestone_multiplier` (the sawtooth's big jump, GAME_DESIGN §5).

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var icon: Texture2D

@export_group("Effect")
@export_enum("dig_power", "dig_hits_per_second", "crit_dig_chance", "crit_dig_multiplier", "damage", "attack_speed", "crit_chance", "crit_multiplier", "max_life", "armor", "life_regen", "lantern_range") var stat: String = "dig_power"
@export var effect_kind: StatModifier.Kind = StatModifier.Kind.FLAT
@export var effect_per_level: float = 1.0
## When true each level multiplies the stat by (1 + effect_per_level), so
## every level feels the same size (e.g. always +15%). effect_kind is ignored.
@export var effect_compounds: bool = false
## Every N levels the stat is multiplied by milestone_multiplier. 0 = never.
@export var milestone_every: int = 0
@export var milestone_multiplier: float = 2.0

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


## Modifiers for owning `level` levels.
func modifiers_for_level(level: int) -> Array[StatModifier]:
	var result: Array[StatModifier] = []
	if level <= 0:
		return result
	var source := "upgrade:%s" % id
	if effect_compounds:
		result.append(StatModifier.new(get_stat_id(), StatModifier.Kind.MULTIPLY, pow(1.0 + effect_per_level, level) - 1.0, source))
	else:
		result.append(StatModifier.new(get_stat_id(), effect_kind, effect_per_level * level, source))
	var jumps := milestone_count(level)
	if jumps > 0:
		result.append(StatModifier.new(get_stat_id(), StatModifier.Kind.MULTIPLY, pow(milestone_multiplier, jumps) - 1.0, source + ":milestone"))
	return result


## Number of milestone jumps reached at `level` (also the pickaxe's visual tier).
func milestone_count(level: int) -> int:
	if milestone_every <= 0:
		return 0
	return maxi(level, 0) / milestone_every


## True when buying the next level from `level` reaches a milestone jump.
func next_is_milestone(level: int) -> bool:
	return milestone_every > 0 and (level + 1) % milestone_every == 0

class_name UpgradeService
extends RefCounted
## Validates and performs upgrade purchases (TECHNICAL_DESIGN §6.4, §6.6).
## UI asks this service; it never subtracts resources itself.

signal upgrade_purchased(upgrade: UpgradeData, new_level: int)

enum Status { OK, UNKNOWN, LOCKED, MAXED, CANNOT_AFFORD }

var upgrades: Array[UpgradeData] = []
var state: MineState
var _by_id: Dictionary = {}


func _init(p_upgrades: Array[UpgradeData], p_state: MineState) -> void:
	state = p_state
	upgrades = p_upgrades.duplicate()
	upgrades.sort_custom(func(a: UpgradeData, b: UpgradeData) -> bool: return a.sort_order < b.sort_order)
	for u in upgrades:
		_by_id[u.id] = u


func get_upgrade(id: StringName) -> UpgradeData:
	return _by_id.get(id)


func get_level(id: StringName) -> int:
	return int(state.upgrade_levels.get(id, 0))


func next_cost(id: StringName) -> Dictionary:
	var u := get_upgrade(id)
	return u.cost_for_level(get_level(id)) if u != null else {}


func check(id: StringName) -> Status:
	var u := get_upgrade(id)
	if u == null:
		return Status.UNKNOWN
	if state.max_depth < u.unlock_depth:
		return Status.LOCKED
	if u.is_maxed(get_level(id)):
		return Status.MAXED
	if not state.wallet.can_afford(next_cost(id)):
		return Status.CANNOT_AFFORD
	return Status.OK


func purchase(id: StringName) -> Status:
	var status := check(id)
	if status != Status.OK:
		return status
	if not state.wallet.spend(next_cost(id)):
		return Status.CANNOT_AFFORD
	var new_level := get_level(id) + 1
	state.upgrade_levels[id] = new_level
	upgrade_purchased.emit(get_upgrade(id), new_level)
	return Status.OK


## True if any unlocked, non-maxed upgrade is affordable (for the nav badge).
func any_affordable() -> bool:
	for u in upgrades:
		if check(u.id) == Status.OK:
			return true
	return false


## All upgrade modifiers at their current levels. `extra_level_id` counts
## that upgrade one level higher (for previews).
func collect_modifiers(extra_level_id: StringName = &"") -> Array[StatModifier]:
	var result: Array[StatModifier] = []
	for u in upgrades:
		var level := get_level(u.id) + (1 if u.id == extra_level_id else 0)
		result.append_array(u.modifiers_for_level(level))
	return result


## Final stat values if `id` had one more level, for "5 -> 6" previews.
func preview_stats(base: MinerBaseStatsData, id: StringName) -> MinerStats:
	return MinerStats.from_base(base, collect_modifiers(id))

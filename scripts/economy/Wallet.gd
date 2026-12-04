class_name Wallet
extends RefCounted
## Resource balances keyed by ResourceTypeData.id.
## All changes go through add/spend so UI never edits balances directly
## (TECHNICAL_DESIGN §6.6).

signal balance_changed(resource_id: StringName, new_amount: int, delta: int)

var _balances: Dictionary = {}  # StringName -> int


func get_amount(resource_id: StringName) -> int:
	return _balances.get(resource_id, 0)


func add(resource_id: StringName, amount: int) -> void:
	if amount <= 0:
		return
	var new_amount: int = get_amount(resource_id) + amount
	_balances[resource_id] = new_amount
	balance_changed.emit(resource_id, new_amount, amount)


func can_afford(costs: Dictionary) -> bool:
	for resource_id in costs:
		if get_amount(resource_id) < int(costs[resource_id]):
			return false
	return true


## Spends all costs or none. Returns true on success.
func spend(costs: Dictionary) -> bool:
	for resource_id in costs:
		if int(costs[resource_id]) < 0:
			return false
	if not can_afford(costs):
		return false
	for resource_id in costs:
		var amount := int(costs[resource_id])
		if amount == 0:
			continue
		var new_amount := get_amount(resource_id) - amount
		_balances[resource_id] = new_amount
		balance_changed.emit(resource_id, new_amount, -amount)
	return true


func get_all() -> Dictionary:
	return _balances.duplicate()


## Replaces all balances (used by save loading). Negative amounts become 0.
func load_balances(balances: Dictionary) -> void:
	_balances.clear()
	for resource_id in balances:
		_balances[StringName(resource_id)] = maxi(int(balances[resource_id]), 0)

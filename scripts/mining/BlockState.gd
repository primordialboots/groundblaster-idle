class_name BlockState
extends RefCounted
## Runtime health of one block. The BlockData definition is shared and read-only.

var data: BlockData
var health: float


func _init(block_data: BlockData) -> void:
	data = block_data
	health = block_data.max_health


func is_broken() -> bool:
	return health <= 0.0


## 0 = untouched, 1 = broken.
func damage_fraction() -> float:
	if data.max_health <= 0.0:
		return 1.0
	return clampf(1.0 - health / data.max_health, 0.0, 1.0)

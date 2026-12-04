class_name BlockState
extends RefCounted
## Runtime health of one block. The BlockData definition is shared and read-only.

var data: BlockData
var health: float
## Health when untouched: the data's max_health times the depth factor.
var max_health: float


func _init(block_data: BlockData, health_multiplier: float = 1.0) -> void:
	data = block_data
	max_health = block_data.max_health * maxf(health_multiplier, 0.0)
	health = max_health


func is_broken() -> bool:
	return health <= 0.0


## 0 = untouched, 1 = broken.
func damage_fraction() -> float:
	if max_health <= 0.0:
		return 1.0
	return clampf(1.0 - health / max_health, 0.0, 1.0)

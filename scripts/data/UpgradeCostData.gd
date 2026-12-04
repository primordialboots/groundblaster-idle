class_name UpgradeCostData
extends Resource
## One resource cost line of an upgrade.
## Cost to buy level L+1 when at level L:  round(base_amount * growth ^ (L - start_level))
## The line only applies once the current level is at least start_level.

@export var resource: ResourceTypeData
@export var base_amount: float = 10.0
@export var growth: float = 1.5
@export var start_level: int = 0


func amount_at(level: int) -> int:
	if level < start_level:
		return 0
	return int(roundf(base_amount * pow(growth, level - start_level)))

class_name UpgradeCostData
extends Resource
## One resource cost line of an upgrade.
## Cost to buy level L+1 when at level L:  round(base_amount * growth ^ (L - start_level))
## The line only applies once the current level is at least start_level,
## and (when end_level > 0) while it is below end_level. That lets early
## levels cost Surface resources and later ones cost deeper resources.

@export var resource: ResourceTypeData
@export var base_amount: float = 10.0
@export var growth: float = 1.5
@export var start_level: int = 0
## First level this line no longer applies to. 0 = applies forever.
@export var end_level: int = 0


func amount_at(level: int) -> int:
	if level < start_level or (end_level > 0 and level >= end_level):
		return 0
	return int(roundf(base_amount * pow(growth, level - start_level)))

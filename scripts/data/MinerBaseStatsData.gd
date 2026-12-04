class_name MinerBaseStatsData
extends Resource
## Starting mining stats, kept as data so balance needs no code change.

@export var dig_power: float = 5.0
## Dig Speed convention: hits per second (GAME_DESIGN §5, TECHNICAL_DESIGN §8).
@export var dig_hits_per_second: float = 2.0
@export_range(0.0, 1.0) var crit_dig_chance: float = 0.05
@export var crit_dig_multiplier: float = 2.0

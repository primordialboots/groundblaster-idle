class_name MinerBaseStatsData
extends Resource
## Starting miner stats, kept as data so balance needs no code change.
## Property names match StatIds so StatCalculator can apply modifiers generically.

@export_group("Mining")
@export var dig_power: float = 5.0
## Dig Speed convention: hits per second (GAME_DESIGN §5, TECHNICAL_DESIGN §8).
@export var dig_hits_per_second: float = 2.0
@export_range(0.0, 1.0) var crit_dig_chance: float = 0.05
@export var crit_dig_multiplier: float = 2.0

@export_group("Combat")
@export var damage: float = 6.0
## Attacks per second.
@export var attack_speed: float = 1.2
@export_range(0.0, 1.0) var crit_chance: float = 0.05
@export var crit_multiplier: float = 1.5
@export var max_life: float = 100.0
@export var armor: float = 5.0
## Life regained per second, in and out of combat.
@export var life_regen: float = 1.0

@export_group("Exploration")
## Tunnel Map rows lit ahead. 1 = only the next Junction.
@export var lantern_range: float = 1.0

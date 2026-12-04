class_name CombatBalanceData
extends Resource
## Global combat tuning values.

## Armor formula: damage_taken = damage * armor_constant / (armor_constant + armor).
## With 100: 10 armor blocks ~9%, 100 armor blocks 50%.
@export var armor_constant: float = 100.0
## Seconds the miner spends recovering after losing a fight (life refills).
@export var recovery_seconds: float = 5.0
## Metres the miner is pushed back after losing a fight (0 = none).
## GAME_DESIGN §9 open decision; 0 keeps all depth.
@export var defeat_knockback_m: float = 0.0
## Difficulty preview: ratio of (time the boss needs to defeat the miner) to
## (time the miner needs to defeat the boss).
@export var easy_ratio: float = 2.0
@export var challenging_ratio: float = 1.1

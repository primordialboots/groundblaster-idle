class_name LayerData
extends Resource
## A themed depth band of the mine (GAME_DESIGN §6).

@export var id: StringName
@export var display_name: String
@export var start_depth: int = 0
## Inclusive last metre of the layer. The boss gate arrives in Milestone 3;
## until then the last layer simply continues past its end depth.
@export var end_depth: int = 99
@export var block_pool: Array[BlockData] = []
## Relative spawn weight per entry in block_pool (same order).
@export var block_weights: Array[float] = []

@export_group("Encounters")
## Regular enemies of this layer and their relative weights (same order).
@export var enemy_pool: Array[EnemyData] = []
@export var enemy_weights: Array[float] = []
## A regular encounter starts every N blocks broken. 0 = no encounters.
@export var encounter_interval_blocks: int = 10
## Boss guarding the end of this layer (null = no gate).
@export var boss: BossData

@export_group("Presentation")
@export var background: Texture2D
## Placeholder colours for the shaft walls and dug-out background.
@export var wall_color: Color = Color(0.25, 0.17, 0.11)
@export var backdrop_color: Color = Color(0.08, 0.06, 0.05)


func contains_depth(depth: float) -> bool:
	return depth >= start_depth and depth < end_depth + 1


func get_weight(index: int) -> float:
	if index < block_weights.size():
		return block_weights[index]
	return 1.0


func get_enemy_weight(index: int) -> float:
	if index < enemy_weights.size():
		return enemy_weights[index]
	return 1.0


## First metre past this layer; the boss gate sits here.
func gate_depth() -> float:
	return float(end_depth + 1)

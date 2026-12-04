class_name EnemyData
extends Resource
## Static definition of a regular enemy (GAME_DESIGN §8).

@export var id: StringName
@export var display_name: String
@export var max_life: float = 30.0
@export var damage: float = 4.0
@export var armor: float = 0.0
## Seconds between enemy attacks.
@export var attack_interval: float = 1.5
@export var xp_reward: int = 5
## Resources dropped on defeat. Equipment drops arrive in Milestone 4.
@export var loot_table: LootTableData

@export_group("Presentation")
@export var sprite: Texture2D
## Placeholder body colour and size (pixels) until real art exists.
@export var placeholder_color: Color = Color(0.4, 0.7, 0.3)
@export var placeholder_size: Vector2i = Vector2i(14, 10)


func is_boss() -> bool:
	return false

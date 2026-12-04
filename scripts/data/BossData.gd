class_name BossData
extends EnemyData
## A layer boss (GAME_DESIGN §9). Guards the end of its layer; the player
## chooses when to challenge it. Victory unlocks the next layer.

## Guaranteed reward on victory, in addition to loot_table.
@export var reward_table: LootTableData
@export_multiline var description: String


func is_boss() -> bool:
	return true

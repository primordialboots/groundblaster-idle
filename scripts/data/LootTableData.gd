class_name LootTableData
extends Resource
## Minimal Milestone 1 loot table: every entry is rolled independently.
## Equipment drops and rarity arrive in Milestone 4.

@export var id: StringName
@export var entries: Array[LootEntryData] = []

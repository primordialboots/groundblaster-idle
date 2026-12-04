class_name LootEntryData
extends Resource
## One line of a loot table: a resource, a quantity range and a drop chance.

@export var resource: ResourceTypeData
@export_range(0, 9999) var min_quantity: int = 1
@export_range(0, 9999) var max_quantity: int = 1
@export_range(0.0, 1.0) var chance: float = 1.0

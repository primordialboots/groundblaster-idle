class_name BlockData
extends Resource
## Static definition of a minable block (GAME_DESIGN §5, TECHNICAL_DESIGN §7).
## Never mutated at runtime: per-block health lives in BlockState.

@export var id: StringName
@export var display_name: String
@export var max_health: float = 10.0
## Metres added to depth when this block breaks.
@export var depth_value: float = 1.0
@export var loot_table: LootTableData
## Free-form tags such as &"ground" or &"ore". Route Traits (Rich Vein) and
## later systems weight blocks by tag instead of by id.
@export var tags: Array[StringName] = []


func has_tag(tag: StringName) -> bool:
	return tag in tags

@export_group("Presentation")
@export var sprite: Texture2D
## Placeholder base colour used until real tiles are chosen.
@export var placeholder_color: Color = Color(0.4, 0.28, 0.18)
## Placeholder speckle colour for ore veins. Transparent = plain block.
@export var placeholder_accent: Color = Color(0, 0, 0, 0)

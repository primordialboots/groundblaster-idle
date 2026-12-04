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
## Base tile, repeated across the shaft. Surface blocks share one soil base.
@export var sprite: Texture2D
## Transparent pieces (ore chunks, roots) drawn on top of the base at random
## spots per row. They may stick a few pixels up into the row above, so blocks
## do not all look the same size.
@export var overlays: Array[Texture2D] = []
@export var overlays_per_row: int = 0
## Placeholder base colour used until real tiles are chosen.
@export var placeholder_color: Color = Color(0.4, 0.28, 0.18)
## Placeholder speckle colour for ore veins. Transparent = plain block.
@export var placeholder_accent: Color = Color(0, 0, 0, 0)

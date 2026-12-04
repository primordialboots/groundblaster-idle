class_name ResourceTypeData
extends Resource
## A collectable resource such as gold or an ore (GAME_DESIGN §7).

@export var id: StringName
@export var display_name: String
## Placeholder colour used for the HUD icon until real icons exist.
@export var placeholder_color: Color = Color.WHITE
@export var icon: Texture2D
## Lower values are shown first in the resource bar.
@export var sort_order: int = 0

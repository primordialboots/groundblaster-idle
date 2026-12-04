class_name ToolLookData
extends Resource
## How a tool in the miner's hands looks per tier: the pickaxe while digging,
## the weapon while fighting (GAME_DESIGN §10 "Visible pickaxes").
## Until loot exists (Milestone 5), the tier follows the level of
## `upgrade_id`: a new look every `levels_per_tier` levels.
## Placeholder colours follow docs/ART_DIRECTION.md.

@export var upgrade_id: StringName = &"pickaxe_head"
@export var levels_per_tier: int = 10
## Shown in the "New pickaxe" popup, one per tier.
@export var tier_names: Array[String] = []
@export var head_colors: Array[Color] = []
@export var handle_colors: Array[Color] = []
## Small luminous accent at the head's tips. Transparent = none.
@export var glint_colors: Array[Color] = []
## Half the head's length in pixels, one per tier.
@export var head_half_lengths: Array[float] = []


## Tier for an upgrade level, clamped to the looks that exist.
func tier_for_level(level: int) -> int:
	if levels_per_tier <= 0:
		return 0
	return clamp_tier(maxi(level, 0) / levels_per_tier)


## Highest tier with data; tiers beyond it reuse the last look.
func max_tier() -> int:
	return maxi(head_colors.size() - 1, 0)


func clamp_tier(tier: int) -> int:
	return clampi(tier, 0, max_tier())


func tier_name(tier: int) -> String:
	return _pick(tier_names, tier, "Tool")


func head_color(tier: int) -> Color:
	return _pick(head_colors, tier, Color(0.62, 0.64, 0.72))


func handle_color(tier: int) -> Color:
	return _pick(handle_colors, tier, Color(0.36, 0.25, 0.20))


func glint_color(tier: int) -> Color:
	return _pick(glint_colors, tier, Color(0, 0, 0, 0))


func head_half_length(tier: int) -> float:
	return _pick(head_half_lengths, tier, 5.0)


func _pick(list: Array, tier: int, fallback: Variant) -> Variant:
	if list.is_empty():
		return fallback
	return list[clampi(tier, 0, list.size() - 1)]

class_name PickaxeLookData
extends Resource
## How the miner's pickaxe looks per tier (GAME_DESIGN §10 "Visible
## pickaxes"). Until loot exists (Milestone 5), the tier is the number of
## milestone jumps of `upgrade_id`: a new look every 10 Improved Pickaxe Head
## levels. Placeholder colours follow docs/ART_DIRECTION.md.

@export var upgrade_id: StringName = &"pickaxe_head"
## Shown in the "New pickaxe" popup, one per tier.
@export var tier_names: Array[String] = []
@export var head_colors: Array[Color] = []
@export var handle_colors: Array[Color] = []
## Small luminous accent at the head's tips. Transparent = none.
@export var glint_colors: Array[Color] = []
## Half the head's length in pixels, one per tier.
@export var head_half_lengths: Array[float] = []


## Highest tier with data; tiers beyond it reuse the last look.
func max_tier() -> int:
	return maxi(head_colors.size() - 1, 0)


func clamp_tier(tier: int) -> int:
	return clampi(tier, 0, max_tier())


func tier_name(tier: int) -> String:
	return _pick(tier_names, tier, "Pickaxe")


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

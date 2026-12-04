class_name RouteTraitData
extends Resource
## A Trait of one Tunnel Map section (GAME_DESIGN §6 "Traits"). Traits are
## multipliers on the biome's own blocks and rewards, so they keep their
## meaning at every power level.

@export var id: StringName
@export var display_name: String
@export_multiline var description: String

@export_group("Effect")
## Blocks with this tag spawn `tag_weight_mult` times as often (Rich Vein: ore).
@export var weighted_tag: StringName
@export var tag_weight_mult: float = 1.0
## Block health multiplier in this section (Unstable Tunnel: 1.5).
@export var block_health_mult: float = 1.0
## Multiplier on every resource dropped in this section.
@export var reward_mult: float = 1.0
## Extra gold multiplier for blocks without `weighted_tag` (Rich Vein's cost).
@export var untagged_gold_mult: float = 1.0
## True for the trait the generator guarantees once per row (Calm Passage).
@export var is_baseline: bool = false

@export_group("Presentation")
@export var icon: Texture2D
## Placeholder colour for the route sign and HUD.
@export var color: Color = Color(0.7, 0.75, 0.85)


## Spawn weight multiplier for a block in this section.
func weight_mult_for(block: BlockData) -> float:
	if weighted_tag != &"" and block != null and block.has_tag(weighted_tag):
		return tag_weight_mult
	return 1.0


## Drops after this section's multipliers. Fractions round by chance via
## the seeded rng so averages stay exact.
func apply_to_drops(drops: Dictionary, block: BlockData, rng: Rng) -> Dictionary:
	var tagged := weighted_tag != &"" and block != null and block.has_tag(weighted_tag)
	var result := {}
	for id in drops:
		var mult := reward_mult
		if id == &"gold" and not tagged:
			mult *= untagged_gold_mult
		var amount := int(drops[id])
		if not is_equal_approx(mult, 1.0):
			var exact := amount * mult
			amount = int(floorf(exact))
			if rng.chance(exact - amount):
				amount += 1
		if amount > 0:
			result[id] = amount
	return result

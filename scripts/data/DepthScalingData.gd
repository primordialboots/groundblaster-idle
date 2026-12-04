class_name DepthScalingData
extends Resource
## How the mine toughens with depth (GAME_DESIGN §5 "Ground types and depth
## scaling", TECHNICAL_DESIGN §7). A small per-metre factor that smooths the
## steps between ground types. Rewards scale too, so going deeper pays.

## Extra block health per metre of depth (0.005 = +0.5% per metre).
@export var health_growth_per_m: float = 0.005
## Extra reward per metre of depth for the resources in `scaled_resource_ids`.
@export var reward_growth_per_m: float = 0.004
## Resources whose drops scale with depth. Biome resources stay fixed so
## their drop tables mean what they say.
@export var scaled_resource_ids: Array[StringName] = [&"gold"]
## Tuning reference only: seconds per metre with power that matches depth.
@export var target_seconds_per_m: float = 4.0


func health_multiplier(depth: float) -> float:
	return 1.0 + maxf(health_growth_per_m, 0.0) * maxf(depth, 0.0)


func reward_multiplier(depth: float) -> float:
	return 1.0 + maxf(reward_growth_per_m, 0.0) * maxf(depth, 0.0)


## Scales the drops of one broken block. Fractions are rounded up or down
## by chance (through the seeded rng), so averages stay exact.
func scale_drops(drops: Dictionary, depth: float, rng: Rng) -> Dictionary:
	var mult := reward_multiplier(depth)
	if is_equal_approx(mult, 1.0):
		return drops
	var result := {}
	for id in drops:
		var amount := int(drops[id])
		if id in scaled_resource_ids:
			var exact := amount * mult
			amount = int(floorf(exact))
			if rng.chance(exact - amount):
				amount += 1
		result[id] = amount
	return result

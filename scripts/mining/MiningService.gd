class_name MiningService
extends RefCounted
## Pure mining rules (GAME_DESIGN §5, TECHNICAL_DESIGN §6.2, §8).
## No nodes, no animation: scenes only present the results.


## Applies one hit to the block. If it breaks, drops are rolled exactly once.
static func hit(block: BlockState, stats: MinerStats, rng: Rng) -> MiningHitResult:
	var result := MiningHitResult.new()
	if block.is_broken():
		return result
	result.was_critical = rng.chance(stats.crit_dig_chance)
	result.damage = stats.dig_power * (stats.crit_dig_multiplier if result.was_critical else 1.0)
	block.health = maxf(block.health - result.damage, 0.0)
	if block.is_broken():
		result.broke_block = true
		result.drops = roll_drops(block.data.loot_table, rng)
	return result


## Rolls every entry of a loot table independently.
static func roll_drops(table: LootTableData, rng: Rng) -> Dictionary:
	var drops := {}
	if table == null:
		return drops
	for entry in table.entries:
		if entry == null or entry.resource == null:
			continue
		if not rng.chance(entry.chance):
			continue
		var low := mini(entry.min_quantity, entry.max_quantity)
		var high := maxi(entry.min_quantity, entry.max_quantity)
		var quantity := rng.randi_range(low, high)
		if quantity <= 0:
			continue
		drops[entry.resource.id] = int(drops.get(entry.resource.id, 0)) + quantity
	return drops


## Seconds to break a block on average, for UI estimates and offline batching.
static func expected_time_to_break(block: BlockData, stats: MinerStats) -> float:
	var dps := stats.expected_damage_per_hit() * stats.dig_hits_per_second
	if dps <= 0.0:
		return INF
	return ceilf(block.max_health / stats.expected_damage_per_hit()) * stats.seconds_per_hit()

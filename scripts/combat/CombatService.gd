class_name CombatService
extends RefCounted
## Pure combat rules (GAME_DESIGN §8, TECHNICAL_DESIGN §6.3).
## Animations never decide timing or results.

enum Difficulty { EASY, CHALLENGING, DANGEROUS }

const DIFFICULTY_NAMES := ["Easy", "Challenging", "Dangerous"]


## Damage after armor: damage * K / (K + armor).
static func mitigate(damage: float, armor: float, balance: CombatBalanceData) -> float:
	var k := maxf(balance.armor_constant, 0.0001)
	return damage * k / (k + maxf(armor, 0.0))


static func miner_attack(stats: MinerStats, enemy: EnemyData, balance: CombatBalanceData, rng: Rng) -> AttackResult:
	var r := AttackResult.new()
	r.by_miner = true
	r.was_critical = rng.chance(stats.crit_chance)
	var raw := stats.damage * (stats.crit_multiplier if r.was_critical else 1.0)
	r.damage = mitigate(raw, enemy.armor, balance)
	return r


static func enemy_attack(enemy: EnemyData, stats: MinerStats, balance: CombatBalanceData) -> AttackResult:
	var r := AttackResult.new()
	r.by_miner = false
	r.damage = mitigate(enemy.damage, stats.armor, balance)
	return r


## Expected seconds for the miner to defeat the enemy.
static func expected_time_to_win(stats: MinerStats, enemy: EnemyData, balance: CombatBalanceData) -> float:
	var dps := mitigate(stats.expected_attack_damage(), enemy.armor, balance) * stats.attack_speed
	return INF if dps <= 0.0 else enemy.max_life / dps


## Expected seconds for the enemy to defeat the miner, starting at `life`.
## INF when regeneration outpaces the enemy's damage.
static func expected_time_to_lose(stats: MinerStats, life: float, enemy: EnemyData, balance: CombatBalanceData) -> float:
	var dps := mitigate(enemy.damage, stats.armor, balance) / maxf(enemy.attack_interval, 0.01) - stats.life_regen
	return INF if dps <= 0.0 else life / dps


## Rough preview (GAME_DESIGN §9): guidance, not a promise.
static func estimate_difficulty(stats: MinerStats, life: float, enemy: EnemyData, balance: CombatBalanceData) -> Difficulty:
	var win := expected_time_to_win(stats, enemy, balance)
	var lose := expected_time_to_lose(stats, life, enemy, balance)
	if is_inf(win):
		return Difficulty.DANGEROUS
	var ratio := INF if is_inf(lose) else lose / win
	if ratio >= balance.easy_ratio:
		return Difficulty.EASY
	if ratio >= balance.challenging_ratio:
		return Difficulty.CHALLENGING
	return Difficulty.DANGEROUS

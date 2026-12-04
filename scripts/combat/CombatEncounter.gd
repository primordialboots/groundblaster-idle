class_name CombatEncounter
extends RefCounted
## One fight between the miner and one enemy. Owns enemy life and both
## attack timers; miner life lives in MineState so it carries between fights.

signal miner_attacked(result: AttackResult)
signal enemy_attacked(result: AttackResult)

enum Outcome { ONGOING, VICTORY, DEFEAT }

var enemy: EnemyData
var enemy_life: float
var elapsed: float = 0.0
var _miner_timer: float = 0.0
var _enemy_timer: float = 0.0


func _init(p_enemy: EnemyData) -> void:
	enemy = p_enemy
	enemy_life = p_enemy.max_life


func is_boss() -> bool:
	return enemy.is_boss()


## 0..1 progress towards the miner's next attack (for presentation).
func miner_progress(stats: MinerStats) -> float:
	return clampf(_miner_timer / stats.seconds_per_attack(), 0.0, 1.0)


## 0..1 progress towards the enemy's next attack (for presentation).
func enemy_progress() -> float:
	return clampf(_enemy_timer / maxf(enemy.attack_interval, 0.01), 0.0, 1.0)


## Advances the fight by dt seconds. Keep dt small (RunSimulation uses 0.05 s).
## The miner acts first when both attacks land in the same step.
func step(dt: float, stats: MinerStats, state: MineState, balance: CombatBalanceData, rng: Rng) -> Outcome:
	elapsed += dt
	state.miner_life = minf(state.miner_life + stats.life_regen * dt, stats.max_life)
	_miner_timer += dt
	_enemy_timer += dt
	var miner_interval := stats.seconds_per_attack()
	var enemy_interval := maxf(enemy.attack_interval, 0.01)
	while _miner_timer + MiningRun.TIME_EPSILON >= miner_interval:
		_miner_timer = maxf(_miner_timer - miner_interval, 0.0)
		var hit := CombatService.miner_attack(stats, enemy, balance, rng)
		enemy_life = maxf(enemy_life - hit.damage, 0.0)
		miner_attacked.emit(hit)
		if enemy_life <= 0.0:
			return Outcome.VICTORY
	while _enemy_timer + MiningRun.TIME_EPSILON >= enemy_interval:
		_enemy_timer = maxf(_enemy_timer - enemy_interval, 0.0)
		var hit := CombatService.enemy_attack(enemy, stats, balance)
		state.miner_life = maxf(state.miner_life - hit.damage, 0.0)
		enemy_attacked.emit(hit)
		if state.miner_life <= 0.0:
			return Outcome.DEFEAT
	return Outcome.ONGOING

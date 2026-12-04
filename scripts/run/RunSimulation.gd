class_name RunSimulation
extends RefCounted
## The whole idle run: mining, regular encounters, the boss gate, combat,
## recovery, XP and rewards. A small state machine (TECHNICAL_DESIGN §6.3)
## advanced in fixed small steps, with no scenes or animation involved, so
## the future offline simulator can drive it the same way.

signal mode_changed(mode: Mode)
signal encounter_started(encounter: CombatEncounter)
## drops: resource id -> amount (empty on defeat).
signal encounter_ended(encounter: CombatEncounter, victory: bool, drops: Dictionary)
signal xp_gained(amount: int, levels_gained: int)
signal boss_defeated(boss: BossData, unlocked_layer: LayerData)
signal gate_changed
## The miner passed a Junction (GAME_DESIGN §6). from/to are lanes.
signal junction_passed(row: int, from_lane: int, to_lane: int, route_trait: RouteTraitData)

## JUNCTION: the block queue ran out at a Junction and the run takes a lane
## (player plan or Route Preference) before mining continues.
enum Mode { MINING, COMBAT, RECOVERING, JUNCTION }

## Simulation step in seconds. Small enough that at most one hit or attack
## normally happens per step, so the order of events is well defined.
const STEP := 0.05
## Bound on work per advance() call (TECHNICAL_DESIGN §9, §14).
const MAX_STEPS_PER_ADVANCE := 20000

var state: MineState
var stats: MinerStats
var selector: BlockSelector
var rng: Rng
var balance: CombatBalanceData
var xp_curve: XpCurveData
var mining: MiningRun
var navigator: TunnelNavigator

var mode: Mode = Mode.MINING
var encounter: CombatEncounter
## Layer whose boss currently blocks progress (null = no gate ahead).
var gate_layer: LayerData
var recovery_left: float = 0.0

var _blocks_since_encounter: int = 0
## Regular enemy to fight again after recovering from a defeat.
var _retry_enemy: EnemyData


func _init(p_state: MineState, p_stats: MinerStats, p_selector: BlockSelector, p_rng: Rng, p_balance: CombatBalanceData, p_xp_curve: XpCurveData) -> void:
	state = p_state
	stats = p_stats
	selector = p_selector
	rng = p_rng
	balance = p_balance
	xp_curve = p_xp_curve
	if state.miner_life < 0.0 or state.miner_life > stats.max_life:
		state.miner_life = stats.max_life
	_update_gate(false)
	navigator = TunnelNavigator.new(state, selector, rng)
	navigator.lookahead_rows = int(stats.lantern_range)
	mining = MiningRun.new(state, stats, selector, rng, MiningRun.DEFAULT_LOOKAHEAD, navigator)
	mining.depth_cap = _gate_cap()
	mining.block_broken.connect(_on_block_broken)


func advance(delta: float) -> void:
	var remaining := delta
	var steps := 0
	while remaining > 0.0 and steps < MAX_STEPS_PER_ADVANCE:
		var dt := minf(STEP, remaining)
		_step(dt)
		remaining -= dt
		steps += 1


## True when the miner stands at a boss gate it has not passed.
func at_gate() -> bool:
	return gate_layer != null and mining.is_at_cap()


func gate_boss() -> BossData:
	return gate_layer.boss if gate_layer != null else null


func can_challenge_boss() -> bool:
	return at_gate() and mode == Mode.MINING


## Player decision: fight the gate boss now. Returns false if not possible.
func challenge_boss() -> bool:
	if not can_challenge_boss():
		return false
	_start_encounter(gate_layer.boss)
	return true


func boss_difficulty() -> CombatService.Difficulty:
	var boss := gate_boss()
	if boss == null:
		return CombatService.Difficulty.EASY
	return CombatService.estimate_difficulty(stats, stats.max_life, boss, balance)


## 0..1 progress of the current swing, for the miner animation.
func swing_progress() -> float:
	match mode:
		Mode.COMBAT:
			return encounter.miner_progress(stats)
		Mode.MINING:
			return mining.hit_progress()
	return 0.0


## How many more blocks must break before the next regular encounter,
## counting the current block as 1. -1 when the layer has no encounters.
## Lets the shaft mark the block a monster hides behind.
func blocks_until_encounter() -> int:
	var layer := state.current_layer
	if layer == null or layer.encounter_interval_blocks <= 0 or layer.enemy_pool.is_empty():
		return -1
	return maxi(layer.encounter_interval_blocks - _blocks_since_encounter, 1)


## Called after stats change (upgrades, gear) so life stays within max.
func on_stats_changed() -> void:
	state.miner_life = minf(state.miner_life, stats.max_life)
	navigator.lookahead_rows = int(stats.lantern_range)


func _step(dt: float) -> void:
	match mode:
		Mode.MINING:
			_regen(dt)
			if mining.waiting_at_junction:
				_set_mode(Mode.JUNCTION)
			else:
				mining.advance(dt)
		Mode.JUNCTION:
			_regen(dt)
			_take_junction()
		Mode.COMBAT:
			var outcome := encounter.step(dt, stats, state, balance, rng)
			if outcome == CombatEncounter.Outcome.VICTORY:
				_on_victory()
			elif outcome == CombatEncounter.Outcome.DEFEAT:
				_on_defeat()
		Mode.RECOVERING:
			recovery_left -= dt
			if recovery_left <= 0.0:
				state.miner_life = stats.max_life
				if _retry_enemy != null:
					var enemy := _retry_enemy
					_retry_enemy = null
					_start_encounter(enemy)
				else:
					_set_mode(Mode.MINING)


## Seconds before a Junction at which the choice bar appears (GAME_DESIGN §6).
const CHOICE_WINDOW_SECONDS := 10.0


## True while the player can still pick a lane for the next Junction.
func choice_open() -> bool:
	if mode == Mode.COMBAT or mode == Mode.RECOVERING:
		return false
	return mining.seconds_to_junction() <= CHOICE_WINDOW_SECONDS


## Player decision: take `lane` at the next Junction.
func choose_lane(lane: int) -> bool:
	return navigator.plan(lane)


## Takes the lane at the waiting Junction and resumes mining. Later the
## choice bar (4c) can hold the run here until the player chooses.
func _take_junction() -> void:
	if not mining.waiting_at_junction:
		_set_mode(Mode.MINING)
		return
	var result := navigator.resolve_junction(state.depth)
	mining.continue_after_junction(navigator.lane_change_cost(int(result["from"]), int(result["to"])))
	_set_mode(Mode.MINING)
	junction_passed.emit(int(result["row"]), int(result["from"]), int(result["to"]), result["trait"])


func _regen(dt: float) -> void:
	state.miner_life = minf(state.miner_life + stats.life_regen * dt, stats.max_life)


func _on_block_broken(_block: BlockData, _drops: Dictionary) -> void:
	_update_gate(true)
	var layer := state.current_layer
	if layer == null or layer.encounter_interval_blocks <= 0 or layer.enemy_pool.is_empty():
		return
	_blocks_since_encounter += 1
	if _blocks_since_encounter < layer.encounter_interval_blocks:
		return
	_blocks_since_encounter = 0
	var weights: Array[float] = []
	for i in layer.enemy_pool.size():
		weights.append(layer.get_enemy_weight(i))
	var index := rng.weighted_index(weights)
	if index >= 0:
		_start_encounter(layer.enemy_pool[index])


func _start_encounter(enemy: EnemyData) -> void:
	encounter = CombatEncounter.new(enemy)
	mining.paused = true
	_set_mode(Mode.COMBAT)
	encounter_started.emit(encounter)


func _on_victory() -> void:
	var finished := encounter
	var enemy := finished.enemy
	var drops := MiningService.roll_drops(enemy.loot_table, rng)
	if enemy is BossData:
		var reward := MiningService.roll_drops((enemy as BossData).reward_table, rng)
		for id in reward:
			drops[id] = int(drops.get(id, 0)) + int(reward[id])
	for id in drops:
		state.wallet.add(id, int(drops[id]))
	var levels := XpService.add_xp(state, enemy.xp_reward, xp_curve)
	encounter = null
	mining.paused = false
	_set_mode(Mode.MINING)
	encounter_ended.emit(finished, true, drops)
	xp_gained.emit(enemy.xp_reward, levels)
	if enemy is BossData:
		state.defeated_bosses[enemy.id] = true
		var old_gate := gate_layer
		_update_gate(true)
		mining.rebuild_queue()
		boss_defeated.emit(enemy, selector.layer_for_depth(old_gate.gate_depth()) if old_gate != null else null)


func _on_defeat() -> void:
	var finished := encounter
	encounter = null
	state.miner_life = 0.0
	_retry_enemy = null if finished.is_boss() else finished.enemy
	if balance.defeat_knockback_m > 0.0:
		var floor_depth := float(state.current_layer.start_depth) if state.current_layer != null else 0.0
		mining.set_depth(maxf(state.depth - balance.defeat_knockback_m, floor_depth))
	mining.paused = false
	recovery_left = balance.recovery_seconds
	_set_mode(Mode.RECOVERING)
	encounter_ended.emit(finished, false, {})


func _set_mode(new_mode: Mode) -> void:
	if new_mode == mode:
		return
	mode = new_mode
	mode_changed.emit(new_mode)


## Finds the first layer whose boss is still undefeated; its end is the gate.
func _update_gate(emit: bool) -> void:
	var new_gate: LayerData = null
	for layer in selector.layers:
		if layer.boss != null and not state.is_boss_defeated(layer.boss.id):
			new_gate = layer
			break
	var changed := new_gate != gate_layer
	gate_layer = new_gate
	if mining != null:
		mining.depth_cap = _gate_cap()
	# Saves from before gates existed may be past the gate.
	if gate_layer != null and state.depth > gate_layer.gate_depth():
		state.depth = gate_layer.gate_depth()
	if emit:
		gate_changed.emit()
	elif changed:
		pass


func _gate_cap() -> float:
	return gate_layer.gate_depth() if gate_layer != null else INF

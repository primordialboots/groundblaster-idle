extends Node
## Unattended soak test for the Milestone 1 acceptance criterion:
## "the miner can run unattended, break blocks, gain resources and increase
## depth without errors" (GAME_DESIGN §17).
##
## Usage (runs faster than real time):
##   godot --headless --path . --fixed-fps 60 res://tests/soak/SoakTest.tscn
## Exit code 0 = pass. Also check the log for ERROR / SCRIPT ERROR lines.
##
## Since Milestone 2 it also buys every affordable upgrade (like a player
## returning now and then), checks stats rise, and checks the save round-trips.
## Since Milestone 3 it fights regular enemies and challenges the boss when
## the miner stands at the gate, like a player deciding to fight.

const SAVE_PATH := "user://soak_test_save.json"

## Simulated seconds to run, and the time scale used to get there.
@export var simulated_seconds: float = 1800.0
@export var time_scale: float = 10.0
## Allowed growth in node count after warm-up (particles/text in flight).
@export var node_tolerance: int = 40

var _main: Node
var _elapsed: float = 0.0
var _baseline_nodes: int = -1
var _max_nodes: int = 0
var _broken_signals: int = 0
var _expected: Dictionary = {}
var _purchases: int = 0
var _start_power: float = 0.0
var _start_speed: float = 0.0
var _buy_timer: float = 0.0
var _wins: int = 0
var _losses: int = 0
var _boss_attempts: int = 0


func _ready() -> void:
	SaveFile.delete_all(SAVE_PATH)
	SaveManager.save_path = SAVE_PATH
	SaveManager.autosave_enabled = true
	_main = load("res://scenes/main/Main.tscn").instantiate()
	add_child(_main)
	_main.run.block_broken.connect(_on_block_broken)
	_main.sim.encounter_ended.connect(_on_encounter_ended)
	_start_power = _main.stats.dig_power
	_start_speed = _main.stats.dig_hits_per_second
	Engine.time_scale = time_scale


func _process(delta: float) -> void:
	_elapsed += delta
	var nodes := get_tree().get_node_count()
	if _baseline_nodes < 0 and _elapsed > 30.0:
		_baseline_nodes = nodes
	_max_nodes = maxi(_max_nodes, nodes)
	_buy_timer += delta
	if _buy_timer >= 60.0:
		_buy_timer = 0.0
		_buy_all()
		# Decide to fight the boss when the preview is not "Dangerous".
		var sim: RunSimulation = _main.sim
		if sim.can_challenge_boss() and sim.boss_difficulty() != CombatService.Difficulty.DANGEROUS:
			_boss_attempts += 1
			sim.challenge_boss()
	if _elapsed >= simulated_seconds:
		_finish()


func _on_encounter_ended(_e: CombatEncounter, victory: bool, drops: Dictionary) -> void:
	if victory:
		_wins += 1
	else:
		_losses += 1
	for id in drops:
		_expected[id] = int(_expected.get(id, 0)) + int(drops[id])


func _on_block_broken(_block: BlockData, drops: Dictionary) -> void:
	_broken_signals += 1
	for id in drops:
		_expected[id] = int(_expected.get(id, 0)) + int(drops[id])


## Buys whatever is affordable, cheapest first, and records the spend.
func _buy_all() -> void:
	var service: UpgradeService = _main.upgrade_service
	var bought := true
	while bought:
		bought = false
		for u in service.upgrades:
			var cost := service.next_cost(u.id)
			if service.purchase(u.id) == UpgradeService.Status.OK:
				for id in cost:
					_expected[id] = int(_expected.get(id, 0)) - int(cost[id])
				_purchases += 1
				bought = true


func _finish() -> void:
	set_process(false)
	Engine.time_scale = 1.0
	var mine: MineState = GameState.mine
	var failures: Array[String] = []
	if mine.blocks_broken <= 0:
		failures.append("no blocks broken")
	if mine.depth <= 0.0:
		failures.append("depth did not increase")
	if _broken_signals != mine.blocks_broken:
		failures.append("break signals %d != blocks_broken %d" % [_broken_signals, mine.blocks_broken])
	for id in _expected:
		if mine.wallet.get_amount(id) != _expected[id]:
			failures.append("%s: wallet %d != drops %d" % [id, mine.wallet.get_amount(id), _expected[id]])
	var hud: HUD = _main.get_node("HUD")
	for id in hud._counters:
		var shown: String = hud._counters[id]._amount_label.text
		var actual := ResourceCounter.format_amount(mine.wallet.get_amount(id))
		if shown != actual:
			failures.append("HUD %s shows %s, wallet %s" % [id, shown, actual])
	if _wins == 0:
		failures.append("no fights won")
	if mine.defeated_bosses.is_empty():
		failures.append("boss never defeated (%d attempts)" % _boss_attempts)
	if mine.level <= 1:
		failures.append("never levelled up")
	if mine.depth <= 100.0:
		failures.append("never got past the first gate")
	if _purchases == 0:
		failures.append("no upgrades bought")
	var stats: MinerStats = _main.stats
	if not (stats.dig_power > _start_power and stats.dig_hits_per_second > _start_speed):
		failures.append("upgrades did not raise both Dig Power and Dig Speed")
	# Save round-trip
	if not SaveManager.save_game():
		failures.append("save failed")
	var reloaded := MineState.new()
	var err := SaveSchema.apply(SaveFile.read(SAVE_PATH), reloaded, SaveManager.known_resource_ids, SaveManager.known_upgrades, SaveManager.known_boss_ids)
	if err != "":
		failures.append("reload failed: " + err)
	elif reloaded.blocks_broken != mine.blocks_broken or reloaded.wallet.get_all() != mine.wallet.get_all() or reloaded.upgrade_levels != mine.upgrade_levels \
			or reloaded.level != mine.level or reloaded.xp != mine.xp or reloaded.defeated_bosses != mine.defeated_bosses:
		failures.append("reloaded save differs from live state")
	SaveFile.delete_all(SAVE_PATH)
	if _max_nodes - _baseline_nodes > node_tolerance:
		failures.append("node count grew from %d to %d" % [_baseline_nodes, _max_nodes])
	print("SOAK %.0f s simulated: depth %.0f m, blocks %d, wallet %s, upgrades %s (%d bought), power %.1f -> %.1f, speed %.2f -> %.2f, nodes %d..%d" % [
		_elapsed, mine.depth, mine.blocks_broken, str(mine.wallet.get_all()), str(mine.upgrade_levels), _purchases,
		_start_power, stats.dig_power, _start_speed, stats.dig_hits_per_second, _baseline_nodes, _max_nodes])
	print("SOAK combat: %d won, %d lost, boss attempts %d, bosses %s, level %d, layer %s" % [
		_wins, _losses, _boss_attempts, str(mine.defeated_bosses.keys()), mine.level, mine.current_layer.id])
	for f in failures:
		printerr("SOAK FAIL: " + f)
	print("SOAK " + ("PASSED" if failures.is_empty() else "FAILED"))
	get_tree().quit(0 if failures.is_empty() else 1)

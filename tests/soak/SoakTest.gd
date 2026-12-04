extends Node
## Unattended soak test for the Milestone 1 acceptance criterion:
## "the miner can run unattended, break blocks, gain resources and increase
## depth without errors" (GAME_DESIGN §17).
##
## Usage (runs faster than real time):
##   godot --headless --path . --fixed-fps 60 res://tests/soak/SoakTest.tscn
## Exit code 0 = pass. Also check the log for ERROR / SCRIPT ERROR lines.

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


func _ready() -> void:
	_main = load("res://scenes/main/Main.tscn").instantiate()
	add_child(_main)
	_main.run.block_broken.connect(_on_block_broken)
	Engine.time_scale = time_scale


func _process(delta: float) -> void:
	_elapsed += delta
	var nodes := get_tree().get_node_count()
	if _baseline_nodes < 0 and _elapsed > 30.0:
		_baseline_nodes = nodes
	_max_nodes = maxi(_max_nodes, nodes)
	if _elapsed >= simulated_seconds:
		_finish()


func _on_block_broken(_block: BlockData, drops: Dictionary) -> void:
	_broken_signals += 1
	for id in drops:
		_expected[id] = int(_expected.get(id, 0)) + int(drops[id])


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
	if _max_nodes - _baseline_nodes > node_tolerance:
		failures.append("node count grew from %d to %d" % [_baseline_nodes, _max_nodes])
	print("SOAK %.0f s simulated: depth %.0f m, blocks %d, wallet %s, nodes %d..%d" % [
		_elapsed, mine.depth, mine.blocks_broken, str(mine.wallet.get_all()), _baseline_nodes, _max_nodes])
	for f in failures:
		printerr("SOAK FAIL: " + f)
	print("SOAK " + ("PASSED" if failures.is_empty() else "FAILED"))
	get_tree().quit(0 if failures.is_empty() else 1)

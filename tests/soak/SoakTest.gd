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
## Pace measurement (GAME_DESIGN §5): simulated seconds spent per 10 m band,
## not counting time parked at a boss gate.
var _band_seconds: Dictionary = {}  # band start (m) -> seconds
var _junctions: int = 0
var _band_metres: Dictionary = {}  # band -> metres dug in it
var _last_depth: float = 0.0
var _deepest: float = 0.0
var _passes_by_reason: Dictionary = {}
var _trait_counts: Dictionary = {}  # trait id -> sections entered


func _ready() -> void:
	SaveFile.delete_all(SAVE_PATH)
	SaveManager.save_path = SAVE_PATH
	SaveManager.autosave_enabled = true
	_main = load("res://scenes/main/Main.tscn").instantiate()
	add_child(_main)
	_main.run.block_broken.connect(_on_block_broken)
	_main.sim.encounter_ended.connect(_on_encounter_ended)
	_main.sim.junction_passed.connect(func(_r: int, _f: int, _t: int, t: RouteTraitData) -> void:
		_junctions += 1
		if t != null:
			_trait_counts[t.id] = int(_trait_counts.get(t.id, 0)) + 1)
	_main.sim.pass_started.connect(func(_l: LayerData, _n: int, r: RunSimulation.PassReason) -> void:
		var key: String = RunSimulation.PassReason.keys()[r]
		_passes_by_reason[key] = int(_passes_by_reason.get(key, 0)) + 1)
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
	# Pace per 10 m band: seconds spent there over metres dug there, so
	# repeat passes through a biome average out.
	# Only new ground counts: farming an old biome with a strong miner is
	# meant to be fast (GAME_DESIGN §6).
	var depth := GameState.mine.depth
	var band := int(floor(depth / 10.0)) * 10
	var new_ground := depth >= _deepest - 0.001
	_deepest = maxf(_deepest, depth)
	if new_ground:
		_band_seconds[band] = float(_band_seconds.get(band, 0.0)) + delta
	if depth > _last_depth and new_ground:
		var dug_band := int(floor(_last_depth / 10.0)) * 10
		_band_metres[dug_band] = float(_band_metres.get(dug_band, 0.0)) + (depth - _last_depth)
	_last_depth = depth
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
		if _e.is_boss():
			print("SOAK beat %s at %.0f s (pass %d)" % [_e.enemy.display_name, _elapsed, GameState.mine.route.pass_number])
	else:
		_losses += 1
	for id in drops:
		_expected[id] = int(_expected.get(id, 0)) + int(drops[id])


func _on_block_broken(_block: BlockData, drops: Dictionary) -> void:
	_broken_signals += 1
	for id in drops:
		_expected[id] = int(_expected.get(id, 0)) + int(drops[id])


func _print_pace() -> void:
	var bands := _band_seconds.keys()
	bands.sort()
	var parts: Array[String] = []
	for band in bands:
		if float(_band_metres.get(band, 0.0)) <= 0.0:
			continue
		parts.append("%d-%dm %.1f" % [band, band + 9, _per_metre(band)])
	print("SOAK pace (s per metre per 10 m band, fights included): " + ", ".join(parts))
	print("SOAK passes started by reason %s" % str(_passes_by_reason))
	var sim: RunSimulation = _main.sim
	if sim.gate_boss() != null:
		print("SOAK next boss %s: %s" % [sim.gate_boss().display_name, CombatService.DIFFICULTY_NAMES[sim.boss_difficulty()]])
	print("SOAK route: %d Junctions, sections entered by Trait %s, passes %s" % [_junctions, str(_trait_counts), str(GameState.mine.route.passes)])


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
		failures.append("never levelled up (boss XP)")
	if mine.max_depth <= 100.0:
		failures.append("never got past the first gate")
	# Tempo guard (GAME_DESIGN §5): inside the authored layers (0-199 m) no
	# 10 m band may fly by or crawl. Past them there is no content yet.
	for band in _band_seconds:
		if int(band) < 200 and float(_band_metres.get(band, 0.0)) >= 10.0:
			var per_m := _per_metre(band)
			if per_m < 1.0 or per_m > 15.0:
				failures.append("pace %.1f s/m at %d m is outside 1-15 s/m" % [per_m, band])
	if _junctions < 3:
		failures.append("crossed only %d Junctions" % _junctions)
	if _purchases == 0:
		failures.append("no upgrades bought")
	var stats: MinerStats = _main.stats
	if not (stats.dig_power > _start_power and stats.dig_hits_per_second > _start_speed):
		failures.append("upgrades did not raise both Dig Power and Dig Speed")
	# Save round-trip
	if not SaveManager.save_game():
		failures.append("save failed")
	var reloaded := MineState.new()
	var err := SaveSchema.apply(SaveFile.read(SAVE_PATH), reloaded, SaveManager.known_resource_ids, SaveManager.known_upgrades, SaveManager.known_boss_ids, SaveManager.known_layer_ids, SaveManager.known_trait_ids)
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
	_print_pace()
	for f in failures:
		printerr("SOAK FAIL: " + f)
	print("SOAK " + ("PASSED" if failures.is_empty() else "FAILED"))
	get_tree().quit(0 if failures.is_empty() else 1)


## Seconds per metre in a 10 m band (time there / metres dug there).
func _per_metre(band: int) -> float:
	var metres := float(_band_metres.get(band, 0.0))
	return float(_band_seconds.get(band, 0.0)) / metres if metres > 0.0 else 0.0

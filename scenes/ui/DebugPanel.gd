class_name DebugPanel
extends CanvasLayer
## Development-only tools (TECHNICAL_DESIGN §12). Toggle with F3.
## Removed automatically in release (non-debug) builds.
## Calls simulation objects only; it is never needed for normal play.

var _run: MiningRun
var _main: Node
var _panel: PanelContainer
var _info: Label
var _depth_spin: SpinBox
var _power_spin: SpinBox
var _speed_spin: SpinBox


func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	layer = 10


func setup(run: MiningRun, main: Node) -> void:
	if not OS.is_debug_build():
		return
	_run = run
	_main = main
	_build()
	_panel.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if _panel != null and event.is_action_pressed("toggle_debug_panel"):
		_panel.visible = not _panel.visible
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if _panel == null or not _panel.visible:
		return
	var block := _run.current_block
	_info.text = "FPS %d   nodes %d   time x%s   mode %s\nblocks broken %d   block %s %.1f/%.1f\nexpected break time %.2f s\nfinal: power %.1f, %.2f hits/s" % [
		Engine.get_frames_per_second(),
		get_tree().get_node_count(),
		str(Engine.time_scale),
		RunSimulation.Mode.keys()[_main.sim.mode],
		_run.state.blocks_broken,
		block.data.id if block else &"-",
		block.health if block else 0.0,
		block.max_health if block else 0.0,
		MiningService.expected_time_to_break(block.data, _run.stats, block.max_health) if block else 0.0,
		_run.stats.dig_power,
		_run.stats.dig_hits_per_second,
	]


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiStyle.panel())
	_panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_panel.offset_left = -480
	_panel.offset_right = -32
	_panel.offset_top = -300
	_panel.offset_bottom = 300
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_panel.add_child(box)
	box.add_child(UiStyle.label("DEBUG (F3)", 24, UiStyle.ACCENT))
	_info = UiStyle.label("", 18, UiStyle.TEXT_DIM)
	box.add_child(_info)

	var add_row := HBoxContainer.new()
	box.add_child(add_row)
	for pair in [[&"gold", 1000], [&"copper", 100], [&"iron", 100]]:
		var b := Button.new()
		b.text = "+%d %s" % [pair[1], pair[0]]
		b.pressed.connect(func() -> void: _run.state.wallet.add(pair[0], pair[1]))
		add_row.add_child(b)

	_depth_spin = _spin(box, "Depth (m)", 0, 100000, 1, _run.state.depth)
	var go := Button.new()
	go.text = "Set depth"
	go.pressed.connect(func() -> void: _go_to(_depth_spin.value))
	box.add_child(go)

	var combat_row := HBoxContainer.new()
	box.add_child(combat_row)
	var spawn := Button.new()
	spawn.text = "Spawn enemy"
	spawn.pressed.connect(_spawn_enemy)
	combat_row.add_child(spawn)
	var boss := Button.new()
	boss.text = "Go to boss gate"
	boss.pressed.connect(func() -> void:
		if _main.sim.gate_layer != null:
			_go_to(_main.sim.gate_layer.gate_depth() - 0.5))
	combat_row.add_child(boss)
	var xp := Button.new()
	xp.text = "+50 XP"
	xp.pressed.connect(func() -> void: XpService.add_xp(_run.state, 50, _main.sim.xp_curve))
	combat_row.add_child(xp)
	var heal := Button.new()
	heal.text = "Heal"
	heal.pressed.connect(func() -> void: _run.state.miner_life = _main.stats.max_life)
	combat_row.add_child(heal)

	_power_spin = _spin(box, "Base Dig Power", 0, 100000, 0.5, _main._base.dig_power)
	_power_spin.value_changed.connect(func(v: float) -> void: _main.debug_set_base_stat(StatIds.DIG_POWER, v))
	_speed_spin = _spin(box, "Base Dig Speed (hits/s)", 0.1, 100, 0.1, _main._base.dig_hits_per_second)
	_speed_spin.value_changed.connect(func(v: float) -> void: _main.debug_set_base_stat(StatIds.DIG_HITS_PER_SECOND, v))

	var time_row := HBoxContainer.new()
	box.add_child(time_row)
	for scale in [1.0, 10.0, 50.0]:
		var b := Button.new()
		b.text = "Time x%d" % int(scale)
		b.pressed.connect(func() -> void: Engine.time_scale = scale)
		time_row.add_child(b)

	var save_row := HBoxContainer.new()
	box.add_child(save_row)
	var save_now := Button.new()
	save_now.text = "Save now"
	save_now.pressed.connect(func() -> void: SaveManager.save_game())
	save_row.add_child(save_now)
	var reset := Button.new()
	reset.text = "Reset save"
	reset.pressed.connect(_reset_save)
	save_row.add_child(reset)


func _spawn_enemy() -> void:
	var sim: RunSimulation = _main.sim
	var layer := sim.state.current_layer
	if sim.mode == RunSimulation.Mode.MINING and layer != null and not layer.enemy_pool.is_empty():
		sim._start_encounter(layer.enemy_pool[0])


func _reset_save() -> void:
	SaveManager.delete_save()
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()


func _spin(parent: Control, caption: String, min_v: float, max_v: float, step: float, value: float) -> SpinBox:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var l := UiStyle.label(caption, 18)
	l.custom_minimum_size = Vector2(200, 0)
	row.add_child(l)
	var spin := SpinBox.new()
	spin.min_value = min_v
	spin.max_value = max_v
	spin.step = step
	spin.value = value
	spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spin)
	return spin


## Travels to the depth's biome first when it is another unlocked biome.
func _go_to(depth: float) -> void:
	var sim: RunSimulation = _main.sim
	var layer := sim.selector.layer_for_depth(depth)
	if layer != null and layer != sim.state.current_layer and sim.is_unlocked(layer):
		sim.travel_to(layer)
	_run.set_depth(depth)

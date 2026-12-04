class_name HUD
extends CanvasLayer
## Persistent HUD (GAME_DESIGN §4): top resource bar, left depth ruler,
## miner stats and bottom navigation. Reads state; never changes it.

signal upgrades_pressed
signal challenge_pressed
signal map_pressed

const ResourceCounterScene := preload("res://scenes/ui/components/ResourceCounter.tscn")
const FloatingTextScene := preload("res://scenes/ui/components/FloatingText.tscn")

var _types_by_id: Dictionary = {}  # StringName -> ResourceTypeData
var _counters: Dictionary = {}  # StringName -> ResourceCounter
var _depth_label: Label
var _layer_label: Label
var _layer_progress: ProgressBar
var _next_label: Label
var _floating_root: Control
var _layer: LayerData
var _stats_label: Label
var _upgrades_button: Button
var _upgrades_badge: Label
var _level_label: Label
var _xp_bar: ProgressBar
var _life_bar: ProgressBar
var _life_label: Label
var _boss_label: Label
var _challenge_button: Button
var _boss_bar_panel: PanelContainer
var _boss_bar: ProgressBar
var _boss_bar_label: Label
var _sim: RunSimulation
var _pace_label: Label
var _section_label: Label
var _pace := PaceMeter.new(30.0)
var _pace_clock: float = 0.0
var _pace_sample_timer: float = 0.0


func setup(resource_types: Array[ResourceTypeData], mine: MineState) -> void:
	var sorted := resource_types.duplicate()
	sorted.sort_custom(func(a: ResourceTypeData, b: ResourceTypeData) -> bool: return a.sort_order < b.sort_order)
	_build_top_bar(sorted, mine.wallet)
	_build_depth_panel()
	_build_nav_bar()
	_floating_root = Control.new()
	_floating_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_floating_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_floating_root)
	_on_layer_changed(mine.current_layer)
	_on_depth_changed(mine.depth)
	EventBus.resource_changed.connect(_on_resource_changed)
	EventBus.depth_changed.connect(_on_depth_changed)
	EventBus.layer_changed.connect(_on_layer_changed)


## Live combat/character readouts. Polled each frame: cheap, and keeps the
## HUD free of extra simulation signals.
func bind_sim(sim: RunSimulation) -> void:
	_sim = sim
	var bar := JunctionBar.new()
	bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	bar.offset_left = -350
	bar.offset_right = 350
	bar.offset_top = 84
	bar.offset_bottom = 194
	bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(bar)
	bar.setup(sim)


func _process(delta: float) -> void:
	if _sim == null:
		return
	var state := _sim.state
	var stats := _sim.stats
	_update_pace(delta)
	_update_section()
	_life_bar.max_value = stats.max_life
	_life_bar.value = maxf(state.miner_life, 0.0)
	if _sim.mode == RunSimulation.Mode.RECOVERING:
		_life_label.text = "Recovering... %.0f s" % ceilf(_sim.recovery_left)
	else:
		_life_label.text = "Life %d / %d" % [int(ceilf(maxf(state.miner_life, 0.0))), int(stats.max_life)]
	var need := _sim.xp_curve.xp_to_next(state.level)
	_level_label.text = "Level %d" % state.level
	_xp_bar.max_value = need
	_xp_bar.value = state.xp
	_xp_bar.tooltip_text = "XP %d / %d   Talent points: %d" % [state.xp, need, state.talent_points]
	# Boss gate
	var layer := state.current_layer
	if layer != null:
		var bottom := "Boss Gate" if _sim.gate_layer == layer else ("new pass" if not is_inf(_sim.pass_cap()) else "next biome")
		_next_label.text = "Pass %d. At %d m: %s" % [state.route.pass_number, layer.end_depth + 1, bottom]
	var boss := _sim.gate_boss()
	if boss == null:
		_boss_label.text = "No boss ahead"
	elif _sim.at_gate():
		_boss_label.text = "Boss Gate reached: %s\nFight it when you are ready." % boss.display_name
	else:
		_boss_label.text = "Boss at %d m: %s" % [int(_sim.gate_layer.gate_depth()), boss.display_name]
	_challenge_button.visible = _sim.can_challenge_boss()
	if _challenge_button.visible:
		var difficulty: int = _sim.boss_difficulty()
		_challenge_button.text = "Fight %s (%s)" % [boss.display_name, CombatService.DIFFICULTY_NAMES[difficulty]]
	var fighting_boss := _sim.mode == RunSimulation.Mode.COMBAT and _sim.encounter != null and _sim.encounter.is_boss()
	_boss_bar_panel.visible = fighting_boss
	if fighting_boss:
		_boss_bar.max_value = _sim.encounter.enemy.max_life
		_boss_bar.value = _sim.encounter.enemy_life
		_boss_bar_label.text = _sim.encounter.enemy.display_name


func bind_stats(stats: MinerStats) -> void:
	stats.changed.connect(func() -> void: _update_stats(stats))
	_update_stats(stats)


## Shows or hides the "can buy" badge on the Upgrades button.
func set_upgrades_badge(visible_badge: bool) -> void:
	_upgrades_badge.visible = visible_badge


## Pops a single line of text at a canvas position.
func show_text(canvas_position: Vector2, text_value: String, color: Color = UiStyle.ACCENT) -> void:
	var text: FloatingText = FloatingTextScene.instantiate()
	_floating_root.add_child(text)
	text.show_text(text_value, color, canvas_position)


## Pops "+N Name" texts at a canvas position, one line per resource.
func show_drops(canvas_position: Vector2, drops: Dictionary) -> void:
	var i := 0
	for resource_id in drops:
		var type: ResourceTypeData = _types_by_id.get(resource_id)
		var name := type.display_name if type != null else String(resource_id)
		var color := type.placeholder_color if type != null else UiStyle.TEXT
		var text: FloatingText = FloatingTextScene.instantiate()
		_floating_root.add_child(text)
		text.show_text("+%d %s" % [drops[resource_id], name], color, canvas_position + Vector2(0, -36 * i))
		i += 1


func _build_top_bar(types: Array, wallet: Wallet) -> void:
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", UiStyle.panel(false))
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_bottom = 64
	add_child(bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_child(row)
	for type: ResourceTypeData in types:
		_types_by_id[type.id] = type
		var counter: ResourceCounter = ResourceCounterScene.instantiate()
		row.add_child(counter)
		counter.setup(type, wallet.get_amount(type.id))
		_counters[type.id] = counter
	var level_box := HBoxContainer.new()
	level_box.add_theme_constant_override("separation", 12)
	row.add_child(level_box)
	_level_label = UiStyle.label("Level 1", 26, UiStyle.ACCENT)
	level_box.add_child(_level_label)
	_xp_bar = _bar(Color(0.45, 0.65, 0.95), Vector2(180, 14))
	_xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_xp_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	level_box.add_child(_xp_bar)
	_build_boss_bar()


func _bar(fill_color: Color, min_size: Vector2) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = min_size
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.2, 0.18, 0.16)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", bg)
	return bar


func _build_boss_bar() -> void:
	_boss_bar_panel = PanelContainer.new()
	_boss_bar_panel.add_theme_stylebox_override("panel", UiStyle.panel())
	_boss_bar_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_bar_panel.offset_top = 84
	_boss_bar_panel.offset_bottom = 170
	_boss_bar_panel.offset_left = -360
	_boss_bar_panel.offset_right = 360
	_boss_bar_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_boss_bar_panel.visible = false
	add_child(_boss_bar_panel)
	var box := VBoxContainer.new()
	_boss_bar_panel.add_child(box)
	_boss_bar_label = UiStyle.label("", 26, Color(1.0, 0.5, 0.45))
	_boss_bar_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_boss_bar_label)
	_boss_bar = _bar(Color(0.8, 0.18, 0.15), Vector2(0, 18))
	box.add_child(_boss_bar)


func _build_depth_panel() -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.panel())
	panel.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	panel.offset_left = 32
	panel.offset_top = -280
	panel.offset_right = 32 + 330
	panel.offset_bottom = 280
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	box.add_child(UiStyle.label("DEPTH", 22, UiStyle.TEXT_DIM))
	_depth_label = UiStyle.label("0 m", 56, UiStyle.ACCENT)
	box.add_child(_depth_label)
	_pace_label = UiStyle.label("", 20, UiStyle.TEXT_DIM)
	_pace_label.tooltip_text = "Mining pace over the last 30 seconds, and hits needed for the current block."
	_pace_label.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_child(_pace_label)
	_layer_label = UiStyle.label("", 28)
	box.add_child(_layer_label)
	_layer_progress = ProgressBar.new()
	_layer_progress.show_percentage = false
	_layer_progress.custom_minimum_size = Vector2(0, 14)
	var fill := StyleBoxFlat.new()
	fill.bg_color = UiStyle.ACCENT
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.2, 0.18, 0.16)
	_layer_progress.add_theme_stylebox_override("fill", fill)
	_layer_progress.add_theme_stylebox_override("background", bg)
	box.add_child(_layer_progress)
	_section_label = UiStyle.label("", 20)
	_section_label.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_child(_section_label)
	_next_label = UiStyle.label("", 20, UiStyle.TEXT_DIM)
	box.add_child(_next_label)
	_boss_label = UiStyle.label("", 20, Color(1.0, 0.55, 0.45))
	box.add_child(_boss_label)
	box.add_child(HSeparator.new())
	box.add_child(UiStyle.label("MINER", 22, UiStyle.TEXT_DIM))
	_life_label = UiStyle.label("", 20)
	box.add_child(_life_label)
	_life_bar = _bar(Color(0.8, 0.22, 0.2), Vector2(0, 12))
	box.add_child(_life_bar)
	_stats_label = UiStyle.label("", 20)
	box.add_child(_stats_label)


func _build_nav_bar() -> void:
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", UiStyle.panel(false))
	bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bar.offset_top = -88
	bar.offset_bottom = -16
	bar.offset_left = -360
	bar.offset_right = 360
	bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(bar)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_child(row)
	_upgrades_button = Button.new()
	_upgrades_button.text = "Upgrades (U)"
	_upgrades_button.custom_minimum_size = Vector2(240, 48)
	_upgrades_button.add_theme_font_size_override("font_size", 22)
	_upgrades_button.pressed.connect(func() -> void: upgrades_pressed.emit())
	row.add_child(_upgrades_button)
	_upgrades_badge = UiStyle.label("!", 26, Color(0.1, 0.08, 0.05))
	var badge_box := StyleBoxFlat.new()
	badge_box.bg_color = UiStyle.ACCENT
	badge_box.set_corner_radius_all(14)
	badge_box.content_margin_left = 10
	badge_box.content_margin_right = 10
	_upgrades_badge.add_theme_stylebox_override("normal", badge_box)
	_upgrades_badge.add_theme_constant_override("outline_size", 0)
	_upgrades_badge.tooltip_text = "An upgrade is affordable"
	_upgrades_badge.mouse_filter = Control.MOUSE_FILTER_PASS
	_upgrades_badge.visible = false
	row.add_child(_upgrades_badge)
	var map_button := Button.new()
	map_button.text = "Map (M)"
	map_button.custom_minimum_size = Vector2(160, 48)
	map_button.add_theme_font_size_override("font_size", 22)
	map_button.pressed.connect(func() -> void: map_pressed.emit())
	row.add_child(map_button)
	_challenge_button = Button.new()
	_challenge_button.custom_minimum_size = Vector2(340, 48)
	_challenge_button.add_theme_font_size_override("font_size", 22)
	_challenge_button.add_theme_color_override("font_color", Color(1.0, 0.6, 0.5))
	_challenge_button.tooltip_text = "Rough estimate, not a promise. Losing costs nothing: the miner recovers and keeps mining."
	_challenge_button.visible = false
	_challenge_button.pressed.connect(func() -> void: challenge_pressed.emit())
	row.add_child(_challenge_button)


const LANE_NAMES := ["Left", "Middle", "Right"]


## Tunnel Map position: section, lane and the section's Trait (GAME_DESIGN §6).
func _update_section() -> void:
	var nav := _sim.navigator
	var t := nav.current_trait()
	var layer := nav.current_layer()
	if t == null or layer == null:
		_section_label.text = ""
		return
	var lane := _sim.state.route.lane
	var lane_name: String = LANE_NAMES[lane] if lane < LANE_NAMES.size() else "Lane %d" % (lane + 1)
	_section_label.text = "Section %d/%d, %s lane\n%s" % [layer.row_for_depth(_sim.state.depth) + 1, layer.row_count(), lane_name, t.display_name]
	_section_label.add_theme_color_override("font_color", t.color)
	_section_label.tooltip_text = t.description


## Metres per minute and hits per block (GAME_DESIGN §5 feedback).
func _update_pace(delta: float) -> void:
	_pace_clock += delta
	_pace_sample_timer += delta
	if _pace_sample_timer >= 0.5:
		_pace_sample_timer = 0.0
		_pace.record(_pace_clock, _sim.state.depth)
	var block := _sim.mining.current_block
	var hits := MiningService.hits_to_break(block.max_health, _sim.stats) if block != null else -1
	var pace := "%.1f m/min" % _pace.metres_per_minute() if _pace.span() >= 5.0 else "-- m/min"
	_pace_label.text = "%s   %s" % [pace, ("%d hit%s / block" % [hits, "" if hits == 1 else "s"]) if hits > 0 else ""]


func _update_stats(stats: MinerStats) -> void:
	_stats_label.text = "Dig Power %s\nDig Speed %s\nDamage %s   Armor %s\nAttack Speed %s" % [
		StatIds.format_value(StatIds.DIG_POWER, stats.dig_power),
		StatIds.format_value(StatIds.DIG_HITS_PER_SECOND, stats.dig_hits_per_second),
		StatIds.format_value(StatIds.DAMAGE, stats.damage),
		StatIds.format_value(StatIds.ARMOR, stats.armor),
		StatIds.format_value(StatIds.ATTACK_SPEED, stats.attack_speed)]


func _on_resource_changed(resource_id: StringName, new_amount: int, delta: int) -> void:
	var counter: ResourceCounter = _counters.get(resource_id)
	if counter != null:
		counter.set_amount(new_amount, delta > 0)


func _on_depth_changed(depth: float) -> void:
	_depth_label.text = "%d m" % int(floor(depth))
	if _layer != null:
		var span := float(_layer.end_depth + 1 - _layer.start_depth)
		_layer_progress.max_value = span
		_layer_progress.value = clampf(depth - _layer.start_depth, 0.0, span)


func _on_layer_changed(layer: LayerData) -> void:
	_layer = layer
	if layer == null:
		return
	_layer_label.text = layer.display_name

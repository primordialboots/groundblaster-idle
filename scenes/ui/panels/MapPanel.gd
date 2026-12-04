class_name MapPanel
extends PanelContainer
## The Map panel (GAME_DESIGN §6, key M): the current biome's Tunnel Map,
## the route taken, and the rows the Lantern lights. Clicking a lit section
## in the next row plans that lane. Reads the simulation; plans go through
## RunSimulation.choose_lane(). Does not pause mining.
## It also lists the biomes (GAME_DESIGN §6 "Biomes as levels"): travel to
## any unlocked biome, and the "Stay in this biome" switch.

## The player travelled to a biome (Main saves).
signal travelled

const CELL := Vector2(170, 64)
const GAP := 8.0

var _sim: RunSimulation
var _title: Label
var _grid: Control
var _policy_label: Label
var _avoid_button: Button
var _stay_button: Button
## Layer -> travel Button.
var _biome_buttons: Dictionary = {}
var _open := false


func setup(sim: RunSimulation) -> void:
	_sim = sim
	add_theme_stylebox_override("panel", UiStyle.panel())
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -320
	offset_right = 320
	offset_top = -350
	offset_bottom = 350
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	mouse_filter = Control.MOUSE_FILTER_STOP
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	_title = UiStyle.label("", 28, UiStyle.ACCENT)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	var close := Button.new()
	close.text = "Close (M)"
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(func() -> void: set_open(false))
	head.add_child(close)
	box.add_child(UiStyle.label("Lit sections show their Trait. Click a lit section in the next row to plan your route.", 18, UiStyle.TEXT_DIM))
	_grid = Control.new()
	_grid.mouse_filter = Control.MOUSE_FILTER_STOP
	_grid.draw.connect(_draw_grid)
	_grid.gui_input.connect(_on_grid_input)
	box.add_child(_grid)
	box.add_child(HSeparator.new())
	box.add_child(UiStyle.label("ROUTE PREFERENCE (used when you do not choose)", 18, UiStyle.TEXT_DIM))
	_policy_label = UiStyle.label("", 20)
	box.add_child(_policy_label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var cycle := Button.new()
	cycle.text = "Change first choice"
	cycle.focus_mode = Control.FOCUS_NONE
	cycle.pressed.connect(_rotate_order)
	row.add_child(cycle)
	_avoid_button = Button.new()
	_avoid_button.focus_mode = Control.FOCUS_NONE
	_avoid_button.pressed.connect(func() -> void:
		_sim.state.route.policy.avoid_unstable = not _sim.state.route.policy.avoid_unstable)
	row.add_child(_avoid_button)
	_stay_button = Button.new()
	_stay_button.focus_mode = Control.FOCUS_NONE
	_stay_button.tooltip_text = "On: at the bottom of a biome whose boss is beaten, start a new pass here instead of going deeper."
	_stay_button.pressed.connect(func() -> void:
		var policy := _sim.state.route.policy
		policy.stay_in_biome = not policy.stay_in_biome
		_sim.on_policy_changed())
	row.add_child(_stay_button)
	box.add_child(HSeparator.new())
	box.add_child(UiStyle.label("BIOMES (travel to the top of an unlocked biome)", 18, UiStyle.TEXT_DIM))
	var biomes := HBoxContainer.new()
	biomes.add_theme_constant_override("separation", 10)
	box.add_child(biomes)
	for layer in _sim.selector.layers:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(190, 0)
		b.pressed.connect(func() -> void:
			if _sim.travel_to(layer):
				travelled.emit())
		biomes.add_child(b)
		_biome_buttons[layer] = b
	visible = false


func is_open() -> bool:
	return _open


func toggle() -> void:
	set_open(not _open)


func set_open(value: bool) -> void:
	_open = value
	visible = value


func _process(_delta: float) -> void:
	if not visible or _sim == null:
		return
	var layer := _sim.navigator.current_layer()
	var map := _sim.navigator.current_map()
	if layer == null or map == null:
		_title.text = "No Tunnel Map here"
		_grid.custom_minimum_size = Vector2.ZERO
	else:
		_title.text = "%s, pass %d" % [layer.display_name, _sim.state.route.pass_number]
		_grid.custom_minimum_size = Vector2(map.lanes * (CELL.x + GAP) - GAP, map.rows * (CELL.y + GAP) - GAP)
	var policy := _sim.state.route.policy
	var names: Array[String] = []
	for id in policy.trait_order:
		names.append(String(id).capitalize())
	_policy_label.text = "Order: " + ", ".join(names)
	_avoid_button.text = "Avoid Unstable Tunnels: %s" % ("On" if policy.avoid_unstable else "Off")
	_stay_button.text = "Stay in this biome: %s" % ("On" if policy.stay_in_biome else "Off")
	_update_biomes()
	_grid.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		set_open(false)
		get_viewport().set_input_as_handled()


## Rows the miner can see: everything passed, plus the Lantern's reach.
func _lit_until() -> int:
	var layer := _sim.navigator.current_layer()
	return layer.row_for_depth(_sim.state.depth) + _sim.navigator.lookahead_rows


func _cell_rect(row: int, lane: int) -> Rect2:
	return Rect2(Vector2(lane * (CELL.x + GAP), row * (CELL.y + GAP)), CELL)


func _draw_grid() -> void:
	var map := _sim.navigator.current_map() if _sim != null else null
	var layer := _sim.navigator.current_layer() if _sim != null else null
	if map == null or layer == null:
		return
	var font := ThemeDB.fallback_font
	var route := _sim.state.route
	var here_row := layer.row_for_depth(_sim.state.depth)
	var lit := _lit_until()
	var next_choice := _sim.navigator.upcoming_choice(_sim.state.depth)
	var reachable := _sim.navigator.options()
	for r in map.rows:
		for l in map.lanes:
			var rect := _cell_rect(r, l)
			var t := map.trait_at(r, l)
			var is_lit := r <= lit
			var taken := r < route.taken.size() and route.taken[r] == l and r <= here_row
			var fill := t.color.darkened(0.6) if is_lit and t != null else Color(0.07, 0.07, 0.1)
			_grid.draw_rect(rect, fill)
			var label := t.display_name if is_lit and t != null else "?"
			var color := t.color if is_lit and t != null else UiStyle.TEXT_DIM
			_grid.draw_string(font, rect.position + Vector2(10, 26), label, HORIZONTAL_ALIGNMENT_LEFT, CELL.x - 16, 18, color)
			if r == here_row and l == route.lane:
				_grid.draw_string(font, rect.position + Vector2(10, 50), "You are here", HORIZONTAL_ALIGNMENT_LEFT, CELL.x - 16, 15, UiStyle.ACCENT)
				_grid.draw_rect(rect, UiStyle.ACCENT, false, 3.0)
			elif taken:
				_grid.draw_rect(rect, UiStyle.ACCENT.darkened(0.3), false, 2.0)
			elif r == here_row + 1 and l == next_choice and l in reachable:
				_grid.draw_string(font, rect.position + Vector2(10, 50), "Next" + (" (planned)" if route.planned_lane >= 0 else " (auto)"), HORIZONTAL_ALIGNMENT_LEFT, CELL.x - 16, 15, Color.WHITE)
				_grid.draw_rect(rect, Color.WHITE, false, 2.0)


func _on_grid_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	var map := _sim.navigator.current_map()
	var layer := _sim.navigator.current_layer()
	if map == null or layer == null:
		return
	var next_row := layer.row_for_depth(_sim.state.depth) + 1
	for l in map.lanes:
		if _cell_rect(next_row, l).has_point(event.position):
			_sim.choose_lane(l)
			_grid.queue_redraw()
			return


## Moves the first Trait in the order to the end, so players can cycle
## which Trait the Route Preference wants most.
func _rotate_order() -> void:
	var order := _sim.state.route.policy.trait_order
	if order.size() > 1:
		order.append(order.pop_front())


func _update_biomes() -> void:
	var unlocked := _sim.unlocked_layers()
	var previous: LayerData = null
	for layer in _sim.selector.layers:
		var b: Button = _biome_buttons[layer]
		var here := layer == _sim.state.current_layer
		if not layer in unlocked:
			var gate_boss := previous.boss.display_name if previous != null and previous.boss != null else "the boss"
			b.text = "%s\n(beat %s)" % [layer.display_name, gate_boss]
			b.disabled = true
		elif here:
			b.text = "%s\nNew pass here" % layer.display_name
			b.disabled = not _sim.can_travel()
		else:
			b.text = "%s\nTravel" % layer.display_name
			b.disabled = not _sim.can_travel()
		previous = layer

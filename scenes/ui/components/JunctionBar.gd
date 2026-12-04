class_name JunctionBar
extends PanelContainer
## The choice bar shown about 10 seconds before a Junction (GAME_DESIGN §6).
## Mining never waits for it: if the player does not choose, the Route
## Preference does. Reads the simulation; only asks it to plan a lane.

const ARROWS := {-1: "<", 0: "v", 1: ">"}
const KEYS := {-1: "Left", 0: "Up", 1: "Right"}

var _sim: RunSimulation
var _title: Label
var _row: HBoxContainer
var _buttons: Array[Button] = []
var _lanes: Array[int] = []


func setup(sim: RunSimulation) -> void:
	_sim = sim
	add_theme_stylebox_override("panel", UiStyle.panel())
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	_title = UiStyle.label("", 22, UiStyle.TEXT)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 10)
	box.add_child(_row)
	for i in 3:
		var b := Button.new()
		b.custom_minimum_size = Vector2(210, 52)
		b.add_theme_font_size_override("font_size", 19)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_on_pressed.bind(i))
		_row.add_child(b)
		_buttons.append(b)
	visible = false


func _process(_delta: float) -> void:
	if _sim == null:
		return
	var open := _sim.choice_open()
	var options: Array[Dictionary] = []
	if open:
		options = _sim.navigator.junction_options(_sim.state.depth)
	visible = open and not options.is_empty()
	if not visible:
		return
	var seconds := _sim.mining.seconds_to_junction()
	_title.text = "Junction ahead: choose your route  (%d s)" % int(ceilf(seconds)) if seconds > 0.05 else "Junction!"
	var lane := _sim.state.route.lane
	var planned := _sim.state.route.planned_lane
	_lanes.clear()
	for i in _buttons.size():
		var b := _buttons[i]
		if i >= options.size():
			b.visible = false
			continue
		var o: Dictionary = options[i]
		var t: RouteTraitData = o["trait"]
		var step := clampi(int(o["lane"]) - lane, -1, 1)
		_lanes.append(int(o["lane"]))
		b.visible = true
		var mark := ""
		if bool(o["chosen"]):
			mark = "  [chosen]" if planned >= 0 else "  [auto]"
		b.text = "%s %s%s" % [ARROWS[step], t.display_name if t != null else "?", mark]
		b.tooltip_text = "%s\n%s key: take this route.%s" % [t.description if t != null else "", KEYS[step],
			"\nChanging lane costs a few blocks of sideways digging." if step != 0 else ""]
		b.add_theme_color_override("font_color", t.color if t != null else UiStyle.TEXT)
		b.add_theme_color_override("font_hover_color", (t.color if t != null else UiStyle.TEXT).lightened(0.2))
		b.modulate = Color.WHITE if bool(o["chosen"]) else Color(1, 1, 1, 0.6)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.pressed or event.echo:
		return
	var step := 0
	match (event as InputEventKey).keycode:
		KEY_LEFT:
			step = -1
		KEY_UP:
			step = 0
		KEY_RIGHT:
			step = 1
		_:
			return
	if _sim.choose_lane(_sim.state.route.lane + step):
		get_viewport().set_input_as_handled()


func _on_pressed(index: int) -> void:
	if index < _lanes.size():
		_sim.choose_lane(_lanes[index])

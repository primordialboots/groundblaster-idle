class_name HUD
extends CanvasLayer
## Persistent HUD (GAME_DESIGN §4): top resource bar and left depth ruler.
## Reads state through EventBus; never changes it.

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


func setup(resource_types: Array[ResourceTypeData], mine: MineState) -> void:
	var sorted := resource_types.duplicate()
	sorted.sort_custom(func(a: ResourceTypeData, b: ResourceTypeData) -> bool: return a.sort_order < b.sort_order)
	_build_top_bar(sorted, mine.wallet)
	_build_depth_panel()
	_floating_root = Control.new()
	_floating_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_floating_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_floating_root)
	_on_layer_changed(mine.current_layer)
	_on_depth_changed(mine.depth)
	EventBus.resource_changed.connect(_on_resource_changed)
	EventBus.depth_changed.connect(_on_depth_changed)
	EventBus.layer_changed.connect(_on_layer_changed)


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
	row.add_theme_constant_override("separation", 48)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_child(row)
	for type: ResourceTypeData in types:
		_types_by_id[type.id] = type
		var counter: ResourceCounter = ResourceCounterScene.instantiate()
		row.add_child(counter)
		counter.setup(type, wallet.get_amount(type.id))
		_counters[type.id] = counter


func _build_depth_panel() -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.panel())
	panel.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	panel.offset_left = 32
	panel.offset_top = -130
	panel.offset_right = 32 + 300
	panel.offset_bottom = 130
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	box.add_child(UiStyle.label("DEPTH", 22, UiStyle.TEXT_DIM))
	_depth_label = UiStyle.label("0 m", 56, UiStyle.ACCENT)
	box.add_child(_depth_label)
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
	_next_label = UiStyle.label("", 20, UiStyle.TEXT_DIM)
	box.add_child(_next_label)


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
	_next_label.text = "Layer ends at %d m" % (layer.end_depth + 1)

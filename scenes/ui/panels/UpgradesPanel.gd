class_name UpgradesPanel
extends PanelContainer
## Upgrades panel (GAME_DESIGN §4, §12). Slides over the shaft from the right
## and does not pause mining. Reads costs and previews from UpgradeService;
## purchases go through UpgradeService.purchase().

signal closed

const WIDTH := 620.0
const SLIDE_SECONDS := 0.18

var _service: UpgradeService
var _base_stats: MinerBaseStatsData
var _stats: MinerStats
var _types_by_id: Dictionary = {}
var _rows: Dictionary = {}  # StringName -> Dictionary of controls
var _dirty := true
var _open := false
var _tween: Tween


func setup(service: UpgradeService, base_stats: MinerBaseStatsData, stats: MinerStats, resource_types: Array[ResourceTypeData]) -> void:
	_service = service
	_base_stats = base_stats
	_stats = stats
	for t in resource_types:
		_types_by_id[t.id] = t
	add_theme_stylebox_override("panel", UiStyle.panel())
	set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	offset_top = 96
	offset_bottom = -120
	offset_left = -WIDTH - 32
	offset_right = -32
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	visible = false
	EventBus.resource_changed.connect(_on_resource_changed)
	EventBus.depth_changed.connect(_on_depth_changed)
	service.upgrade_purchased.connect(func(_u: UpgradeData, _l: int) -> void: _dirty = true)
	stats.changed.connect(func() -> void: _dirty = true)


func _on_resource_changed(_id: StringName, _amount: int, _delta: int) -> void:
	_dirty = true


func _on_depth_changed(_depth: float) -> void:
	_dirty = true


func is_open() -> bool:
	return _open


func toggle() -> void:
	set_open(not _open)


func set_open(value: bool) -> void:
	if value == _open:
		return
	_open = value
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	if value:
		visible = true
		_dirty = true
		modulate.a = 0.0
		_tween.tween_property(self, "modulate:a", 1.0, SLIDE_SECONDS)
	else:
		_tween.tween_property(self, "modulate:a", 0.0, SLIDE_SECONDS)
		_tween.tween_callback(func() -> void: visible = false)
		closed.emit()


func _process(_delta: float) -> void:
	if visible and _dirty:
		_dirty = false
		_refresh()


func _build() -> void:
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	add_child(root)
	var header := HBoxContainer.new()
	root.add_child(header)
	var title := UiStyle.label("UPGRADES", 30, UiStyle.ACCENT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close := Button.new()
	close.text = "Close"
	close.pressed.connect(func() -> void: set_open(false))
	header.add_child(close)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 12)
	scroll.add_child(list)

	for u in _service.upgrades:
		list.add_child(_build_row(u))


func _build_row(u: UpgradeData) -> Control:
	var card := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.16, 0.145, 0.135)
	box.set_corner_radius_all(4)
	box.set_content_margin_all(12)
	card.add_theme_stylebox_override("panel", box)
	card.tooltip_text = u.description

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)

	var top := HBoxContainer.new()
	col.add_child(top)
	var name_label := UiStyle.label(u.display_name, 24)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name_label)
	var level_label := UiStyle.label("", 20, UiStyle.TEXT_DIM)
	top.add_child(level_label)

	var desc := UiStyle.label(u.description, 17, UiStyle.TEXT_DIM)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(desc)

	var effect := UiStyle.label("", 20, UiStyle.ACCENT)
	col.add_child(effect)

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	col.add_child(bottom)
	var costs := HBoxContainer.new()
	costs.add_theme_constant_override("separation", 16)
	costs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(costs)
	var buy := Button.new()
	buy.custom_minimum_size = Vector2(150, 44)
	buy.add_theme_font_size_override("font_size", 20)
	buy.pressed.connect(func() -> void: _service.purchase(u.id))
	bottom.add_child(buy)

	_rows[u.id] = {"level": level_label, "effect": effect, "costs": costs, "buy": buy}
	return card


func _refresh() -> void:
	for u in _service.upgrades:
		var row: Dictionary = _rows[u.id]
		var level := _service.get_level(u.id)
		var status := _service.check(u.id)
		(row["level"] as Label).text = "Lv %d%s" % [level, "/%d" % u.max_level if u.max_level > 0 else ""]
		var stat := u.get_stat_id()
		var now := _stats.get_stat(stat)
		var effect: Label = row["effect"]
		if status == UpgradeService.Status.MAXED:
			effect.text = "%s %s (max)" % [StatIds.display_name(stat), StatIds.format_value(stat, now)]
		else:
			var next := _service.preview_stats(_base_stats, u.id).get_stat(stat)
			var gain := "  (+%d%%)" % roundi((next / now - 1.0) * 100.0) if now > 0.0 and next > now else ""
			var jump := "  Big jump!" if u.next_is_milestone(level) else ""
			effect.text = "%s %s  ->  %s%s%s" % [StatIds.display_name(stat), StatIds.format_value(stat, now), StatIds.format_value(stat, next), gain, jump]
		_fill_costs(row["costs"], u.id, status)
		var buy: Button = row["buy"]
		match status:
			UpgradeService.Status.OK:
				buy.text = "Buy"
				buy.disabled = false
			UpgradeService.Status.CANNOT_AFFORD:
				buy.text = "Buy"
				buy.disabled = true
			UpgradeService.Status.MAXED:
				buy.text = "Maxed"
				buy.disabled = true
			UpgradeService.Status.LOCKED:
				buy.text = "Reach %d m" % int(u.unlock_depth)
				buy.disabled = true
			_:
				buy.text = "-"
				buy.disabled = true


func _fill_costs(container: HBoxContainer, upgrade_id: StringName, status: UpgradeService.Status) -> void:
	for c in container.get_children():
		c.queue_free()
	if status == UpgradeService.Status.MAXED:
		return
	var cost := _service.next_cost(upgrade_id)
	for resource_id in cost:
		var type: ResourceTypeData = _types_by_id.get(resource_id)
		var have := _service.state.wallet.get_amount(resource_id)
		var need := int(cost[resource_id])
		var item := HBoxContainer.new()
		item.add_theme_constant_override("separation", 6)
		var swatch := ColorRect.new()
		swatch.color = type.placeholder_color if type != null else Color.WHITE
		swatch.custom_minimum_size = Vector2(16, 16)
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		item.add_child(swatch)
		var color := UiStyle.TEXT if have >= need else Color(0.9, 0.4, 0.35)
		item.add_child(UiStyle.label(ResourceCounter.format_amount(need), 20, color))
		container.add_child(item)

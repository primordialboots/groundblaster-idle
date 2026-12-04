class_name ResourceCounter
extends HBoxContainer
## Icon plus amount for one resource in the top bar.

var resource_type: ResourceTypeData
var _icon: Control
var _amount_label: Label
var _flash: float = 0.0


func setup(type: ResourceTypeData, amount: int) -> void:
	resource_type = type
	add_theme_constant_override("separation", 10)
	if type.icon != null:
		var tex := TextureRect.new()
		tex.texture = type.icon
		tex.custom_minimum_size = Vector2(32, 32)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_icon = tex
	else:
		var swatch := ColorRect.new()
		swatch.color = type.placeholder_color
		swatch.custom_minimum_size = Vector2(26, 26)
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_icon = swatch
	add_child(_icon)
	var name_label := UiStyle.label(type.display_name, 24, UiStyle.TEXT_DIM)
	add_child(name_label)
	_amount_label = UiStyle.label("", 30)
	_amount_label.custom_minimum_size = Vector2(110, 0)
	add_child(_amount_label)
	set_amount(amount)


func set_amount(amount: int, flash: bool = false) -> void:
	_amount_label.text = format_amount(amount)
	if flash:
		_flash = 1.0


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 3.0, 0.0)
		_amount_label.add_theme_color_override("font_color", UiStyle.TEXT.lerp(UiStyle.ACCENT, _flash))


static func format_amount(amount: int) -> String:
	if amount < 10000:
		return str(amount)
	if amount < 1000000:
		return "%.1fK" % (amount / 1000.0)
	return "%.2fM" % (amount / 1000000.0)

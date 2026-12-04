class_name FloatingText
extends Label
## "+2 Copper" style pop that rises and fades, then frees itself.

const RISE_PIXELS := 70.0
const DURATION := 1.1


func show_text(value: String, color: Color, at: Vector2) -> void:
	text = value
	add_theme_font_size_override("font_size", 28)
	add_theme_color_override("font_color", color)
	add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	add_theme_constant_override("outline_size", 6)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	reset_size()
	position = (at - size / 2.0).round()
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "position:y", position.y - RISE_PIXELS, DURATION).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(self, "modulate:a", 0.0, DURATION * 0.5).set_delay(DURATION * 0.5)
	tween.chain().tween_callback(queue_free)

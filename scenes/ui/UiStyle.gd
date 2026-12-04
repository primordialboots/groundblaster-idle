class_name UiStyle
extends RefCounted
## Shared prototype UI styling: dark charcoal panels, warm text, gold accents
## (ASSET_GUIDE §1). Real UI art comes later.

const PANEL_BG := Color(0.11, 0.10, 0.10, 0.88)
const PANEL_BORDER := Color(0.55, 0.44, 0.22)
const TEXT := Color(0.92, 0.88, 0.80)
const TEXT_DIM := Color(0.66, 0.62, 0.56)
const ACCENT := Color(0.95, 0.78, 0.25)


static func panel(border: bool = true) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = PANEL_BG
	box.set_corner_radius_all(6)
	box.set_content_margin_all(14)
	if border:
		box.border_color = PANEL_BORDER
		box.set_border_width_all(2)
	return box


static func label(text: String, size: int, color: Color = TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 4)
	return l

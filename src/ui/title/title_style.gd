class_name TitleStyle
extends RefCounted
## Placeholder styling for the title and settings screens in the Undercroft
## palette (charcoal, navy, amber). Final title art is a Codex request.


static func panel() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(UiPalette.CHARCOAL, 0.94)
	s.border_color = UiPalette.AMBER
	s.set_border_width_all(2)
	s.set_corner_radius_all(4)
	s.set_content_margin_all(24)
	return s


static func heading(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 28)
	l.add_theme_color_override("font_color", UiPalette.AMBER)
	return l


static func button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(240, 44)
	b.add_theme_color_override("font_color", UiPalette.TEXT)
	b.add_theme_color_override("font_hover_color", UiPalette.AMBER)
	b.add_theme_stylebox_override("normal", _box(UiPalette.NAVY))
	b.add_theme_stylebox_override("hover", _box(UiPalette.NAVY.lightened(0.15)))
	b.add_theme_stylebox_override("pressed", _box(UiPalette.NAVY.darkened(0.3)))
	b.add_theme_stylebox_override("focus", _box(UiPalette.NAVY.lightened(0.15)))
	return b


static func _box(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = UiPalette.TEXT_DIM
	s.set_border_width_all(1)
	s.set_corner_radius_all(3)
	s.set_content_margin_all(8)
	return s

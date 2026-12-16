class_name UiChrome
extends RefCounted
## Textured frames from assets/ui/chrome (the art thread's panels and buttons). Every
## function falls back to a flat style when the PNG is missing, so a layout never breaks.

const DIR := "res://assets/ui/chrome/"


## A nine-slice panel: kind = slate (default), dark, alert or tooltip.
static func panel(kind: String = "slate", content_margin: float = 16.0) -> StyleBox:
	var texture: Texture2D = _load("panel_%s.png" % kind)
	if texture == null:
		var flat := StyleBoxFlat.new()
		flat.bg_color = Color(UiPalette.NAVY, 0.92)
		flat.border_color = UiPalette.TEAL
		flat.set_border_width_all(1)
		flat.set_content_margin_all(content_margin)
		flat.set_corner_radius_all(3)
		return flat
	var style := StyleBoxTexture.new()
	style.texture = texture
	style.set_texture_margin_all(16.0)
	style.set_content_margin_all(content_margin)
	return style


## A button frame: tone = slate or gold, state = normal, hover, pressed or disabled.
static func button(tone: String, state: String) -> StyleBox:
	var texture: Texture2D = _load("button_%s_%s.png" % [tone, state])
	if texture == null:
		var flat := StyleBoxFlat.new()
		flat.bg_color = UiPalette.AMBER if tone == "gold" else UiPalette.NAVY
		flat.border_color = UiPalette.AMBER if tone == "gold" else UiPalette.TEAL
		flat.set_border_width_all(1)
		flat.set_content_margin_all(8)
		flat.set_corner_radius_all(3)
		return flat
	var style := StyleBoxTexture.new()
	style.texture = texture
	style.set_texture_margin_all(8.0)
	style.set_content_margin_all(8.0)
	return style


static func _load(file: String) -> Texture2D:
	var path: String = DIR + file
	return load(path) as Texture2D if ResourceLoader.exists(path) else null

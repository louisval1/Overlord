class_name UiSkin
extends RefCounted
## The art indirection for the dock and flyout. Icons resolve by id in this order, so new art
## drops in by adding files, with no code change:
##   1. res://assets/ui/dock/<id>.png            (Codex dock art)
##   2. res://assets/ui/toolbar/<fallback>.png   (the existing tool icons, via the config's fallback_icon)
##   3. a code-drawn glyph from PlaceholderIcons
## Frames come from UiChrome (assets/ui/chrome). If res://assets/ui/dock/dock_theme.tres exists it is
## applied as the Theme of the whole dock (button states drawn by art instead of the code styles).

const ART_DIR := "res://assets/ui/dock/"
const TOOLBAR_DIR := "res://assets/ui/toolbar/"
const THEME_PATH := "res://assets/ui/dock/dock_theme.tres"

## Icons that live outside the two icon folders: id -> path.
const OVERRIDES := {"tool_trap": "res://assets/ui/icons/alerts/trap_fired.png"}

static var _cache: Dictionary = {}


## Icon for `id` (art, then fallback file, then placeholder glyph); null when nothing exists.
static func icon(id: String, fallback: String = "") -> Texture2D:
	var key: String = id + "|" + fallback
	if _cache.has(key):
		return _cache[key]
	var found: Texture2D = _load(ART_DIR + id + ".png")
	if found == null and OVERRIDES.has(id):
		found = _load(String(OVERRIDES[id]))
	if found == null and fallback != "":
		found = _load(ART_DIR + fallback + ".png")
	if found == null and fallback != "":
		found = _load(TOOLBAR_DIR + fallback + ".png")
	if found == null:
		found = _load(TOOLBAR_DIR + id + ".png")
	if found == null:
		found = PlaceholderIcons.glyph(id)
	if found == null and fallback != "":
		found = PlaceholderIcons.glyph(fallback)
	_cache[key] = found
	return found


## Drops the icon cache (art files added at runtime, tests).
static func clear_cache() -> void:
	_cache.clear()


## The art theme for the dock, or null when none ships yet.
static func theme() -> Theme:
	return load(THEME_PATH) as Theme if ResourceLoader.exists(THEME_PATH) else null


## Panel frame of the dock and flyout.
static func panel(kind: String = "dark") -> StyleBox:
	var style: StyleBox = UiChrome.panel(kind, 8.0)
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	return style


## A flat colour swatch texture (floor choices until swatch art exists).
static func swatch(colour: Color, size: int = 32) -> Texture2D:
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	image.fill(UiPalette.TEXT)
	image.fill_rect(Rect2i(2, 2, size - 4, size - 4), colour)
	return ImageTexture.create_from_image(image)


## Frames a dock or flyout button in every state (normal, hover, pressed, disabled) with a bright
## 3 px focus outline. `active` uses the gold frame and dark text (state is never colour alone: the
## frame also changes). font_px > 0 sets the font size.
static func style_button(button: Button, active: bool, font_px: int = 0) -> void:
	for state: String in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, UiChrome.button("gold" if active or state == "pressed" else "slate", "normal"))
	button.add_theme_stylebox_override("disabled", UiChrome.button("slate", "disabled"))
	var colour: Color = UiPalette.CHARCOAL if active else UiPalette.TEXT
	button.add_theme_color_override("font_color", colour)
	button.add_theme_color_override("font_hover_color", colour)
	button.add_theme_color_override("font_focus_color", colour)
	button.add_theme_color_override("font_pressed_color", UiPalette.CHARCOAL)
	button.add_theme_color_override("font_disabled_color", UiPalette.TEXT_DIM)
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.set_border_width_all(3)
	focus.border_color = UiPalette.TEXT
	button.add_theme_stylebox_override("focus", focus)
	if font_px > 0:
		button.add_theme_font_size_override("font_size", font_px)


static func _load(path: String) -> Texture2D:
	return load(path) as Texture2D if ResourceLoader.exists(path) else null

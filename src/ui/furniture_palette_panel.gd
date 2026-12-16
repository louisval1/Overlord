class_name FurniturePalettePanel
extends PanelContainer
## Furniture palette (design/zones-and-furniture.md section 3): lists the pieces of one
## zone type; clicking an enabled row selects the piece and activates the FURNITURE tool.
## Shows data only; the pieces and reasons come from FurniturePalette.
## Each piece is a visual card (a Button: thumbnail icon, name, cost, what it does for the
## zone, and the reason when greyed out) in a scrollable list. Thumbnails load from
## assets/ui/furniture_thumbs/<piece_id>.png; without one the card shows a coloured square.

const THUMB_DIR := "res://assets/ui/furniture_thumbs/"
const THUMB_SIZE := 64
const LIST_HEIGHT := 380.0

signal piece_chosen(piece_id: StringName)

var _palette: FurniturePalette
var _texts: Dictionary = {}
var _title: Label
var _rows: VBoxContainer
var _hint: Label
var _zone: StringName = &""
var _room_id: int = -1
var _zone_name: String = ""
var _active_piece: StringName = &""
var _lamp_bonus: float = 0.0
var _thumbs: Dictionary = {}


## Builds the panel. Call once; then open_for() / close().
func setup(palette: FurniturePalette, texts: Dictionary, style: StyleBox, lamp_bonus_per_piece: float = 0.0) -> void:
	_lamp_bonus = lamp_bonus_per_piece
	_palette = palette
	_texts = texts
	name = "FurniturePalette"
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(340, 0)
	add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	_title = Label.new()
	_title.add_theme_color_override("font_color", UiPalette.AMBER)
	_title.add_theme_font_size_override("font_size", 18)
	column.add_child(_title)
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.custom_minimum_size = Vector2(0, LIST_HEIGHT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.name = "Rows"
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_rows)
	_hint = Label.new()
	_hint.add_theme_color_override("font_color", UiPalette.TEXT_DIM)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_hint)
	visible = false


## The list's scroll area (so the HUD can measure the space under it).
func scroll() -> ScrollContainer:
	return get_node("VBoxContainer/Scroll") if has_node("VBoxContainer/Scroll") else find_child("Scroll", true, false) as ScrollContainer


## Shrinks the list to the height the HUD says is free (it scrolls beyond that).
func fit_height(free: float) -> void:
	var s: ScrollContainer = scroll()
	if s != null:
		s.custom_minimum_size.y = clampf(minf(LIST_HEIGHT, free - 40.0), 60.0, LIST_HEIGHT)


## Opens the palette for a zone type. room_id (-1 = none) lets "needs piece" be checked.
func open_for(zone_type: StringName, room_id: int, zone_name: String) -> void:
	_zone = zone_type
	_room_id = room_id
	_zone_name = zone_name
	visible = true
	refresh()


## Opens the palette with no zone: only the "select a zone" line.
func open_empty() -> void:
	_zone = &""
	_room_id = -1
	visible = true
	refresh()


## Hides the palette.
func close() -> void:
	visible = false


## True while shown.
func is_open() -> bool:
	return visible


## Room id the "needs piece" check uses (-1 = none).
func room_id() -> int:
	return _room_id


## Zone type listed (&"" = none).
func zone_type() -> StringName:
	return _zone


## Marks the piece the tool holds (its row highlights).
func set_active_piece(piece_id: StringName) -> void:
	_active_piece = piece_id
	if visible:
		refresh()


## Row button of a piece (null if not listed), for tests.
func row_button(piece_id: StringName) -> Button:
	return _rows.get_node_or_null("Piece_%s" % piece_id) as Button


## Text of the hint line, for tests.
func hint_text() -> String:
	return _hint.text


## Title text, for tests.
func title_text() -> String:
	return _title.text


## Rebuilds the rows from the palette (call when Coin, Supplies or furniture change).
func refresh() -> void:
	for child: Node in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	if _zone == &"":
		_title.text = String(_texts.get("palette_empty", ""))
		_hint.text = ""
		return
	_title.text = String(_texts.get("palette_title", "%s")) % _zone_name
	_hint.text = String(_texts.get("palette_hint", ""))
	for row: Dictionary in _palette.piece_palette_for(_zone, _room_id):
		var button := Button.new()
		button.name = "Piece_%s" % row["id"]
		button.text = PaletteText.card_text(row, _texts, _lamp_bonus)
		button.icon = thumbnail_for(row["id"])
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", THUMB_SIZE)
		button.custom_minimum_size = Vector2(0, THUMB_SIZE + 12)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_filter = Control.MOUSE_FILTER_STOP
		var active: bool = row["id"] == _active_piece
		if bool(row["disabled"]):
			button.disabled = true
			button.tooltip_text = String(row["reason"])
			button.add_theme_color_override("font_disabled_color", UiPalette.TEXT_DIM)
		else:
			button.pressed.connect(_on_row.bind(row["id"]))
		if active:
			button.add_theme_color_override("font_color", UiPalette.AMBER)
		_rows.add_child(button)


func _on_row(piece_id: StringName) -> void:
	piece_chosen.emit(piece_id)


## Thumbnail of a piece: assets/ui/furniture_thumbs/<id>.png when present, else a
## coloured square (colour from the id, so cards stay distinguishable).
func thumbnail_for(piece_id: StringName) -> Texture2D:
	if _thumbs.has(piece_id):
		return _thumbs[piece_id]
	var path: String = "%s%s.png" % [THUMB_DIR, piece_id]
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex == null and FileAccess.file_exists(path):
		var image := Image.load_from_file(path)
		tex = ImageTexture.create_from_image(image) if image != null else null
	if tex == null:
		var fallback := Image.create(THUMB_SIZE, THUMB_SIZE, false, Image.FORMAT_RGBA8)
		fallback.fill(Color.from_hsv(float(String(piece_id).hash() % 360) / 360.0, 0.4, 0.6))
		tex = ImageTexture.create_from_image(fallback)
	_thumbs[piece_id] = tex
	return tex

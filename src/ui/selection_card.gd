class_name SelectionCard
extends Control
## Selection card (story M45-S12): a bottom-right strip showing the selected crew
## (portrait square, name, role, Grit, stance), three stance buttons (Capture, Kill, Hold),
## order buttons (Move and Seal hint lines, Stop = Esc), plus the box-select frame and the
## hover cursor text. Data from SelectionCardModel; stances go through the model.
## The root ignores the mouse; only the panel, buttons and nothing else block it.

const BOX_FRAME_PATH := "res://assets/ui/command/box_select_frame.png"
const ICON_DIR := "res://assets/ui/command/"
const REFRESH_SECONDS := 0.25
const MAX_SHOWN := 8
const ROLE_COLORS := {&"lookout": Color("#4a7bb8"), &"runner": Color("#b88a3a")}

var _model: SelectionCardModel
var _command: CommandController
var _texts: Dictionary = {}
var _panel: PanelContainer
var _strip: HBoxContainer
var _title: Label
var _hint: Label
var _stance_buttons: Dictionary = {}
var _box: PanelContainer
var _hover: Label
var _timer: Timer
var _signature: String = ""
var _panel_enabled: bool = true


## Builds the card. Call once.
func setup(model: SelectionCardModel, command: CommandController, texts: Dictionary, style: StyleBox) -> void:
	_model = model
	_command = command
	_texts = texts
	name = "SelectionCard"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_panel.offset_right = -12.0
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_bottom = -64.0
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	var column := VBoxContainer.new()
	_panel.add_child(column)
	_title = Label.new()
	_title.add_theme_color_override("font_color", UiPalette.AMBER)
	column.add_child(_title)
	_strip = HBoxContainer.new()
	_strip.name = "Strip"
	column.add_child(_strip)
	var stances := HBoxContainer.new()
	column.add_child(stances)
	for stance: StringName in Stance.ALL:
		var b := Button.new()
		b.name = "Stance_%s" % stance
		b.text = String(texts.get("stance_%s" % stance, String(stance).capitalize()))
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_on_stance.bind(stance))
		stances.add_child(b)
		_stance_buttons[stance] = b
	var orders := HBoxContainer.new()
	column.add_child(orders)
	_add_order_button(orders, "Order_move", "order_move", "order_move.png", "hint_move")
	_add_order_button(orders, "Order_seal", "order_seal", "order_seal_door.png", "hint_seal")
	var stop := Button.new()
	stop.name = "Order_stop"
	stop.text = String(texts.get("order_stop", "Stop (Esc)"))
	stop.focus_mode = Control.FOCUS_NONE
	stop.pressed.connect(func() -> void: _command.cancel_selected_orders())
	orders.add_child(stop)
	var guard := Button.new()
	guard.name = "Order_guard"
	guard.text = String(texts.get("order_guard", "Guard [Y]"))
	guard.focus_mode = Control.FOCUS_NONE
	guard.pressed.connect(func() -> void:
		if _command.arm_guard():
			_hint.text = String(_texts.get("hint_guard", "")))
	orders.add_child(guard)
	var patrol := Button.new()
	patrol.name = "Order_patrol"
	patrol.text = String(texts.get("order_patrol", "Patrol"))
	patrol.focus_mode = Control.FOCUS_NONE
	patrol.pressed.connect(func() -> void:
		_command.send_selected_to_patrol()
		_hint.text = "")
	orders.add_child(patrol)
	_hint = Label.new()
	_hint.add_theme_color_override("font_color", UiPalette.TEXT_DIM)
	column.add_child(_hint)
	_box = PanelContainer.new()
	_box.name = "BoxFrame"
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_stylebox_override("panel", _box_style())
	_box.visible = false
	add_child(_box)
	_hover = Label.new()
	_hover.name = "HoverText"
	_hover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hover.add_theme_color_override("font_color", UiPalette.AMBER)
	_hover.visible = false
	add_child(_hover)
	_timer = Timer.new()
	_timer.wait_time = REFRESH_SECONDS
	_timer.autostart = true
	_timer.timeout.connect(refresh)
	add_child(_timer)
	_command.selection.changed.connect(refresh)
	refresh()


## Rebuilds the strip when the selection or a unit's Grit or stance changed.
func refresh() -> void:
	if _model == null:
		return
	var entries: Array[Dictionary] = _model.entries()
	_panel.visible = _panel_enabled and not entries.is_empty()
	var common: StringName = _model.common_stance()
	for stance: StringName in _stance_buttons:
		(_stance_buttons[stance] as Button).set_pressed_no_signal(stance == common)
	var sig: String = var_to_str(entries)
	if sig == _signature:
		return
	_signature = sig
	_title.text = String(_texts.get("sel_title", "Selected: %d")) % entries.size()
	for child: Node in _strip.get_children():
		_strip.remove_child(child)
		child.queue_free()
	for i: int in mini(entries.size(), MAX_SHOWN):
		_strip.add_child(_build_entry(entries[i]))
	if entries.size() > MAX_SHOWN:
		var more := Label.new()
		more.text = "+%d" % (entries.size() - MAX_SHOWN)
		_strip.add_child(more)


## Turns the card's own bottom-right panel off (the command bar shows the crew instead);
## the box-select frame and hover text stay.
func set_panel_enabled(enabled: bool) -> void:
	_panel_enabled = enabled
	refresh()


## How many units are selected.
func selected_count() -> int:
	return _model.entries().size() if _model != null else 0


## Button of a stance, for tests.
func stance_button(stance: StringName) -> Button:
	return _stance_buttons.get(stance, null)


## Button of an order ("move", "seal", "stop"), for tests.
func order_button(order_id: String) -> Button:
	return find_child("Order_%s" % order_id, true, false) as Button


## True while the card is shown (something is selected).
func is_card_visible() -> bool:
	return _panel.visible


## Hint line text, for tests.
func hint_text() -> String:
	return _hint.text


## Shows or hides the box-select frame between two screen points.
func show_box(from: Vector2, to: Vector2, active: bool) -> void:
	_box.visible = active
	if active:
		var rect: Rect2 = Rect2(from, Vector2.ZERO).expand(to)
		_box.position = rect.position
		_box.size = rect.size


## True while the box-select frame is shown.
func box_visible() -> bool:
	return _box.visible


## Shows the cursor text at a screen position ("" hides it).
func set_hover(text: String, screen_position: Vector2) -> void:
	_hover.visible = text != ""
	_hover.text = text
	_hover.position = screen_position + Vector2(18, 18)


## Current cursor text ("" = hidden), for tests.
func hover_text() -> String:
	return _hover.text if _hover.visible else ""


func _add_order_button(parent: Control, node_name: String, text_key: String, icon_file: String, hint_key: String) -> void:
	var b := Button.new()
	b.name = node_name
	b.text = String(_texts.get(text_key, text_key))
	b.focus_mode = Control.FOCUS_NONE
	if ResourceLoader.exists(ICON_DIR + icon_file):
		b.icon = load(ICON_DIR + icon_file) as Texture2D
		b.expand_icon = true
		b.custom_minimum_size = Vector2(0, 32)
	b.pressed.connect(func() -> void: _hint.text = String(_texts.get(hint_key, "")))
	parent.add_child(b)


func _build_entry(e: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.name = "Unit_%d" % int(e["id"])
	var square := ColorRect.new()
	square.custom_minimum_size = Vector2(56, 56)
	square.color = ROLE_COLORS.get(StringName(String(e["role"]).to_lower()), Color("#5a5f6b"))
	var initial := Label.new()
	initial.text = String(e["role"]).left(1)
	initial.set_anchors_preset(Control.PRESET_FULL_RECT)
	initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	initial.add_theme_font_size_override("font_size", 26)
	square.add_child(initial)
	box.add_child(square)
	for line: String in _entry_lines(e):
		var l := Label.new()
		l.text = line
		l.add_theme_font_size_override("font_size", 12)
		box.add_child(l)
	return box


func _entry_lines(e: Dictionary) -> Array[String]:
	var lines: Array[String] = [String(e["name"]), String(e["role"]),
		String(_texts.get("sel_grit", "Grit %d/%d")) % [int(e["grit"]), int(e["max_grit"])], String(e["stance_text"])]
	if String(e.get("behaviour_text", "")) != "":
		lines.append(String(e["behaviour_text"]))
	return lines


func _box_style() -> StyleBox:
	if ResourceLoader.exists(BOX_FRAME_PATH):
		var tex := StyleBoxTexture.new()
		tex.texture = load(BOX_FRAME_PATH) as Texture2D
		tex.set_texture_margin_all(8.0)
		return tex
	var flat := StyleBoxFlat.new()
	flat.bg_color = Color(UiPalette.TEAL, 0.15)
	flat.border_color = UiPalette.TEAL
	flat.set_border_width_all(2)
	return flat


func _on_stance(stance: StringName) -> void:
	_model.set_stance(stance)
	refresh()


## Shows the cursor text for the smart order the right-click would give (hides it for null).
func show_hover_for(order: Order, screen_position: Vector2) -> void:
	set_hover(_model.hover_text(order) if _model != null else "", screen_position)

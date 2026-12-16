class_name PrisonerScreen
extends PanelContainer
## Prisoner screen (story M45-S13b): opens when a Holding Cells zone is selected. Lists
## each captive (portrait with health frame, type, Grit, days held) with Ransom, Recruit
## and Release buttons; a disabled button shows its reason under the row and as a tooltip.
## Shows data from PrisonerScreenModel only. Art from assets/ui/prisoners/; a missing
## image falls back to a flat colour.

## A decision button was pressed; result is the service's {ok, reason, text}.
signal decided(captive_id: int, option_id: StringName, result: Dictionary)

const PORTRAIT_SIZE := 64.0
const REFRESH_SECONDS := 0.5
const FRAME_COLORS := {&"healthy": Color("#4aa86b"), &"hurt": Color("#d9a441"), &"downed": Color("#b84a4a"), &"bound": Color("#7b8294")}

var _model: PrisonerScreenModel
var _texts: Dictionary = {}
var _title: Label
var _rows: VBoxContainer
var _status: Label
var _timer: Timer
var _signature: String = ""


## Builds the panel. Call once; then open() / close().
func setup(model: PrisonerScreenModel, texts: Dictionary, style: StyleBox) -> void:
	_model = model
	_texts = texts
	name = "PrisonerScreen"
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_right = -12.0
	offset_top = 136.0
	custom_minimum_size = Vector2(400, 0)
	add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	add_child(column)
	_title = Label.new()
	_title.text = String(texts.get("prisoner_title", "Prisoners"))
	_title.add_theme_color_override("font_color", UiPalette.AMBER)
	_title.add_theme_font_size_override("font_size", 18)
	column.add_child(_title)
	_rows = VBoxContainer.new()
	_rows.name = "Rows"
	column.add_child(_rows)
	_status = Label.new()
	_status.name = "Status"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_color_override("font_color", UiPalette.TEXT_DIM)
	column.add_child(_status)
	_timer = Timer.new()
	_timer.wait_time = REFRESH_SECONDS
	_timer.timeout.connect(refresh)
	add_child(_timer)
	visible = false


## Shows the screen and starts keeping it current.
func open() -> void:
	visible = true
	_signature = ""
	refresh()
	_timer.start()


## Hides the screen.
func close() -> void:
	visible = false
	_timer.stop()


## True while shown.
func is_open() -> bool:
	return visible


## Button of one decision on one captive (null when absent), for tests.
func decision_button(captive_id: int, option_id: StringName) -> Button:
	return _rows.find_child("%s_%d" % [option_id, captive_id], true, false) as Button


## Number of captive rows shown, for tests.
func row_count() -> int:
	return _rows.get_child_count()


## Status line text, for tests.
func status_text() -> String:
	return _status.text


## Rebuilds the rows when the data changed (so a held click is never dropped by a rebuild).
func refresh() -> void:
	if _model == null:
		return
	var rows: Array[Dictionary] = _model.rows()
	var sig: String = var_to_str(rows)
	if sig == _signature:
		return
	_signature = sig
	for child: Node in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	if rows.is_empty():
		var none := Label.new()
		none.name = "Empty"
		none.text = String(_texts.get("prisoner_none", "No prisoners held."))
		none.add_theme_color_override("font_color", UiPalette.TEXT_DIM)
		_rows.add_child(none)
		return
	for row: Dictionary in rows:
		_rows.add_child(_build_row(row))


func _build_row(row: Dictionary) -> Control:
	var captive_id: int = int(row["captive_id"])
	var box := VBoxContainer.new()
	box.name = "Captive_%d" % captive_id
	var head := HBoxContainer.new()
	box.add_child(head)
	head.add_child(_portrait(row))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(info)
	var name_label := Label.new()
	name_label.text = String(row["type_name"])
	name_label.add_theme_font_size_override("font_size", 16)
	info.add_child(name_label)
	for key: String in ["grit_text", "days_text"]:
		var line := Label.new()
		line.text = String(row[key])
		line.add_theme_color_override("font_color", UiPalette.TEXT_DIM)
		info.add_child(line)
	var buttons := HBoxContainer.new()
	box.add_child(buttons)
	for o: Dictionary in row["options"]:
		var b := Button.new()
		b.name = "%s_%d" % [o["id"], captive_id]
		b.text = String(o["label"])
		b.disabled = not bool(o["enabled"])
		b.tooltip_text = String(o["reason"])
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_on_pressed.bind(captive_id, StringName(o["id"])))
		buttons.add_child(b)
	for o: Dictionary in row["options"]:
		if not bool(o["enabled"]) and String(o["reason"]) != "":
			var why := Label.new()
			why.name = "Why_%s_%d" % [o["id"], captive_id]
			why.text = "%s: %s" % [o["label"], o["reason"]]
			why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			why.add_theme_color_override("font_color", UiPalette.SIGNAL_RED)
			why.add_theme_font_size_override("font_size", 12)
			box.add_child(why)
	var rule := HSeparator.new()
	box.add_child(rule)
	return box


func _portrait(row: Dictionary) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(PORTRAIT_SIZE, PORTRAIT_SIZE)
	var back := ColorRect.new()
	back.color = FRAME_COLORS.get(row["frame"], Color.GRAY).darkened(0.6)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.add_child(back)
	for path: String in [String(row["portrait_path"]), String(row["frame_path"])]:
		var tex: Texture2D = _load_texture(path)
		if tex != null:
			var rect := TextureRect.new()
			rect.texture = tex
			rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			rect.stretch_mode = TextureRect.STRETCH_SCALE
			rect.set_anchors_preset(Control.PRESET_FULL_RECT)
			holder.add_child(rect)
		elif path == String(row["frame_path"]):
			var edge := ReferenceRect.new() # flat-colour fallback frame
			edge.border_color = FRAME_COLORS.get(row["frame"], Color.GRAY)
			edge.border_width = 3.0
			edge.editor_only = false
			edge.set_anchors_preset(Control.PRESET_FULL_RECT)
			holder.add_child(edge)
	return holder


func _load_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


func _on_pressed(captive_id: int, option_id: StringName) -> void:
	var result: Dictionary = _model.decide(captive_id, option_id)
	var text: String = String(result.get("text", ""))
	_status.text = text if text != "" else String(result.get("reason", ""))
	decided.emit(captive_id, option_id, result)
	refresh()

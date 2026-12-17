class_name ResearchPanel
extends PanelContainer
## The Research window: three branches of six projects, one running at a time (GDD section 10).
## Click a project to read it; Start begins it. Tinkers at a Survey Desk in the Cartographer's Crypt
## make the points. Closes on Esc or the Close button.

signal closed

var _research: ResearchService
var _style_button: Callable
var _status: Label
var _detail_title: Label
var _detail_body: Label
var _action: Button
var _rows: Dictionary = {} # project id -> Button
var _selected: StringName = &""
var _has_crypt: Callable = Callable() # () -> bool, a built Cartographer's Crypt exists
var _has_tinker: Callable = Callable() # () -> bool


## Builds the window over `research`. `has_crypt` / `has_tinker` feed the hint line.
func setup(research: ResearchService, panel_style: StyleBox, style_button: Callable, has_crypt: Callable, has_tinker: Callable) -> void:
	name = "ResearchPanel"
	_research = research
	_style_button = style_button
	_has_crypt = has_crypt
	_has_tinker = has_tinker
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", panel_style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	add_child(column)
	var title := Label.new()
	title.text = "Research"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", UiPalette.AMBER)
	column.add_child(title)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(560, 0)
	column.add_child(_status)
	var branches := HBoxContainer.new()
	branches.add_theme_constant_override("separation", 10)
	column.add_child(branches)
	for branch: Variant in research.branch_ids():
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		var head := Label.new()
		head.text = research.branch_name(StringName(String(branch)))
		head.add_theme_color_override("font_color", UiPalette.TEAL)
		col.add_child(head)
		for id: StringName in research.project_ids():
			if research.branch_of(id) != StringName(String(branch)):
				continue
			var b := Button.new()
			b.name = "Project_%s" % id
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.custom_minimum_size = Vector2(190, 28)
			b.focus_mode = Control.FOCUS_ALL
			b.pressed.connect(_select.bind(id))
			col.add_child(b)
			style_button.call(b, false)
			_rows[id] = b
		branches.add_child(col)
	_detail_title = Label.new()
	_detail_title.add_theme_color_override("font_color", UiPalette.AMBER)
	column.add_child(_detail_title)
	_detail_body = Label.new()
	_detail_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_body.custom_minimum_size = Vector2(560, 44)
	column.add_child(_detail_body)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	column.add_child(buttons)
	_action = Button.new()
	_action.name = "Research_Action"
	_action.focus_mode = Control.FOCUS_ALL
	_action.pressed.connect(_on_action)
	buttons.add_child(_action)
	style_button.call(_action, false)
	var close_button := Button.new()
	close_button.name = "Research_Close"
	close_button.text = "Close"
	close_button.focus_mode = Control.FOCUS_ALL
	close_button.pressed.connect(close)
	buttons.add_child(close_button)
	style_button.call(close_button, false)
	research.changed.connect(refresh)


func open() -> void:
	visible = true
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	refresh()
	(_rows.values()[0] as Button).grab_focus()


func close() -> void:
	if visible:
		visible = false
		closed.emit()


func is_open() -> bool:
	return visible


## Redraws every row, the status line and the detail strip.
func refresh() -> void:
	if _research == null:
		return
	for id: StringName in _rows:
		var b := _rows[id] as Button
		var state: String = ""
		if _research.is_done(id):
			state = "done"
		elif _research.active() == id:
			state = "%d/%d" % [roundi(_research.progress()), _research.cost_of(id)]
		elif _research.is_available(id):
			state = "%d RP" % _research.cost_of(id)
		else:
			state = "locked"
		b.text = "%s  %s" % [_research.name_of(id), state]
		_style_button.call(b, id == _selected or _research.active() == id)
		b.disabled = false
		b.modulate = Color(1, 1, 1, 0.55) if state == "locked" else Color.WHITE
	_status.text = _status_text()
	_refresh_detail()


func _status_text() -> String:
	if not bool(_has_crypt.call()):
		return "Build a Cartographer's Crypt (Rooms menu) and place a Survey Desk in it."
	if not bool(_has_tinker.call()):
		return "Train a Runner as a Tinker (Crew menu, Hire & Jobs) so the Survey Desk is worked."
	if _research.has_active():
		return "Researching %s: %d of %d points." % [_research.name_of(_research.active()), roundi(_research.progress()), _research.cost_of(_research.active())]
	return "Pick a project and press Start. Tinkers at a Survey Desk make 5 points per shift."


func _select(id: StringName) -> void:
	_selected = id
	refresh()


func _refresh_detail() -> void:
	if _selected == &"":
		_detail_title.text = ""
		_detail_body.text = "Click a project to read what it does."
		_action.visible = false
		return
	var id: StringName = _selected
	_detail_title.text = "%s (%d RP)" % [_research.name_of(id), _research.cost_of(id)]
	var lines: Array[String] = [String(_research.definition(id).get("blurb", ""))]
	for e: Dictionary in _research.effect_lines(id):
		lines.append(("Effect: %s" if bool(e["live"]) else "Later: %s") % String(e["text"]))
	var missing: String = _research.missing_requirement(id)
	if missing != "" and not _research.is_done(id):
		lines.append("Needs %s first." % missing)
	_detail_body.text = "\n".join(lines)
	_action.visible = true
	if _research.is_done(id):
		_action.text = "Finished"
		_action.disabled = true
	elif _research.active() == id:
		_action.text = "Stop (points are lost)"
		_action.disabled = false
	else:
		_action.text = "Start"
		_action.disabled = not _research.is_available(id) or _research.has_active()
	_style_button.call(_action, false)


func _on_action() -> void:
	if _selected == &"":
		return
	if _research.active() == _selected:
		_research.cancel()
	else:
		_research.start(_selected)
	refresh()

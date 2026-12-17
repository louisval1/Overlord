class_name CommandBar
extends VBoxContainer
## The unit half of the bottom bar (unit-control rework). Shows when crew are selected: a
## portrait strip (role colour, name, Grit, what the unit is doing) and the command row
## Move, Attack, Guard, Patrol, Hold, Auto (back to autopilot), Stance and Done. A command button arms the command;
## the armed label says what the next click does and that Esc cancels. Portrait click
## selects that unit (Shift toggles it), double-click selects every unit of its role.
## The bar only asks CommandMode and CommandController to act; it owns no game state.

const ICON_DIR := "res://assets/ui/toolbar/"
const REFRESH_SECONDS := 0.25
const MAX_SHOWN := 12
const ROLE_COLORS := {&"lookout": Color("#4a7bb8"), &"runner": Color("#b88a3a")}

var _model: SelectionCardModel
var _command: CommandController
var _mode: CommandMode
var _texts: Dictionary = {}
var _armed_label: Label
var _strip: HBoxContainer
var _buttons: Dictionary = {} # command id -> Button
var _portrait_files: Dictionary = {}
var _portraits: Dictionary = {} # unit id -> {"button", "grit", "status"}
var _stance_button: Button
var _ids_signature: String = ""
var _timer: Timer


## Builds the bar. Call once.
func setup(model: SelectionCardModel, command: CommandController, mode: CommandMode, texts: Dictionary) -> void:
	_model = model
	_command = command
	_mode = mode
	_texts = texts
	name = "CommandBar"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_armed_label = Label.new()
	_armed_label.name = "ArmedLabel"
	_armed_label.add_theme_color_override("font_color", UiPalette.AMBER)
	_armed_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_armed_label)
	var scroll := ScrollContainer.new()
	scroll.name = "PortraitScroll"
	scroll.custom_minimum_size = Vector2(0, 104)
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scroll)
	_strip = HBoxContainer.new()
	_strip.name = "Portraits"
	_strip.add_theme_constant_override("separation", 6)
	scroll.add_child(_strip)
	var row := HFlowContainer.new() # wraps onto a second line in a narrow window
	row.name = "Commands"
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	_add_command(row, &"move", CommandMode.Kind.MOVE)
	_add_command(row, &"attack", CommandMode.Kind.ATTACK)
	_add_command(row, &"guard", CommandMode.Kind.GUARD)
	_add_command(row, &"patrol", CommandMode.Kind.PATROL)
	var hold: Button = _make_button(&"hold")
	hold.pressed.connect(func() -> void: _on_hold())
	row.add_child(hold)
	_buttons[&"hold"] = hold
	var auto: Button = _make_button(&"auto")
	auto.pressed.connect(func() -> void:
		_mode.cancel()
		_mode.release_selected())
	row.add_child(auto)
	_buttons[&"auto"] = auto
	_stance_button = _make_button(&"stance")
	_stance_button.pressed.connect(cycle_stance)
	row.add_child(_stance_button)
	_buttons[&"stance"] = _stance_button
	var done: Button = _make_button(&"done")
	done.pressed.connect(func() -> void:
		_mode.cancel()
		_command.selection.clear())
	row.add_child(done)
	_buttons[&"done"] = done
	_timer = Timer.new()
	_timer.wait_time = REFRESH_SECONDS
	_timer.autostart = true
	_timer.timeout.connect(refresh)
	add_child(_timer)
	_command.selection.changed.connect(refresh)
	_mode.changed.connect(_refresh_armed)
	refresh()


## Rebuilds the portraits when the selection changed, and updates Grit, status and stance.
func refresh() -> void:
	if _model == null:
		return
	var entries: Array[Dictionary] = _model.entries()
	var ids: PackedStringArray = []
	for e: Dictionary in entries:
		ids.append(str(e["id"]))
	var signature: String = ",".join(ids)
	if signature != _ids_signature:
		_ids_signature = signature
		for child: Node in _strip.get_children():
			_strip.remove_child(child)
			child.queue_free()
		_portraits.clear()
		for i: int in mini(entries.size(), MAX_SHOWN):
			_build_portrait(entries[i])
		if entries.size() > MAX_SHOWN:
			var more := Label.new()
			more.text = "+%d" % (entries.size() - MAX_SHOWN)
			_strip.add_child(more)
	for e: Dictionary in entries:
		var p: Dictionary = _portraits.get(int(e["id"]), {})
		if p.is_empty():
			continue
		(p["grit"] as Label).text = String(_texts.get("sel_grit", "Grit %d/%d")) % [int(e["grit"]), int(e["max_grit"])]
		(p["status"] as Label).text = status_text(int(e["id"]))
	var common: StringName = _model.common_stance()
	_stance_button.text = _stance_label(common)
	# Combat and defence commands only show when a selected unit can use them.
	var fighters: bool = not _command.selected_defenders().is_empty()
	for id: StringName in [&"attack", &"guard", &"patrol", &"stance"]:
		(_buttons[id] as Button).visible = fighters
	_refresh_armed()


## Cycles the stance of every selected unit: capture, kill, hold, capture...
func cycle_stance() -> void:
	var common: StringName = _model.common_stance()
	var order: Array[StringName] = [Stance.CAPTURE, Stance.KILL, Stance.HOLD]
	var next: int = (order.find(common) + 1) % order.size() if order.has(common) else 0
	_model.set_stance(order[next])
	refresh()


## The player-facing status of a unit ("Guarding", "Returning", ...).
func status_text(id: int) -> String:
	var key: StringName = _command.status_of(id)
	return String(_texts.get("status_%s" % key, String(key).capitalize()))


## The armed label's text ("" while nothing is armed), for tests.
func armed_text() -> String:
	return _armed_label.text if _armed_label.visible else ""


## A command button ("move", "attack", "guard", "patrol", "hold", "stance", "done"), for tests.
func command_button(id: StringName) -> Button:
	return _buttons.get(id, null)


## Number of portraits showing, for tests.
func portrait_count() -> int:
	return _portraits.size()


## Handles a click on a portrait: Shift toggles, plain selects one, double-click selects the role.
func click_portrait(id: int, shift: bool, double: bool) -> void:
	if double:
		_command.select_same_role(id)
	elif shift:
		if _command.selection.contains(id):
			_command.selection.remove(id)
		else:
			_command.selection.add(id)
	else:
		_command.selection.select_one(id)


## Fires a portrait's click handling as a real click would, for tests.
func portrait_button(id: int) -> Button:
	var p: Dictionary = _portraits.get(id, {})
	return p.get("button", null)


## Narrow windows let the command row wrap; wide ones keep it on one line (an HFlowContainer's own
## minimum is only its widest button, so the one-line width is reserved by hand).
func set_wrap(wrap: bool) -> void:
	var row := get_node_or_null("Commands") as HFlowContainer
	if row == null:
		return
	var width: float = 0.0
	if not wrap:
		for child: Node in row.get_children():
			if child is Control and (child as Control).visible:
				width += (child as Control).get_combined_minimum_size().x + 6.0
	row.custom_minimum_size.x = width


func _add_command(row: Container, id: StringName, kind: CommandMode.Kind) -> void:
	var b: Button = _make_button(id)
	b.pressed.connect(func() -> void: _mode.arm(kind))
	row.add_child(b)
	_buttons[id] = b


func _on_hold() -> void:
	_mode.cancel()
	_command.hold_selected()


func _make_button(id: StringName) -> Button:
	var b := Button.new()
	b.name = "Cmd_%s" % id
	b.text = String(_texts.get("cmd_%s" % id, String(id).capitalize()))
	b.tooltip_text = String(_texts.get("cmd_%s_tip" % id, ""))
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	var icon_path: String = "%scmd_%s.png" % [ICON_DIR, id]
	if ResourceLoader.exists(icon_path):
		b.icon = load(icon_path) as Texture2D
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", 28) # 64 px art drawn at 28
		b.custom_minimum_size = Vector2(0, 36)
	return b


func _stance_label(common: StringName) -> String:
	var word: String = String(_texts.get("stance_%s" % common, "Mixed")) if common != &"" else String(_texts.get("stance_mixed", "Mixed"))
	return String(_texts.get("cmd_stance", "Stance: %s [C]")) % word


func _refresh_armed() -> void:
	var kind: CommandMode.Kind = _mode.kind()
	var key: String = ""
	match kind:
		CommandMode.Kind.MOVE: key = "armed_move"
		CommandMode.Kind.ATTACK: key = "armed_attack"
		CommandMode.Kind.GUARD: key = "armed_guard"
		CommandMode.Kind.PATROL: key = "armed_patrol"
	_armed_label.visible = key != ""
	if key == "":
		_armed_label.text = ""
	elif kind == CommandMode.Kind.PATROL:
		_armed_label.text = String(_texts.get(key, key)) % _mode.waypoints().size()
	else:
		_armed_label.text = String(_texts.get(key, key))
	var armed_id: StringName = [&"", &"move", &"attack", &"guard", &"patrol"][kind]
	if armed_id != &"" and _buttons.has(armed_id):
		(_buttons[armed_id] as Button).modulate = Color(1.0, 0.85, 0.4)
	for id: StringName in [&"move", &"attack", &"guard", &"patrol"]:
		if id != armed_id and _buttons.has(id):
			(_buttons[id] as Button).modulate = Color.WHITE


## The crew member's 64px portrait from assets/data/portraits.json (given name -> file stem), or null.
func _portrait_texture(crew_name: String) -> Texture2D:
	if _portrait_files.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/portraits.json"))
		_portrait_files = parsed if parsed is Dictionary else {"_": ""}
	var stem: String = String(_portrait_files.get(crew_name.strip_edges().get_slice(" ", 0), ""))
	var path := "res://assets/ui/portraits/%s_64.png" % stem
	return load(path) as Texture2D if not stem.is_empty() and ResourceLoader.exists(path) else null


func _build_portrait(e: Dictionary) -> void:
	var id: int = int(e["id"])
	var button := Button.new()
	button.name = "Portrait_%d" % id
	button.custom_minimum_size = Vector2(96, 100)
	button.focus_mode = Control.FOCUS_NONE
	button.tooltip_text = "%s (%s)" % [String(e["name"]), String(e["role"])]
	button.gui_input.connect(_on_portrait_input.bind(id))
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 0)
	button.add_child(box)
	var square := ColorRect.new()
	square.custom_minimum_size = Vector2(0, 48)
	square.mouse_filter = Control.MOUSE_FILTER_IGNORE
	square.color = ROLE_COLORS.get(StringName(String(e["role"]).to_lower()), Color("#5a5f6b"))
	var portrait: Texture2D = _portrait_texture(String(e["name"]))
	if portrait != null:
		var face := TextureRect.new()
		face.texture = portrait
		face.set_anchors_preset(Control.PRESET_FULL_RECT)
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		square.add_child(face)
	var initial := Label.new()
	initial.visible = portrait == null
	initial.text = String(e["role"]).left(1)
	initial.set_anchors_preset(Control.PRESET_FULL_RECT)
	initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	initial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	initial.add_theme_font_size_override("font_size", 22)
	square.add_child(initial)
	box.add_child(square)
	var name_label: Label = _small_label(String(e["name"]))
	var grit: Label = _small_label("")
	var status: Label = _small_label("")
	status.add_theme_color_override("font_color", UiPalette.AMBER)
	box.add_child(name_label)
	box.add_child(grit)
	box.add_child(status)
	_strip.add_child(button)
	_portraits[id] = {"button": button, "grit": grit, "status": status}


func _small_label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", 12)
	return l


func _on_portrait_input(event: InputEvent, id: int) -> void:
	if event is InputEventMouseButton:
		var click: InputEventMouseButton = event
		if click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			click_portrait(id, click.shift_pressed, click.double_click)
			accept_event()

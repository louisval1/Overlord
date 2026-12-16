class_name StaffPanel
extends PanelContainer
## Staff panel (M3-S09): Recruitment tab (candidates + Hire), Jobs tab
## (priority per job type) and a roster list. Shows state only; hiring goes
## through StaffRoster and priorities through JobPriorities. All text and
## sizes come from assets/data/staff_panel.json.

const PATH := "res://assets/data/staff_panel.json"
const RECRUITMENT := &"recruitment"
const JOBS := &"jobs"

var _texts: Dictionary = {}
var _sizes: Dictionary = {}
var _roster: StaffRoster
var _pool: CandidatePool
var _staff_config: StaffConfig
var _jobs_config: JobsConfig
var _priorities: JobPriorities
var _tab: StringName = RECRUITMENT
var _recruit_page: VBoxContainer
var _jobs_page: VBoxContainer
var _jobs_scroll: ScrollContainer
var _roster_box: VBoxContainer
var _roster_title: Label
var _tab_buttons: Dictionary = {}
var _toggle_button: Button
var _last_cap: int = -1
var _last_lift: float = -1.0
var _roster_signature: String = ""
var _training: TrainingService
var _reason_labels: Dictionary = {} # candidate id -> Label


## Builds the panel (hidden). `wallet` is only watched so reasons stay current.
var _recruit_refresh_queued := false

func bind(
	values: Dictionary, roster: StaffRoster, pool: CandidatePool, staff_config: StaffConfig,
	jobs_config: JobsConfig, priorities: JobPriorities, wallet: Wallet
) -> void:
	_texts = values.get("texts", {})
	_sizes = values.get("sizes", {})
	_roster = roster
	_pool = pool
	_staff_config = staff_config
	_jobs_config = jobs_config
	_priorities = priorities
	name = "StaffPanel"
	mouse_filter = Control.MOUSE_FILTER_STOP
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	custom_minimum_size = Vector2(_size("panel_width"), 0)
	add_theme_stylebox_override("panel", _panel_style())
	_build()
	visible = false
	pool.pool_changed.connect(_refresh_recruitment)
	roster.member_hired.connect(_on_member_hired)
	wallet.funds_changed.connect(_on_funds_changed)
	priorities.level_changed.connect(_on_level_changed)


## Adds Train / Cancel buttons to Runner rows (M45-T2). Call once after bind().
func bind_training(training: TrainingService, staff_config: StaffConfig) -> void:
	_training = training
	_staff_config = staff_config
	_roster_signature = ""
	_refresh_roster()


## Train button of a member for a role (null if not shown).
func train_button(member_id: int, role: StringName) -> Button:
	return find_child("Train_%d_%s" % [member_id, role], true, false) as Button


## Cancel button of a member who is training (null if not shown).
func train_cancel_button(member_id: int) -> Button:
	return find_child("TrainCancel_%d" % member_id, true, false) as Button


## Puts a toolbar button in charge of opening and closing the panel.
func attach_button(button: Button) -> void:
	_toggle_button = button
	button.pressed.connect(toggle)
	_style_toggle()


## Opens the panel if closed, closes it if open.
func toggle() -> void:
	visible = not visible
	if visible:
		_place()
		_refresh_all()
	_style_toggle()


## Closes the panel (no-op when closed), e.g. when the player switches tab or selects crew.
func close() -> void:
	if visible:
		toggle()


## True while the panel is shown.
func is_open() -> bool:
	return visible


## Switches tab: RECRUITMENT or JOBS.
func show_tab(tab: StringName) -> void:
	_tab = tab
	_recruit_page.visible = tab == RECRUITMENT
	_jobs_page.visible = tab == JOBS
	if _jobs_scroll != null:
		_jobs_scroll.visible = tab == JOBS
	for id: StringName in _tab_buttons:
		_style_tab(_tab_buttons[id] as Button, id == tab)


## Current tab id.
func current_tab() -> StringName:
	return _tab


## Hire button of a candidate (null if not shown).
func hire_button(candidate_id: int, role: StringName = &"") -> Button:
	var key: StringName = _staff_config.default_role if role == &"" else role
	var node_name: String = "Hire_%d" % candidate_id
	if key != _staff_config.default_role:
		node_name = "Hire_%d_%s" % [candidate_id, key]
	return _recruit_page.find_child(node_name, true, false) as Button


## Visible reason text under a candidate's Hire button ("" if none).
func reason_text(candidate_id: int) -> String:
	var label: Label = _reason_labels.get(candidate_id, null)
	return label.text if label != null and is_instance_valid(label) else ""


## Priority button for a job type and level (null if unknown).
func priority_button(type_id: StringName, level: StringName) -> Button:
	return _jobs_page.find_child("Priority_%s_%s" % [type_id, level], true, false) as Button


## Roster lines as shown (for tests).
func roster_lines() -> PackedStringArray:
	var lines := PackedStringArray()
	for row: Dictionary in StaffPanelModel.roster_rows(_roster, _texts, _staff_config.loyalty_warn_below):
		lines.append(row["text"])
	return lines


## Re-anchors to the bottom centre against the parent's current size (a hidden
## control does not follow parent resizes), lifted above the toolbar.
func _place() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE)
	var lift: float = _size("bottom_offset")
	var top: float = _toolbar_top()
	if top > 0.0: # sit just above the toolbar, however many rows it wraps into
		lift = maxf(get_viewport_rect().size.y - top + _size("separation"), 0.0)
	_last_lift = lift
	offset_top -= lift
	offset_bottom -= lift


## Top edge (screen y) of the toolbar panel that holds the toggle button, or -1.
func _toolbar_top() -> float:
	var node: Node = _toggle_button.get_parent() if _toggle_button != null else null
	while node != null:
		if node is PanelContainer:
			return (node as Control).get_global_rect().position.y
		node = node.get_parent()
	return -1.0


func _process(_delta: float) -> void:
	if visible:
		var top: float = _toolbar_top()
		if top > 0.0 and absf(get_viewport_rect().size.y - top + _size("separation") - _last_lift) > 1.0:
			_place()
		if _roster.cap() != _last_cap: # Table grew or completed: Hire reasons change
			_refresh_recruitment()
		_refresh_roster()
		_fit_jobs_height()


## Keeps the whole window between the top bar and the toolbar: the Jobs list takes what is left.
func _fit_jobs_height() -> void:
	if _jobs_scroll == null or not _jobs_scroll.visible:
		return
	var bar: Control = get_tree().root.find_child("TopBar", true, false)
	if bar == null:
		return
	var avail: float = get_viewport_rect().size.y - _last_lift - (bar.get_global_rect().end.y + 8.0)
	var others: float = size.y - _jobs_scroll.size.y
	var content: float = _jobs_page.get_combined_minimum_size().y
	_jobs_scroll.custom_minimum_size.y = clampf(avail - others, 80.0, maxf(content, 80.0))


func _build() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", _size("separation"))
	add_child(column)
	column.add_child(_label(_text("title"), UiPalette.AMBER, _size("title_font")))
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", _size("separation"))
	column.add_child(tabs)
	for entry: Array in [[RECRUITMENT, "tab_recruitment"], [JOBS, "tab_jobs"]]:
		var button := _button(_text(entry[1]), 0)
		button.name = "Tab_%s" % entry[0]
		button.pressed.connect(show_tab.bind(entry[0]))
		_tab_buttons[entry[0]] = button
		tabs.add_child(button)
	_recruit_page = _page()
	_jobs_page = _page()
	column.add_child(_recruit_page)
	_jobs_scroll = ScrollContainer.new() # the Jobs list scrolls when the window is short
	_jobs_scroll.name = "JobsScroll"
	_jobs_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_jobs_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_jobs_scroll.add_child(_jobs_page)
	column.add_child(_jobs_scroll)
	_roster_title = _label("", UiPalette.AMBER, _size("body_font"))
	column.add_child(_roster_title)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, _size("roster_height"))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_roster_box = VBoxContainer.new()
	_roster_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_roster_box)
	show_tab(RECRUITMENT)


func _page() -> VBoxContainer:
	var page := VBoxContainer.new()
	page.custom_minimum_size = Vector2(0, _size("page_height"))
	page.add_theme_constant_override("separation", _size("separation"))
	return page


func _refresh_all() -> void:
	_refresh_recruitment()
	_refresh_jobs()
	_roster_signature = ""
	_refresh_roster()


## Rebuilds the recruit list once per frame: signals (funds, hires, new candidates) can fire
## while the page is being changed, and a rebuild inside that fails ("parent busy").
func _refresh_recruitment() -> void:
	if _recruit_refresh_queued:
		return
	_recruit_refresh_queued = true
	_rebuild_recruitment.call_deferred()


func _rebuild_recruitment() -> void:
	_recruit_refresh_queued = false
	if not is_inside_tree():
		return
	_clear(_recruit_page)
	_reason_labels.clear()
	var rows: Array[Dictionary] = StaffPanelModel.candidate_rows(_pool, _roster, _staff_config, _texts)
	if rows.is_empty():
		_recruit_page.add_child(_label(_pool.empty_text(), UiPalette.TEXT_DIM, _size("body_font")))
		return
	for row: Dictionary in rows:
		var candidate: Candidate = row["candidate"]
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", _size("separation"))
		var info := _label(row["label"], UiPalette.TEXT, _size("body_font"))
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(info)
		var any_disabled := false
		for choice: Dictionary in row["roles"]:
			var role: StringName = choice["role"]
			var hire := _button(String(choice["label"]), _size("button_width"))
			hire.name = "Hire_%d" % candidate.id if role == _staff_config.default_role else "Hire_%d_%s" % [candidate.id, role]
			hire.disabled = not bool(row["enabled"])
			any_disabled = any_disabled or hire.disabled
			hire.pressed.connect(_on_hire_pressed.bind(candidate, role))
			line.add_child(hire)
		_recruit_page.add_child(line)
		if any_disabled:
			var reason := _label(row["reason_text"], UiPalette.SIGNAL_RED, _size("reason_font"))
			reason.name = "Reason_%d" % candidate.id
			_reason_labels[candidate.id] = reason
			_recruit_page.add_child(reason)


func _refresh_jobs() -> void:
	_clear(_jobs_page)
	for row: Dictionary in StaffPanelModel.job_rows(_jobs_config, _priorities):
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", _size("separation"))
		var label := _label(row["label"], UiPalette.TEXT, _size("body_font"))
		label.custom_minimum_size = Vector2(_size("label_width"), 0)
		line.add_child(label)
		for entry: Dictionary in row["buttons"]:
			var button := _button(String(entry["level"]), _size("button_width"))
			button.name = "Priority_%s_%s" % [row["type_id"], entry["level"]]
			_style_active(button, bool(entry["active"]))
			button.pressed.connect(_on_priority_pressed.bind(row["type_id"], entry["level"]))
			line.add_child(button)
		_jobs_page.add_child(line)
	var hint := _label(_text("jobs_hint"), UiPalette.TEXT_DIM, _size("reason_font"))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_jobs_page.add_child(hint)


func _refresh_roster() -> void:
	_last_cap = _roster.cap()
	var rows: Array[Dictionary] = StaffPanelModel.roster_rows(_roster, _texts, _staff_config.loyalty_warn_below)
	_roster_title.text = _text("roster_title") % _roster.count()
	var lines := PackedStringArray()
	for row: Dictionary in rows:
		lines.append(row["text"])
	var signature: String = "\n".join(lines) + _training_signature()
	if signature == _roster_signature:
		return
	_roster_signature = signature
	_clear(_roster_box)
	if rows.is_empty():
		_roster_box.add_child(_label(_text("roster_empty"), UiPalette.TEXT_DIM, _size("reason_font")))
	for row: Dictionary in rows:
		var color: Color = UiPalette.TEAL if row["state"] != StaffMember.IDLE else UiPalette.TEXT
		if row["warn"]:
			color = UiPalette.SIGNAL_RED
		var line := HBoxContainer.new()
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(_label(row["text"], color, _size("reason_font")))
		_add_training_controls(line, int(row["id"]), String(row["name"]))
		_roster_box.add_child(line)


## Signature part for training state: changes when a session starts, ends or a minute passes.
func _training_signature() -> String:
	if _training == null:
		return ""
	var parts: PackedStringArray = []
	for member: StaffMember in _roster.members():
		var p: Dictionary = _training.progress_of(member.id)
		parts.append("%d:%s:%d" % [member.id, member.role, int(ceil(float(p.get("left", 0)) / 60.0)) if not p.is_empty() else -1])
		for role: StringName in _staff_config.trainable_roles():
			parts.append(str(bool(_training.quote(role)["ok"])))
	return "|".join(parts)


## Train buttons for a Runner, or the progress line and Cancel for a trainee.
func _add_training_controls(line: HBoxContainer, member_id: int, member_name: String) -> void:
	if _training == null:
		return
	var p: Dictionary = _training.progress_of(member_id)
	if not p.is_empty():
		var mins: int = int(ceil(float(p["left"]) / 60.0 / maxf(_ticks_per_second(), 1.0)))
		line.add_child(_label("  off duty, training %s: %d min left" % [_staff_config.role_name(p["role"]), mins], UiPalette.AMBER, _size("reason_font")))
		var cancel := _button("Cancel (refund half)", 0)
		cancel.name = "TrainCancel_%d" % member_id
		cancel.pressed.connect(func() -> void: _training.cancel(member_id))
		line.add_child(cancel)
		return
	var member: StaffMember = _member_of(member_id)
	if member == null or member.role != _staff_config.default_role:
		return
	for role: StringName in _staff_config.trainable_roles():
		var q: Dictionary = _training.quote(role)
		var mins: int = int(ceil(float(q["ticks"]) / 60.0 / maxf(_ticks_per_second(), 1.0)))
		var label: String = "Train %s %dc %ds %dm" % [_staff_config.role_name(role), q["coin"], q["supplies"], mins]
		var b := _button(label, 0)
		b.name = "Train_%d_%s" % [member_id, role]
		b.disabled = not bool(q["ok"])
		var site: String = _title_case(String(_staff_config.training_of(role).get("room", "job_room")))
		b.tooltip_text = "Train a %s: %d Coin, %d Supplies, %d min." % [_staff_config.role_name(role), q["coin"], q["supplies"], mins]
		if b.disabled:
			b.tooltip_text += " Needs a finished %s%s." % [site, " or a Guard post" if _staff_config.training_of(role).has("fallback_site") else ""]
		b.pressed.connect(func() -> void: _training.start(member_id, role))
		line.add_child(b)


func _member_of(member_id: int) -> StaffMember:
	for m: StaffMember in _roster.members():
		if m.id == member_id:
			return m
	return null


func _ticks_per_second() -> float:
	return _training.ticks_per_second() if _training != null else 1.0


func _on_hire_pressed(candidate: Candidate, role: StringName = &"") -> void:
	_roster.hire(candidate, role) # signals refresh the rows; a failed hire leaves them as they are


func _on_priority_pressed(type_id: StringName, level: StringName) -> void:
	_priorities.set_level(type_id, level)


func _on_member_hired(_member: StaffMember) -> void:
	_refresh_recruitment()
	_roster_signature = ""


func _on_funds_changed(_funds: int) -> void:
	_refresh_recruitment()


func _on_level_changed(_type_id: StringName, _level: StringName) -> void:
	_refresh_jobs()


func _clear(box: Control) -> void:
	for child: Node in box.get_children():
		box.remove_child(child)
		child.queue_free()


func _text(key: String) -> String:
	return String(_texts.get(key, key))


func _size(key: String) -> int:
	return int(_sizes.get(key, 0))


func _label(text: String, color: Color, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", font_size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _button(text: String, min_width: int) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.custom_minimum_size = Vector2(min_width, 0)
	button.add_theme_color_override("font_disabled_color", UiPalette.TEXT_DIM)
	_style_active(button, false)
	return button


## "crown_and_rat" -> "Crown and Rat".
static func _title_case(id: String) -> String:
	var words: PackedStringArray = id.split("_")
	for i: int in words.size():
		if i > 0 and ["and", "of", "the"].has(words[i]):
			continue
		words[i] = words[i].capitalize()
	return " ".join(words)


func _style_tab(button: Button, active: bool) -> void:
	_style_active(button, active)


func _style_toggle() -> void:
	if _toggle_button != null:
		_style_active(_toggle_button, visible)


func _style_active(button: Button, active: bool) -> void:
	for state: String in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, _button_style(active or state == "pressed"))
	var color: Color = UiPalette.CHARCOAL if active else UiPalette.TEXT
	button.add_theme_color_override("font_color", color)
	button.add_theme_color_override("font_hover_color", color)


func _button_style(active: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = UiPalette.AMBER if active else UiPalette.NAVY
	style.border_color = UiPalette.AMBER if active else UiPalette.TEAL
	style.set_border_width_all(1)
	style.set_content_margin_all(8)
	style.set_corner_radius_all(3)
	return style


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(UiPalette.NAVY, 0.95)
	style.border_color = UiPalette.TEAL
	style.set_border_width_all(1)
	style.set_content_margin_all(10)
	style.set_corner_radius_all(3)
	return style

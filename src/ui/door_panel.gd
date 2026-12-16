class_name DoorPanel
extends PanelContainer
## Door panel (design/walls-and-doors.md 3.7): tier, HP, state, mode buttons,
## role checkboxes, "crew may unbar" and Remove. Logic lives in DoorPanelModel;
## this node only draws it and forwards button presses. Rebuilt on every refresh.

var _model: DoorPanelModel
var _texts: Dictionary
var _box: VBoxContainer


## Binds the model and the registry whose signals keep the panel live.
func bind(model: DoorPanelModel, registry: BarrierRegistry, texts: Dictionary) -> void:
	_model = model
	_texts = texts
	name = "DoorPanel"
	visible = false
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -262.0
	offset_right = -12.0
	offset_top = 135.0
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_END
	custom_minimum_size = Vector2(250.0, 0.0)
	var style := StyleBoxFlat.new()
	style.bg_color = UiPalette.CHARCOAL
	style.border_color = UiPalette.TEAL
	style.set_border_width_all(1)
	style.set_content_margin_all(8)
	add_theme_stylebox_override("panel", style)
	_box = VBoxContainer.new()
	add_child(_box)
	registry.barrier_state_changed.connect(func(_i: int, _o: StringName, _n: StringName) -> void: refresh())
	registry.door_mode_changed.connect(func(_i: int, _o: StringName, _n: StringName, _s: StringName) -> void: refresh())
	registry.barrier_damaged.connect(func(_i: int, _h: int) -> void: refresh())
	registry.barrier_removed.connect(func(_i: int) -> void: refresh())


## Shows the panel for a door id.
func show_door(id: int) -> void:
	_model.select(id)
	refresh()


## Hides the panel and clears the selection.
func hide_panel() -> void:
	_model.select(-1)
	visible = false


## Rebuilds the contents; hides if the door is gone.
func refresh() -> void:
	if _model == null or _model.door_id() < 0:
		visible = false
		return
	if not _model.is_valid():
		hide_panel()
		return
	for child: Node in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
	visible = true
	_box.add_child(_label(_model.title(), "Title"))
	_box.add_child(_label(_model.hp_text(), "Hp"))
	_box.add_child(_label(_model.state_text(), "State"))
	if _model.needs_repair():
		var repair := Button.new()
		repair.name = "Repair"
		repair.text = _model.repair_text()
		repair.focus_mode = Control.FOCUS_NONE
		repair.disabled = _model.repair_status_text() == String(_texts.get("door_repair_queued", "A Runner will repair it"))
		repair.pressed.connect(_on_repair)
		_box.add_child(repair)
		var status: String = _model.repair_status_text()
		if status != "":
			_box.add_child(_label(status, "RepairStatus"))
	_add_panel_extras()
	if _model.is_door():
		_add_door_controls()
	var remove := Button.new()
	remove.name = "Remove"
	remove.text = String(_texts.get("door_remove", "Remove"))
	remove.focus_mode = Control.FOCUS_NONE
	remove.pressed.connect(_on_remove)
	_box.add_child(remove)


func _add_panel_extras() -> void:
	var stats: String = _model.stats_text()
	if stats != "":
		_box.add_child(_label(stats, "Stats"))


func _add_door_controls() -> void:
	var modes := HBoxContainer.new()
	modes.name = "Modes"
	for entry: Dictionary in _model.modes():
		var button := Button.new()
		button.name = "Mode_%s" % entry["id"]
		button.text = String(entry["label"])
		button.disabled = not bool(entry["enabled"]) or bool(entry["active"])
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(_on_mode.bind(entry["id"]))
		modes.add_child(button)
	_box.add_child(modes)
	_box.add_child(_label(String(_texts.get("door_roles", "Who may pass")), "RolesTitle"))
	for entry: Dictionary in _model.roles():
		var check := CheckBox.new()
		check.name = "Role_%s" % entry["id"]
		check.text = String(entry["label"])
		check.button_pressed = bool(entry["checked"])
		check.focus_mode = Control.FOCUS_NONE
		check.toggled.connect(_on_role.bind(entry["id"]))
		_box.add_child(check)
	var presets := HBoxContainer.new()
	presets.name = "RolePresets"
	for entry: Array in [["RoleAll", "door_roles_all", "All"], ["RoleDefenders", "door_roles_defenders", "Defenders only"]]:
		var preset := Button.new()
		preset.name = String(entry[0])
		preset.text = String(_texts.get(entry[1], entry[2]))
		preset.focus_mode = Control.FOCUS_NONE
		preset.pressed.connect(_on_preset.bind(String(entry[0]) == "RoleAll"))
		presets.add_child(preset)
	_box.add_child(presets)
	var clip := HBoxContainer.new()
	clip.name = "Clipboard"
	var copy := Button.new()
	copy.name = "Copy"
	copy.text = String(_texts.get("door_copy", "Copy"))
	copy.focus_mode = Control.FOCUS_NONE
	copy.pressed.connect(_on_copy)
	clip.add_child(copy)
	var paste := Button.new()
	paste.name = "Paste"
	paste.text = String(_texts.get("door_paste", "Paste"))
	paste.focus_mode = Control.FOCUS_NONE
	paste.disabled = not _model.can_paste()
	paste.pressed.connect(_on_paste)
	clip.add_child(paste)
	_box.add_child(clip)
	var up_text: String = _model.upgrade_text()
	if up_text != "":
		var upgrade := Button.new()
		upgrade.name = "Upgrade"
		upgrade.text = up_text
		upgrade.focus_mode = Control.FOCUS_NONE
		upgrade.disabled = not _model.can_upgrade()
		upgrade.tooltip_text = _model.upgrade_refused_text()
		upgrade.pressed.connect(_on_upgrade)
		_box.add_child(upgrade)
	for zone: Dictionary in _model.zones():
		_box.add_child(_label("%s: %s" % [String(_texts.get("door_zone_all", "All doors in")), String(zone["name"])], "ZoneTitle_%d" % int(zone["id"])))
		var zone_row := HBoxContainer.new()
		zone_row.name = "Zone_%d" % int(zone["id"])
		for mode: StringName in [BarrierRecord.MODE_AUTO, BarrierRecord.MODE_OPEN, BarrierRecord.MODE_LOCKED, BarrierRecord.MODE_SEALED]:
			var zb := Button.new()
			zb.name = "ZoneMode_%s" % mode
			zb.text = String(_texts.get("door_mode_%s" % mode, String(mode).capitalize()))
			zb.focus_mode = Control.FOCUS_NONE
			zb.pressed.connect(_on_zone_mode.bind(int(zone["id"]), mode))
			zone_row.add_child(zb)
		var zp := Button.new()
		zp.name = "ZonePaste"
		zp.text = String(_texts.get("door_paste_zone", "Paste to all"))
		zp.focus_mode = Control.FOCUS_NONE
		zp.disabled = not _model.can_paste()
		zp.pressed.connect(_on_zone_paste.bind(int(zone["id"])))
		zone_row.add_child(zp)
		_box.add_child(zone_row)
	var unbar := CheckBox.new()
	unbar.name = "Unbar"
	unbar.text = String(_texts.get("door_unbar", "Crew may unbar"))
	unbar.button_pressed = _model.crew_may_unbar()
	unbar.focus_mode = Control.FOCUS_NONE
	unbar.toggled.connect(_on_unbar)
	_box.add_child(unbar)


## Child node by name (for tests).
func part(part_name: String) -> Node:
	return _box.find_child(part_name, true, false)


func _label(text: String, label_name: String) -> Label:
	var label := Label.new()
	label.name = label_name
	label.text = text
	return label


func _on_preset(all: bool) -> void:
	if all:
		_model.set_roles_all()
	else:
		_model.set_roles_defenders()
	refresh()


func _on_copy() -> void:
	_model.copy_settings()
	refresh()


func _on_paste() -> void:
	_model.paste_settings()
	refresh()


func _on_upgrade() -> void:
	_model.upgrade()
	refresh()


func _on_zone_mode(zone_id: int, mode: StringName) -> void:
	_model.set_zone_mode(zone_id, mode)
	refresh()


func _on_zone_paste(zone_id: int) -> void:
	_model.paste_zone(zone_id)
	refresh()


func _on_repair() -> void:
	_model.request_repair()
	refresh()


func _on_mode(mode: StringName) -> void:
	_model.set_mode(mode)
	refresh()


func _on_role(pressed: bool, role: StringName) -> void:
	_model.set_role(role, pressed)


func _on_unbar(pressed: bool) -> void:
	_model.set_crew_may_unbar(pressed)


func _on_remove() -> void:
	_model.remove()
	refresh()

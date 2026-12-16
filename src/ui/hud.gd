class_name Hud
extends CanvasLayer
## Milestone 1 HUD: top resource bar (stub values from assets/data/hud.json),
## a selection info panel on the right and a controls hint.

var _info_title: Label
var _info_body: Label
var _info_warning: Label # red "missing required piece" line above the room panel body
var _wallet: Wallet
var _resource_labels: Dictionary = {}
var _tools: ToolController
var _tool_buttons: Dictionary = {}
var _status_label: Label
var _status_timer: Timer
var _status_seconds: float = 0.0
var _root: Control
var _place_line: Label
var _service: ConstructionService
var _room_buttons: Dictionary = {}
var _clock: SimClock
var _clock_label: Label
var _speed_buttons: Array[Button] = []
var _speed_row: HBoxContainer
var _tab_rows: Dictionary = {} # tab id -> HBoxContainer of that tab's buttons
var _tab_buttons: Dictionary = {}
var _tab: StringName = &"build"
var _zone_row: HBoxContainer # Resize and Delete zone: shown only while a zone is selected
var _extras_row: HBoxContainer # always-visible buttons (view toggle)
var _tools_view: Control
var _command_bar: CommandBar
var _command_mode: CommandMode
var _loyalty_warn_below: int = 0 # 0 = never show Loyalty
var _room_catalog: RoomCatalog
var _economy: EconomyConfig
var _seeker: NeedSeeking
var _holding_used: Callable # room id -> captives held (M45-S10)
var _room_ctx: Dictionary = {} # static room-panel numbers (wage, eat seconds, ...)
var _texts: Dictionary = {} # player-facing strings from hud.json "texts"
var _palette_panel: FurniturePalettePanel
var _prisoner_screen: PrisonerScreen
var _selection_card: SelectionCard
var _selection_model: SelectionCardModel
const HOLDING_ZONE := &"holding_cells"
var _sel_zone: StringName = &"" # zone type of the selected room ("" = none)
var _sel_room_id: int = -1

## Cost / reason line colours while previewing a placement.
const PLACE_OK_COLOR := UiPalette.TEAL
const PLACE_BAD_COLOR := UiPalette.SIGNAL_RED

## Toolbar layout: tool, button text, shortcut hint, enabled yet, tab.
const TOOLBAR: Array = [
	[ToolController.Tool.SELECT, "Select", "Z", true, &"build"],
	[ToolController.Tool.DIG, "Dig", "X", true, &"build"],
	[ToolController.Tool.REMOVE, "Remove", "Del", true, &"build"],
	[ToolController.Tool.PLACE_ROOM, "Place room", "T", true, &"rooms"],
	[ToolController.Tool.FURNITURE, "Furniture", "F", true, &"rooms"],
	[ToolController.Tool.WALL, "Wall", "B", true, &"defence"],
	[ToolController.Tool.DOOR, "Door", "N", true, &"defence"],
	[ToolController.Tool.TRAP, "Trap", "I", true, &"defence"],
]
## Icons that live outside TOOL_ICON_DIR: icon name -> texture path.
const ICON_OVERRIDES := {"tool_trap": "res://assets/ui/icons/alerts/trap_fired.png"}
## Tab ids in order; the button text is hud.json "tab_<id>".
const TABS: Array[StringName] = [&"build", &"rooms", &"defence", &"crew"]
const TOOL_ICON_DIR := "res://assets/ui/toolbar/"


## Builds the HUD from stub values.
func setup(values: Dictionary) -> void:
	var texts: Variant = values.get("texts", {})
	_texts = texts if texts is Dictionary else {}
	var root := Control.new()
	root.name = "Root"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root = root
	add_child(root)
	root.add_child(_build_top_bar())
	root.add_child(_build_info_panel())
	root.add_child(_build_hint())
	root.add_child(_build_toolbar())
	_status_timer = Timer.new()
	_status_timer.one_shot = true
	_status_timer.timeout.connect(_on_status_timeout)
	add_child(_status_timer)
	clear_selection()


## Shows the sim clock as "Day N HH:MM" and builds the speed buttons
## (labels from sim.json) with the active one highlighted. Call after setup().
func bind_clock(clock: SimClock, speed_labels: Array[String]) -> void:
	_clock = clock
	_clock.speed_changed.connect(_on_speed_changed)
	for speed: int in speed_labels.size():
		var button := Button.new()
		button.name = "Speed_%d" % speed
		button.text = speed_labels[speed]
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_filter = Control.MOUSE_FILTER_STOP
		button.pressed.connect(_clock.set_speed.bind(speed))
		_speed_buttons.append(button)
		_speed_row.add_child(button)
	_on_speed_changed(_clock.speed())
	refresh_clock()


## Updates the top-bar clock text from the sim clock.
func refresh_clock() -> void:
	if _clock != null:
		_clock_label.text = _clock.clock_text()


func _on_speed_changed(speed: int) -> void:
	for i: int in _speed_buttons.size():
		var active: bool = i == speed
		var button: Button = _speed_buttons[i]
		button.add_theme_stylebox_override("normal", _button_style(active))
		button.add_theme_stylebox_override("hover", _button_style(active))
		button.add_theme_stylebox_override("pressed", _button_style(true))
		button.add_theme_color_override("font_color", UiPalette.CHARCOAL if active else UiPalette.TEXT)
		button.add_theme_color_override("font_hover_color", UiPalette.CHARCOAL if active else UiPalette.TEXT)


## Shows the funds of a wallet and keeps them current via funds_changed.
## Call after setup().
func bind_wallet(wallet: Wallet) -> void:
	if _wallet != null and _wallet.funds_changed.is_connected(_on_funds_changed):
		_wallet.funds_changed.disconnect(_on_funds_changed)
	_wallet = wallet
	_wallet.funds_changed.connect(_on_funds_changed)
	if not _wallet.supplies_changed.is_connected(_on_supplies_changed):
		_wallet.supplies_changed.connect(_on_supplies_changed)
	_on_funds_changed(_wallet.funds)
	_on_supplies_changed(_wallet.supplies)


## Enables the room info panel and the top-bar tooltips. Call after setup()
## and bind_wallet(). `seeker` may be null (no slot counts). ctx carries
## wage, eat_seconds, mine_supplies, kitchen_room (see RoomInfoText).
## Zone panel hook: `used_in_room` takes a room id and returns the captives held there.
func bind_holding(used_in_room: Callable) -> void:
	_holding_used = used_in_room


func bind_room_info(room_catalog: RoomCatalog, economy: EconomyConfig, seeker: NeedSeeking, ctx: Dictionary) -> void:
	_room_catalog = room_catalog
	_economy = economy
	_seeker = seeker
	_room_ctx = ctx
	for key: String in _resource_labels:
		var label := _resource_labels[key] as Label
		label.mouse_filter = Control.MOUSE_FILTER_STOP
		label.tooltip_text = RoomInfoText.resource_tooltip(key, economy, _texts, ctx)
	for id: StringName in _room_buttons:
		var rule: String = RoomInfoText.size_rule(id, room_catalog, economy, ctx)
		if rule != "" and _texts.has("room_size_tip"):
			(_room_buttons[id] as Button).tooltip_text = _text("room_size_tip") % rule


## Tooltip of a top-bar resource label: funds or supplies (for tests).
func resource_tooltip(key: String) -> String:
	return (_resource_labels[key] as Label).tooltip_text


## Runner Loyalty under this value shows in the info panel. Call after setup().
func bind_loyalty_warn(warn_below: int) -> void:
	_loyalty_warn_below = warn_below


## Top-bar resource label text by key: funds, supplies (for tests).
func resource_text(key: String) -> String:
	return (_resource_labels[key] as Label).text


## Connects the toolbar to a tool controller: buttons switch the tool, the
## active tool is highlighted, and "Dug N tiles" shows after a dig for
## status_seconds. Call after setup().
func bind_tools(tools: ToolController, status_seconds: float) -> void:
	_tools = tools
	_status_seconds = status_seconds
	_tools.tool_changed.connect(_on_tool_changed)
	_tools.dug.connect(_on_dug)
	_on_tool_changed(_tools.current_tool())


## Builds the room picker and shows placement feedback: the cost / reason line
## while previewing, and "Placed ..." / "Removed ..." status lines. Call after
## setup() and bind_tools().
func bind_construction(service: ConstructionService) -> void:
	_service = service
	var catalog: RoomCatalog = service.room_catalog()
	_root.add_child(_build_room_picker(catalog))
	_tools.place_preview.connect(_on_place_preview)
	_tools.drag_ended.connect(_on_drag_ended)
	_tools.action_failed.connect(show_status)
	_tools.room_type_selected.connect(_on_room_type_selected)
	service.room_placed.connect(_on_room_placed)
	service.room_removed.connect(_on_room_removed)
	if _tools.room_type() != &"":
		_on_room_type_selected(_tools.room_type())


## Builds the furniture palette panel (Z7). It opens when the FURNITURE tool is active or a
## zone is selected with Select, and closes when neither applies. Call after bind_tools(),
## bind_wallet() and bind_room_info().
func bind_furniture_palette(palette: FurniturePalette) -> void:
	_palette_panel = FurniturePalettePanel.new()
	_palette_panel.setup(palette, _texts, _panel_style(UiPalette.NAVY, UiPalette.TEAL), _economy.lamp_bonus_per_piece if _economy != null else 0.0)
	_root.add_child(_palette_panel)
	_palette_panel.piece_chosen.connect(_tools.select_piece)
	_tools.furniture_piece_selected.connect(func(piece_id: StringName, _rot: int) -> void: _palette_panel.set_active_piece(piece_id))
	if _wallet != null:
		_wallet.funds_changed.connect(func(_v: int) -> void: _refresh_palette())
		_wallet.supplies_changed.connect(func(_v: int) -> void: _refresh_palette())
	if _room_catalog != null:
		_room_catalog.furniture_changed.connect(_refresh_palette)
	_sync_palette()


## The palette panel (null until bind_furniture_palette), for tests.
func palette_panel() -> FurniturePalettePanel:
	return _palette_panel


## Opens the palette for a zone type without a selected zone (evidence runs, tests).
func open_palette_for(zone_type: StringName, room_id: int = -1) -> void:
	if _palette_panel == null:
		return
	_palette_panel.open_for(zone_type, room_id, _room_catalog.display_name(zone_type) if _room_catalog != null else String(zone_type))


func _refresh_palette() -> void:
	if _palette_panel != null and _palette_panel.is_open():
		_palette_panel.refresh()


## Shows, retargets or hides the palette from the tool and the selected zone.
func _sync_palette() -> void:
	_sync_prisoner_screen()
	_sync_zone_buttons()
	if _palette_panel == null or _tools == null:
		return
	var tool: ToolController.Tool = _tools.current_tool()
	if _sel_zone != &"" and (tool == ToolController.Tool.SELECT or tool == ToolController.Tool.FURNITURE):
		if not _palette_panel.is_open() or _palette_panel.zone_type() != _sel_zone or _palette_panel.room_id() != _sel_room_id:
			open_palette_for(_sel_zone, _sel_room_id)
	elif tool == ToolController.Tool.FURNITURE:
		if not _palette_panel.is_open() or _palette_panel.zone_type() != &"":
			_palette_panel.open_empty()
	else:
		_palette_panel.close()


## Adds a button to the bottom toolbar and returns it (for panels opened from the toolbar).
## `group` is a tab id (build, rooms, defence, crew), `zone` (Resize and Delete zone, shown
## only while a zone is selected) or `extras` (always shown). Call after setup().
func add_toolbar_button(button_name: String, text: String, group: StringName = &"extras") -> Button:
	var button := Button.new()
	button.name = button_name
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	var row: HBoxContainer = _extras_row
	if group == &"zone":
		row = _zone_row
	elif _tab_rows.has(group):
		row = _tab_rows[group]
	row.add_child(button)
	return button


## Adds a panel on top of the HUD layer. Call after setup().
func add_overlay(control: Control) -> void:
	_root.add_child(control)


## Shows a short status line that clears itself after the configured time.
func show_status(text: String) -> void:
	_status_label.text = text
	_status_label.visible = true
	_status_timer.stop()
	if _status_seconds > 0.0:
		_status_timer.start(_status_seconds)


## Shows a selected cell.
func show_cell(info: CellInfo) -> void:
	_info_title.text = info.display_name
	var lines: PackedStringArray = []
	if info.room != null and info.worker == null and _economy != null:
		var panel: Dictionary = RoomInfoText.room_panel(info.room, _room_catalog, _economy, _texts, _live_ctx(info.room))
		_info_title.text = String(panel["title"])
		var body: PackedStringArray = panel["lines"] as PackedStringArray
		if _info_warning != null and String(panel["warning"]) != "":
			body = body.slice(1) # the red warning label shows it first
		_info_body.text = "\n".join(body)
		_info_warning.text = String(panel["warning"])
		_info_warning.visible = _info_warning.text != ""
		_sel_zone = info.room.type_id
		_sel_room_id = info.room.id
		_sync_palette()
		return
	_sel_zone = &""
	_sel_room_id = -1
	_sync_palette()
	if info.worker != null:
		_info_title.text = info.worker.display_name
		lines.append(_text("worker_skill") % info.worker.skill)
		lines.append(_text("worker_state") % _text("state_%s" % info.worker.state))
		if info.worker.job_name == "":
			lines.append(_text("worker_job") % _text("job_none"))
		else:
			lines.append(_text("worker_job") % (_text("job_at") % [info.worker.job_name, info.worker.job_cell.x, info.worker.job_cell.y]))
		lines.append(_text("worker_food") % roundi(info.worker.food))
		lines.append(_text("worker_rest") % roundi(info.worker.rest))
		if info.worker.loyalty < _loyalty_warn_below:
			lines.append(_text("worker_loyalty") % info.worker.loyalty)
		for note: String in info.worker.notes:
			if not note.is_empty():
				lines.append(note)
		lines.append(_text("worker_debug") % _text("debug_yes" if info.worker.informer else "debug_no"))
	lines.append("Position: %d, %d" % [info.cell.x, info.cell.y])
	lines.append("Walkable: %s" % ("no" if info.solid else "yes"))
	lines.append("Diggable: %s" % ("yes" if info.diggable else "no"))
	_info_body.text = "\n".join(lines)
	_info_warning.visible = false


func _live_ctx(room: PlacedRoom) -> Dictionary:
	var ctx: Dictionary = _room_ctx.duplicate()
	if _seeker != null:
		ctx["occupied"] = _seeker.occupied(room.id)
		ctx["slots"] = _seeker.slots(room)
	if _holding_used.is_valid() and room.type_id == &"holding_cells":
		ctx["occupied"] = int(_holding_used.call(room.id)) # captives held in this zone (M45-S10)
	if _wallet != null:
		ctx["supplies"] = _wallet.supplies
		ctx["supplies_cap"] = maxi(_wallet.supplies_cap, 0)
	return ctx


## Info panel title text (for tests).
func info_title_text() -> String:
	return _info_title.text


## Info panel body text (for tests).
func info_body_text() -> String:
	return _info_body.text


## Controls hint text (for tests).
func hint_text() -> String:
	return (_root.get_node("ControlsHint") as Label).text


func _text(key: String) -> String:
	return String(_texts.get(key, key))


## Resets the info panel to its empty state.
func clear_selection() -> void:
	_sel_zone = &""
	_sel_room_id = -1
	if _tools != null and _tools.current_tool() == ToolController.Tool.FURNITURE:
		_tools.set_tool(ToolController.Tool.SELECT) # closing the palette (Esc) returns to Select
	_sync_palette()
	_info_title.text = "Nothing selected"
	_info_body.text = "Click a tile to inspect it."
	_info_warning.visible = false


func _on_tool_changed(tool: ToolController.Tool) -> void:
	_sync_palette()
	if tool != ToolController.Tool.SELECT and _command_mode != null:
		_command_mode.cancel() # an armed command ends when another tool takes over
	_sync_bottom_bar()
	for entry: Array in TOOLBAR:
		if entry[0] == tool and _tab_rows.has(entry[4]) and _tab != entry[4]:
			show_tab(entry[4])
	for id: ToolController.Tool in _tool_buttons:
		var button := _tool_buttons[id] as Button
		var active: bool = id == tool
		button.add_theme_stylebox_override("normal", _button_style(active))
		button.add_theme_stylebox_override("hover", _button_style(active))
		button.add_theme_stylebox_override("pressed", _button_style(true))
		button.add_theme_color_override("font_color", UiPalette.CHARCOAL if active else UiPalette.TEXT)
		button.add_theme_color_override("font_hover_color", UiPalette.CHARCOAL if active else UiPalette.TEXT)


func _on_dug(count: int) -> void:
	show_status("Dug %d tiles" % count)


func _on_place_preview(rect: Rect2i, result: PlacementResult) -> void:
	var catalog: RoomCatalog = _service.room_catalog()
	if result.ok:
		_place_line.text = _text("place_ok") % [catalog.display_name(_tools.room_type()), rect.size.x * rect.size.y, result.cost, result.supplies_cost]
		var rule: String = _size_rule_text(_tools.room_type())
		if rule != "":
			_place_line.text += "\n" + rule
	else:
		_place_line.text = result.text
	_place_line.add_theme_color_override("font_color", PLACE_OK_COLOR if result.ok else PLACE_BAD_COLOR)
	_place_line.visible = true


func _size_rule_text(type_id: StringName) -> String:
	if _economy == null or _room_catalog == null or not _texts.has("place_size_rule"):
		return ""
	var rule: String = RoomInfoText.size_rule(type_id, _room_catalog, _economy, _room_ctx)
	return "" if rule == "" else _text("place_size_rule") % rule


func _on_drag_ended() -> void:
	_place_line.visible = false


func _on_room_placed(room: PlacedRoom) -> void:
	var placed: String = _text("placed_status") % [_service.room_catalog().display_name(room.type_id), room.price_paid, room.supplies_paid]
	var rule: String = _size_rule_text(room.type_id)
	show_status(placed if rule == "" else placed + "\n" + rule)


func _on_room_removed(room: PlacedRoom, refund: int) -> void:
	show_status("Removed %s, refunded %d" % [_service.room_catalog().display_name(room.type_id), refund])


func _on_room_type_selected(type_id: StringName) -> void:
	for id: StringName in _room_buttons:
		var button := _room_buttons[id] as Button
		var active: bool = id == type_id
		button.add_theme_stylebox_override("normal", _button_style(active))
		button.add_theme_color_override("font_color", UiPalette.CHARCOAL if active else UiPalette.TEXT)


func _on_room_button(type_id: StringName) -> void:
	_tools.select_room_type(type_id)


func _build_room_picker(catalog: RoomCatalog) -> Control:
	var panel := PanelContainer.new()
	panel.name = "RoomPicker"
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.offset_left = 12.0
	panel.offset_top = 84.0
	panel.add_theme_stylebox_override("panel", _panel_style(UiPalette.NAVY, UiPalette.TEAL))
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(column)
	var title := _label(_text("zones_header") if _texts.has("zones_header") else "Zones", UiPalette.AMBER)
	title.add_theme_font_size_override("font_size", 18)
	column.add_child(title)
	if _texts.has("zones_hint"):
		var hint := _label(_text("zones_hint"), UiPalette.TEXT_DIM)
		hint.name = "ZonesHint"
		column.add_child(hint)
	for id: StringName in catalog.type_ids():
		var min_size: Vector2i = catalog.min_size(id)
		var text: String = _text("room_list_cost_coin") % [catalog.display_name(id), min_size.x, min_size.y, catalog.cost_per_tile(id)]
		if catalog.supplies_per_tile(id) > 0 or not _texts.has("room_list_cost_coin"):
			text = _text("room_list_cost") % [catalog.display_name(id), min_size.x, min_size.y, catalog.cost_per_tile(id), catalog.supplies_per_tile(id)]
		var button := Button.new()
		button.name = "Room_%s" % id
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_filter = Control.MOUSE_FILTER_STOP
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if catalog.is_unlocked(id):
			button.text = text
			button.pressed.connect(_on_room_button.bind(id))
		else:
			button.text = ("%s  (tier %d)" % [text, catalog.tier_of(id)]) if catalog.tier_of(id) > 0 else ("%s  (locked)" % text)
			button.disabled = true
			button.tooltip_text = "Unlocks at tier %d" % catalog.tier_of(id)
			button.add_theme_color_override("font_disabled_color", UiPalette.TEXT_DIM)
		_room_buttons[id] = button
		column.add_child(button)
	return panel


func _on_status_timeout() -> void:
	_status_label.visible = false


func _build_toolbar() -> Control:
	var column := VBoxContainer.new()
	column.name = "ToolbarArea"
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.grow_vertical = Control.GROW_DIRECTION_BEGIN
	column.offset_bottom = -12.0
	column.alignment = BoxContainer.ALIGNMENT_END
	_status_label = _label("", UiPalette.AMBER)
	_status_label.name = "StatusLine"
	_status_label.visible = false
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_status_label)
	_place_line = _label("", PLACE_OK_COLOR)
	_place_line.name = "PlaceInfoLine"
	_place_line.visible = false
	_place_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_place_line)
	var panel := PanelContainer.new()
	panel.name = "Toolbar"
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", _panel_style(UiPalette.CHARCOAL, UiPalette.TEAL))
	column.add_child(panel)
	var body := VBoxContainer.new()
	body.name = "ToolbarBody"
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(body)
	var tools := VBoxContainer.new()
	tools.name = "ToolsView"
	tools.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(tools)
	_tools_view = tools
	var tab_row := HBoxContainer.new()
	tab_row.name = "Tabs"
	tab_row.add_theme_constant_override("separation", 4)
	tab_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tools.add_child(tab_row)
	for tab: StringName in TABS:
		var tab_button := Button.new()
		tab_button.name = "Tab_%s" % tab
		tab_button.text = _text("tab_%s" % tab) if _texts.has("tab_%s" % tab) else String(tab).capitalize()
		tab_button.focus_mode = Control.FOCUS_NONE
		tab_button.mouse_filter = Control.MOUSE_FILTER_STOP
		tab_button.pressed.connect(show_tab.bind(tab))
		tab_row.add_child(tab_button)
		_tab_buttons[tab] = tab_button
	var content := HBoxContainer.new()
	content.name = "ToolRow"
	content.add_theme_constant_override("separation", 8)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tools.add_child(content)
	for tab: StringName in TABS:
		var row := HBoxContainer.new()
		row.name = "Row_%s" % tab
		row.add_theme_constant_override("separation", 8)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(row)
		_tab_rows[tab] = row
	_zone_row = HBoxContainer.new()
	_zone_row.name = "ZoneButtons"
	_zone_row.add_theme_constant_override("separation", 8)
	_zone_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zone_row.visible = false
	content.add_child(_zone_row)
	_extras_row = HBoxContainer.new()
	_extras_row.name = "Extras"
	_extras_row.add_theme_constant_override("separation", 8)
	_extras_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(_extras_row)
	for entry: Array in TOOLBAR:
		var id: ToolController.Tool = entry[0]
		var button := Button.new()
		button.name = "Tool_%s" % entry[1]
		button.text = ("%s [%s]" % [entry[1], entry[2]]) if entry[2] != "" else String(entry[1])
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_filter = Control.MOUSE_FILTER_STOP
		button.disabled = not bool(entry[3])
		button.pressed.connect(_on_tool_button.bind(id))
		_apply_icon(button, "tool_%s" % String(entry[1]).to_lower().replace(" ", "_"))
		_tool_buttons[id] = button
		(_tab_rows[entry[4]] as HBoxContainer).add_child(button)
	show_tab(&"build")
	return column


## Shows one tab of the tool bar (Build, Rooms, Defence, Crew).
func show_tab(tab: StringName) -> void:
	if not _tab_rows.has(tab):
		return
	_tab = tab
	for id: StringName in _tab_rows:
		(_tab_rows[id] as Control).visible = id == tab
		var b: Button = _tab_buttons[id]
		b.add_theme_stylebox_override("normal", _button_style(id == tab))
		b.add_theme_color_override("font_color", UiPalette.CHARCOAL if id == tab else UiPalette.TEXT)


## The tab showing now (for tests).
func current_tab() -> StringName:
	return _tab


## Adds the Defence tab's flag buttons and the unit command bar, and switches the bar to
## unit commands while crew are selected. Call after bind_selection_card() and bind_tools().
func bind_command_bar(mode: CommandMode, command: CommandController) -> void:
	_command_mode = mode
	_command_bar = CommandBar.new()
	_command_bar.setup(_selection_model, command, mode, _texts)
	(_tools_view.get_parent() as Control).add_child(_command_bar)
	if _selection_card != null:
		_selection_card.set_panel_enabled(false)
	for entry: Array in [["Post_Guard", &"guard_post", CommandMode.Kind.GUARD], ["Post_Patrol", &"patrol_route", CommandMode.Kind.PATROL]]:
		var kind: CommandMode.Kind = entry[2]
		var button: Button = add_toolbar_button(String(entry[0]), String(_texts.get("btn_%s" % entry[1], String(entry[1]))), &"defence")
		button.tooltip_text = String(_texts.get("btn_%s_tip" % entry[1], ""))
		_apply_icon(button, "tool_%s" % entry[1])
		button.pressed.connect(func() -> void:
			if _tools != null and _tools.current_tool() != ToolController.Tool.SELECT:
				_tools.set_tool(ToolController.Tool.SELECT)
			_command_mode.arm(kind))
	mode.refused.connect(func(reason: String) -> void: show_status(_text(reason)))
	mode.changed.connect(_sync_bottom_bar)
	command.selection.changed.connect(_sync_bottom_bar)
	_sync_bottom_bar()


## The unit command bar (null until bind_command_bar), for tests.
func command_bar() -> CommandBar:
	return _command_bar


## True while the bottom bar shows unit commands instead of tools (for tests).
func shows_unit_commands() -> bool:
	return _command_bar != null and _command_bar.visible


## True while Resize and Delete zone show (for tests).
func zone_buttons_visible() -> bool:
	return _zone_row.visible


func _sync_bottom_bar() -> void:
	if _command_bar == null or _tools_view == null:
		return
	var units: bool = _selection_card != null and _selection_card.selected_count() > 0
	var select_tool: bool = _tools == null or _tools.current_tool() == ToolController.Tool.SELECT
	_command_bar.visible = units and select_tool
	_tools_view.visible = not _command_bar.visible


func _sync_zone_buttons() -> void:
	var tool: ToolController.Tool = _tools.current_tool() if _tools != null else ToolController.Tool.SELECT
	_zone_row.visible = _sel_zone != &"" or tool == ToolController.Tool.RESIZE


func _apply_icon(button: Button, icon_name: String) -> void:
	var path: String = String(ICON_OVERRIDES.get(icon_name, "%s%s.png" % [TOOL_ICON_DIR, icon_name]))
	if ResourceLoader.exists(path):
		button.icon = load(path) as Texture2D
		button.expand_icon = false
		button.add_theme_constant_override("icon_max_width", 28) # 64 px art drawn at 28
		button.custom_minimum_size = Vector2(0, 36)


func _on_tool_button(tool: ToolController.Tool) -> void:
	if _tools != null:
		_tools.set_tool(tool)


func _button_style(active: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = UiPalette.AMBER if active else UiPalette.NAVY
	style.border_color = UiPalette.AMBER if active else UiPalette.TEAL
	style.set_border_width_all(1)
	style.set_content_margin_all(8)
	style.set_corner_radius_all(3)
	return style


func _on_funds_changed(funds: int) -> void:
	if _resource_labels.has("funds"):
		(_resource_labels["funds"] as Label).text = _text("label_coin") % funds


func _on_supplies_changed(supplies: int) -> void:
	if _resource_labels.has("supplies"):
		var cap: int = maxi(_wallet.supplies_cap, 0)
		(_resource_labels["supplies"] as Label).text = _text("label_supplies") % [supplies, cap]


func _build_top_bar() -> Control:
	var bar := PanelContainer.new()
	bar.name = "TopBar"
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	bar.add_theme_stylebox_override("panel", _panel_style(UiPalette.CHARCOAL, UiPalette.TEAL))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	bar.add_child(row)
	for key: String in ["funds", "supplies"]:
		var label := _label("", UiPalette.TEXT)
		label.name = "Resource_%s" % key
		_resource_labels[key] = label
		row.add_child(label)
	(_resource_labels["funds"] as Label).text = _text("label_coin") % 0
	(_resource_labels["supplies"] as Label).text = _text("label_supplies") % [0, 0]
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	_clock_label = _label("", UiPalette.AMBER)
	_clock_label.name = "ClockLabel"
	row.add_child(_clock_label)
	var speeds := HBoxContainer.new()
	speeds.name = "SpeedButtons"
	speeds.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speeds.add_theme_constant_override("separation", 4)
	row.add_child(speeds)
	_speed_row = speeds
	return bar


func _build_info_panel() -> Control:
	var panel := PanelContainer.new()
	panel.name = "InfoPanel"
	panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.offset_left = -270.0
	panel.offset_top = 52.0
	panel.offset_right = -12.0
	panel.custom_minimum_size = Vector2(258, 0)
	panel.add_theme_stylebox_override("panel", _panel_style(UiPalette.NAVY, UiPalette.TEAL))
	var column := VBoxContainer.new()
	panel.add_child(column)
	_info_title = _label("", UiPalette.AMBER)
	_info_title.add_theme_font_size_override("font_size", 18)
	column.add_child(_info_title)
	_info_warning = _label("", PLACE_BAD_COLOR)
	_info_warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_warning.visible = false
	column.add_child(_info_warning)
	_info_body = _label("", UiPalette.TEXT)
	_info_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_body.custom_minimum_size = Vector2(238, 0)
	column.add_child(_info_body)
	return panel


func _build_hint() -> Control:
	var hint := _label(_text("controls_hint"), UiPalette.TEXT_DIM)
	hint.name = "ControlsHint"
	# Stops left of the info panel (right inset = panel width + margins) and
	# wraps within that width instead of running underneath it.
	hint.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hint.offset_left = 12.0
	hint.offset_right = -282.0
	hint.offset_top = 50.0
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 14)
	return hint


func _label(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _panel_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(background, 0.92)
	style.border_color = border
	style.set_border_width_all(1)
	style.set_content_margin_all(10)
	style.set_corner_radius_all(3)
	return style


## Builds the prisoner screen (M45-S13b). It opens when a Holding Cells zone is selected.
## service: PrisonerService (options_for / decide). captives: () -> Array[Captive].
## info_of: (captive id) -> {grit, max_grit}. Call after setup().
func bind_prisoners(service: Object, captives: Callable = Callable(), info_of: Callable = Callable()) -> void:
	_prisoner_screen = PrisonerScreen.new()
	_prisoner_screen.setup(PrisonerScreenModel.new(service, captives, info_of, _texts), _texts, _panel_style(UiPalette.NAVY, UiPalette.AMBER))
	_root.add_child(_prisoner_screen)
	if service != null and service.has_signal("prisoner_decided"):
		service.connect("prisoner_decided", func(_id: int, _option: StringName) -> void: _prisoner_screen.refresh())
	_sync_prisoner_screen()


## The prisoner screen (null until bind_prisoners), for tests.
func prisoner_screen() -> PrisonerScreen:
	return _prisoner_screen


## Opens the prisoner screen without a selected zone (evidence runs, tests).
func open_prisoner_screen() -> void:
	if _prisoner_screen != null:
		_prisoner_screen.open()


func _sync_prisoner_screen() -> void:
	if _prisoner_screen == null:
		return
	if _sel_zone == HOLDING_ZONE:
		if not _prisoner_screen.is_open():
			_prisoner_screen.open()
	else:
		_prisoner_screen.close()


## Builds the selection card, box-select frame and hover cursor text (M45-S12).
## member_of: (id) -> StaffMember. engagement: Engagement (combatant_of, set_stance).
func bind_selection_card(command: CommandController, member_of: Callable, engagement: Object,
		behaviour_of: Callable = Callable()) -> void:
	_selection_card = SelectionCard.new()
	_selection_model = SelectionCardModel.new(command.selection, member_of, engagement, _texts, behaviour_of)
	_selection_card.setup(_selection_model, command, _texts, _panel_style(UiPalette.NAVY, UiPalette.TEAL))
	_root.add_child(_selection_card)


## The selection card (null until bind_selection_card), for tests.
func selection_card() -> SelectionCard:
	return _selection_card

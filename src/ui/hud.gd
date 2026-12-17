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
var _dock: ToolDock # the bottom-left category dock and its flyout
var _toolbar_shown: bool = true
var _bottom_dock: VBoxContainer # stacked bottom-left panels: the tool dock
var _toolbar_area: Control # bottom-centre status lines + context buttons, kept clear of the dock
var _toolbar_panel: Control
var _furniture_button: Button
var _zone_title: Label # context panel heading: the selected zone's name
var _prisoners_button: Button # Holding Cells only: opens the prisoner screen
var _status_label: Label
var _status_timer: Timer
var _status_seconds: float = 0.0
var _root: Control
var _place_line: Label
var _service: ConstructionService
var _clock: SimClock
var _clock_label: Label
var _speed_buttons: Array[Button] = []
var _speed_row: HBoxContainer
var _info_scroll: ScrollContainer # the info text scrolls when it is taller than the free space
var _left_dock: VBoxContainer # stacked top-left panels (steps, zones): they flow, so cannot overlap
var _right_dock: VBoxContainer # stacked top-right panels (info, barrier palette, door panel)
var _zone_row: HBoxContainer # Resize and Delete zone: shown only while a zone is selected
var _extras_row: HBoxContainer # always-visible buttons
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
const TOP_BAR_CLEAR := 68.0 # docks start below the framed top bar
const HOLDING_ZONE := &"holding_cells"
var _sel_zone: StringName = &"" # zone type of the selected room ("" = none)
var _sel_room_id: int = -1
var _topbar_row: HBoxContainer # right end of the top bar: Top-down, Menu

## Cost / reason line colours while previewing a placement.
const PLACE_OK_COLOR := UiPalette.TEAL
const PLACE_BAD_COLOR := UiPalette.SIGNAL_RED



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
	_left_dock = _make_dock("LeftDock", Control.PRESET_TOP_LEFT, 12.0, TOP_BAR_CLEAR)
	_right_dock = _make_dock("RightDock", Control.PRESET_TOP_RIGHT, -12.0, TOP_BAR_CLEAR)
	_right_dock.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	root.add_child(_left_dock)
	root.add_child(_right_dock)
	dock_right(_build_info_panel())
	root.add_child(_build_toolbar())
	_bottom_dock = VBoxContainer.new()
	_bottom_dock.name = "BottomLeftDock"
	_bottom_dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_dock.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_bottom_dock.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bottom_dock.offset_left = 12.0
	_bottom_dock.offset_bottom = -12.0
	root.add_child(_bottom_dock)
	_dock = ToolDock.new()
	dock_bottom_left(_dock)
	_dock.setup()
	_dock.tool_requested.connect(_on_tool_button)
	_dock.zone_requested.connect(_on_room_button)
	_dock.floor_requested.connect(_on_floor_button)
	_dock.category_pressed.connect(_on_category_pressed)
	_dock.crew_window_pressed.connect(func() -> void: window_requested.emit(&"crew"))
	_status_timer = Timer.new()
	_status_timer.one_shot = true
	_status_timer.timeout.connect(_on_status_timeout)
	add_child(_status_timer)
	clear_selection()


## Width reserved for the right dock (panels, the event feed sits just left of it).
## Height kept clear above the toolbar for the two status lines.
const STATUS_RESERVE := 44.0
const RIGHT_DOCK_WIDTH := 332.0


func _make_dock(dock_name: String, preset: Control.LayoutPreset, left_or_right: float, top: float) -> VBoxContainer:
	var dock := VBoxContainer.new()
	dock.name = dock_name
	dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock.add_theme_constant_override("separation", 6)
	dock.set_anchors_preset(preset)
	if preset == Control.PRESET_TOP_LEFT:
		dock.offset_left = left_or_right
	else:
		dock.offset_right = left_or_right
	dock.offset_top = top
	return dock


## Hides or shows the tool bar (a big window such as Research takes the bottom of the screen).
func set_toolbar_visible(shown: bool) -> void:
	var bar: Node = find_child("ToolbarArea", true, false)
	if bar != null:
		(bar as Control).visible = shown
	_toolbar_shown = shown
	if _bottom_dock != null:
		_bottom_dock.visible = shown


## Hides or shows both side stacks (a wide centre panel such as Staff takes the room).
func set_left_dock_visible(shown: bool) -> void:
	_left_dock.visible = shown
	_right_dock.visible = shown


## Puts a panel in the top-left stack (index -1 = after the others). Hidden panels take no room.
func dock_left(control: Control, index: int = -1) -> void:
	_stack(_left_dock, control, index)


## Puts a panel in the bottom-left stack (the tool dock). Panels in a stack flow, so cannot overlap.
func dock_bottom_left(control: Control, index: int = -1) -> void:
	_stack(_bottom_dock, control, index)


## Puts a panel in the top-right stack (index -1 = after the others).
func dock_right(control: Control, index: int = -1) -> void:
	_stack(_right_dock, control, index)
	control.size_flags_horizontal = Control.SIZE_SHRINK_END


func _stack(dock: VBoxContainer, control: Control, index: int) -> void:
	if control.get_parent() != null:
		control.get_parent().remove_child(control)
	dock.add_child(control)
	if index >= 0:
		dock.move_child(control, index)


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


var _zone_catalog: RoomCatalog


## Re-reads which zone types are unlocked (locked ones stay in the grid with a padlock and tier).
## Call after research unlocks a zone.
func refresh_zone_buttons() -> void:
	if _dock != null:
		_dock.refresh_zones()


## Builds the floor swatches in the Dig flyout. Call after bind_tools().
func bind_floors(painter: FloorPainter) -> void:
	_dock.bind_floors(painter.catalog())
	_tools.floor_painted.connect(show_status)
	_tools.floor_chosen.connect(_dock.set_selected_floor)
	_dock.set_selected_floor(_tools.floor_id())


func _on_floor_button(floor_id: StringName) -> void:
	if _tools != null:
		_tools.select_floor(floor_id) # also switches to the Floor tool


## Builds the room picker and shows placement feedback: the cost / reason line
## while previewing, and "Placed ..." / "Removed ..." status lines. Call after
## setup() and bind_tools().
func bind_construction(service: ConstructionService) -> void:
	_service = service
	var catalog: RoomCatalog = service.room_catalog()
	_build_zone_grid(catalog)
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
	dock_right(_palette_panel) # beside the zone's info; the left side belongs to the dock and its flyout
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
## The Zones list shows on the Rooms tab, except while the furniture palette is open (it takes its place).
## Height between a control's top edge and whatever is below it (the toolbar, or the bottom-left dock for the left stack).
func _free_height_below(control: Control) -> float:
	var area: Control = find_child("ToolbarArea", true, false)
	if area == null:
		return 9999.0
	var floor_y: float = area.get_global_rect().position.y
	if _dock != null and _left_dock.is_ancestor_of(control):
		floor_y = _dock.dock_panel().get_global_rect().position.y
	return floor_y - control.get_global_rect().position.y - 14.0 - 16.0 - STATUS_RESERVE # gap, the panel frame, the status lines above the toolbar


## Keeps the tall panels above the toolbar: each takes the height that is free and scrolls beyond it.
func _fit_room_scroll() -> void:
	_sync_room_picker()
	if _info_scroll != null:
		var body: float = _info_body.get_combined_minimum_size().y
		var info_room: float = _free_height_below(_info_scroll)
		if _palette_panel != null and _palette_panel.visible:
			info_room = minf(info_room, 70.0) # the furniture list below it gets the rest of the column
		_info_scroll.custom_minimum_size.y = clampf(minf(body, info_room), 40.0, maxf(body, 40.0))
	if _palette_panel != null and _palette_panel.visible:
		_palette_panel.fit_height(_free_height_below(_palette_panel.scroll()))


func _process(_delta: float) -> void:
	_clear_top_bar()
	_fit_room_scroll()
	_clear_dock()


## Keeps the bottom-centre area clear of the dock, and shows its frame only while it has content.
func _clear_dock() -> void:
	if _dock == null or _toolbar_area == null:
		return
	var clear_x: float = _dock.dock_panel().get_global_rect().end.x
	var help_x: float = clear_x
	if _dock.is_flyout_open():
		help_x = maxf(help_x, _dock.flyout_panel().get_global_rect().end.x)
	var help: Control = find_child("HelpButton", true, false) # sits just right of the dock (and its flyout), not under them
	if help != null:
		help.offset_left = help_x + 8.0
		help.offset_right = help_x + 40.0
	_toolbar_area.offset_left = clear_x + 48.0
	var left_bottom: float = 0.0
	for child: Node in _left_dock.get_children():
		if child is Control and (child as Control).is_visible_in_tree():
			left_bottom = maxf(left_bottom, (child as Control).get_global_rect().end.y)
	_dock.top_limit_y = left_bottom + 8.0 if left_bottom > 0.0 else 0.0
	_toolbar_area.offset_right = -12.0
	# Narrow windows: the panel fills the width left of the dock (its rows wrap) instead of centring at full width.
	var wrap_bar: bool = _command_bar != null and _command_bar.visible and get_viewport().get_visible_rect().size.x < 1200.0
	if _command_bar != null:
		_command_bar.set_wrap(wrap_bar)
	_toolbar_panel.size_flags_horizontal = Control.SIZE_FILL if wrap_bar else Control.SIZE_SHRINK_CENTER
	var has_content: bool = (_command_bar != null and _command_bar.visible) or _zone_row.visible or _has_extras()
	_toolbar_panel.visible = has_content and not _dock.is_flyout_open() # a flyout and the context panel never share the row


func _has_extras() -> bool:
	for child: Node in _extras_row.get_children():
		if (child as Control).visible:
			return true
	return false


## Keeps both docks just below the top bar, whatever height its content gives it.
func _clear_top_bar() -> void:
	var bar: Control = _root.get_node_or_null("TopBar") if _root != null else null
	if bar == null:
		return
	var top: float = maxf(TOP_BAR_CLEAR, bar.get_global_rect().end.y + 4.0)
	_left_dock.offset_top = top
	_right_dock.offset_top = top


func _sync_room_picker() -> void:
	var furnishing: bool = (_tools != null and _tools.current_tool() == ToolController.Tool.FURNITURE) or (_palette_panel != null and _palette_panel.is_open())
	var directive: Node = _left_dock.get_node_or_null("DirectivePanel")
	if directive != null:
		# On a short window the dock needs the room the Directive card takes.
		var cramped: bool = get_viewport().get_visible_rect().size.y < 760.0
		directive.set("suppressed", furnishing or cramped)


func _sync_palette() -> void:
	_sync_room_picker()
	_sync_prisoner_screen()
	_sync_zone_buttons()
	if _palette_panel == null or _tools == null:
		return
	var tool: ToolController.Tool = _tools.current_tool()
	if _sel_zone != &"" and (tool == ToolController.Tool.SELECT or tool == ToolController.Tool.FURNITURE or tool == ToolController.Tool.PLACE_ROOM):
		if not _palette_panel.is_open() or _palette_panel.zone_type() != _sel_zone or _palette_panel.room_id() != _sel_room_id:
			open_palette_for(_sel_zone, _sel_room_id)
			if tool == ToolController.Tool.SELECT:
				_dock.close_flyout() # selecting a zone hands the screen to its panels
	elif tool == ToolController.Tool.FURNITURE:
		if not _palette_panel.is_open() or _palette_panel.zone_type() != &"":
			_palette_panel.open_empty()
	else:
		_palette_panel.close()


## Adds a button to the bottom toolbar and returns it (for panels opened from the toolbar).
## `group` is a tab id (build, rooms, defence, crew), `zone` (Resize and Delete zone, shown
## only while a zone is selected) or `extras` (always shown). Call after setup().
func add_toolbar_button(button_name: String, text: String, group: StringName = &"extras", icon: Texture2D = null) -> Button:
	var button := Button.new()
	if icon != null:
		button.icon = icon
		button.expand_icon = false
		button.add_theme_constant_override("icon_max_width", 28)
		button.custom_minimum_size = Vector2(0, 36)
	button.name = button_name
	button.text = text
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	var row: HBoxContainer = _extras_row
	if group == &"zone":
		row = _zone_row
	row.add_child(button)
	style_button(button, false)
	return button


## Opens a window category from the dock (crew, research): main.gd owns the windows.
signal window_requested(id: StringName)


## The tool dock (for tests and wiring).
func dock() -> ToolDock:
	return _dock


## Presses a dock category as its key would.
func activate_category(id: StringName) -> void:
	_dock.activate(id)


## Puts a control (the barrier palette) into a flyout's detail area.
func dock_detail(category: StringName, control: Control) -> void:
	_dock.set_detail(category, control)


## Highlights a window category's dock button while its window is open.
func set_window_active(id: StringName, active: bool) -> void:
	_dock.set_category_active(id, active)


## The framed panel style for pop-up menus.
func panel_style_for_menu() -> StyleBox:
	return _panel_style(UiPalette.NAVY, UiPalette.TEAL)


## Adds a button to the right end of the top bar (Top-down, Menu).
func add_topbar_button(button_name: String, text: String, icon: Texture2D = null) -> Button:
	var button := Button.new()
	button.name = button_name
	button.text = text
	if icon != null:
		button.icon = icon
		button.expand_icon = false
		button.add_theme_constant_override("icon_max_width", 24)
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	_topbar_row.add_child(button)
	style_button(button, false)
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
		if info.worker.shows_recreation:
			lines.append(_text("worker_recreation") % roundi(info.worker.recreation))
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
	_dock.set_active_tool(tool)
	if _furniture_button != null:
		style_button(_furniture_button, tool == ToolController.Tool.FURNITURE)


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
	_dock.set_selected_zone(type_id)


func _on_room_button(type_id: StringName) -> void:
	_tools.select_room_type(type_id)


## Builds the grouped zone icon grid in the Zones flyout.
func _build_zone_grid(catalog: RoomCatalog) -> void:
	var cfg: Dictionary = _texts.get("zone_bar", {})
	var names: Dictionary = cfg.get("short_names", {})
	var stand_in: Dictionary = cfg.get("stand_in_icons", {})
	_zone_catalog = catalog
	_dock.bind_zones(catalog, names, stand_in, func(id: StringName) -> Texture2D: return _zone_icon(id, stand_in))


## The zone's own icon (assets/ui/icons/rooms/<id>.png), else a furniture thumbnail stand-in.
func _zone_icon(id: StringName, stand_in: Dictionary) -> Texture2D:
	var own := "res://assets/ui/icons/rooms/%s.png" % id
	if ResourceLoader.exists(own):
		return load(own) as Texture2D
	var thumb := "res://assets/ui/furniture_thumbs/%s.png" % String(stand_in.get(String(id), ""))
	return load(thumb) as Texture2D if ResourceLoader.exists(thumb) else null


func _on_status_timeout() -> void:
	_status_label.visible = false


func _build_toolbar() -> Control:
	var column := VBoxContainer.new()
	column.name = "ToolbarArea"
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	column.grow_vertical = Control.GROW_DIRECTION_BEGIN
	column.offset_bottom = -12.0
	column.alignment = BoxContainer.ALIGNMENT_END
	_toolbar_area = column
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
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.visible = false
	panel.add_theme_stylebox_override("panel", _panel_style(UiPalette.CHARCOAL, UiPalette.TEAL))
	column.add_child(panel)
	_toolbar_panel = panel
	var body := VBoxContainer.new()
	body.name = "ToolbarBody"
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(body)
	var tools := VBoxContainer.new()
	tools.name = "ToolsView"
	tools.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(tools)
	_tools_view = tools
	var content := HBoxContainer.new()
	content.name = "ToolRow"
	content.add_theme_constant_override("separation", 8)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tools.add_child(content)
	_zone_row = HBoxContainer.new()
	_zone_row.name = "ZoneButtons"
	_zone_row.add_theme_constant_override("separation", 8)
	_zone_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zone_row.visible = false
	content.add_child(_zone_row)
	# The zone context panel: heading, Furniture, Prisoners (Holding Cells), then Resize and Delete (added by main.gd).
	_zone_title = _label("", UiPalette.AMBER)
	_zone_title.name = "ZoneTitle"
	_zone_row.add_child(_zone_title)
	_furniture_button = Button.new()
	_furniture_button.name = "Tool_Furniture"
	_furniture_button.focus_mode = Control.FOCUS_ALL
	_furniture_button.mouse_filter = Control.MOUSE_FILTER_STOP
	_furniture_button.pressed.connect(_on_tool_button.bind(ToolController.Tool.FURNITURE))
	_zone_row.add_child(_furniture_button)
	var key: String = InputSetup.key_text(&"tool_furniture") if InputMap.has_action(&"tool_furniture") else "F"
	_furniture_button.text = "Furniture [%s]" % key
	style_button(_furniture_button, false)
	_prisoners_button = Button.new()
	_prisoners_button.name = "PrisonersButton"
	_prisoners_button.text = "Prisoners"
	_prisoners_button.focus_mode = Control.FOCUS_ALL
	_prisoners_button.mouse_filter = Control.MOUSE_FILTER_STOP
	_prisoners_button.visible = false
	_prisoners_button.pressed.connect(open_prisoner_screen)
	_zone_row.add_child(_prisoners_button)
	style_button(_prisoners_button, false)
	_extras_row = HBoxContainer.new()
	_extras_row.name = "Extras"
	_extras_row.add_theme_constant_override("separation", 8)
	_extras_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(_extras_row)
	return column


## Legacy tab ids (build, rooms, defence, crew) -> dock categories, from ui_dock.json.
func _legacy_map() -> Dictionary:
	var all: Dictionary = DataFile.load_dict(ToolDock.PATH)
	var map: Variant = all.get("legacy_tabs", {})
	return map if map is Dictionary else {}


## Shim for the old tab bar: opens the category's flyout (crew just closes it). Kept so older callers work.
signal tab_changed(tab: StringName)


func show_tab(tab: StringName) -> void:
	var cat := StringName(String(_legacy_map().get(String(tab), String(tab))))
	if _dock.dock_button(cat) == null:
		return
	if cat == &"research" or (cat == &"crew" and _dock.window_open(&"crew")):
		_dock.close_flyout()
		_dock.note_category(cat)
	else:
		_dock.open_flyout(cat)
	_emit_tab(cat)


## The old tab id of the last dock category used (for tests).
func current_tab() -> StringName:
	var cat: String = String(_dock.category())
	var map: Dictionary = _legacy_map()
	for old: String in map:
		if String(map[old]) == cat:
			return StringName(old)
	return StringName(cat)


## True while the Zones flyout is open (for tests).
func room_picker_visible() -> bool:
	return _dock != null and _dock.flyout_id() == &"zones"


func _emit_tab(cat: StringName) -> void:
	var map: Dictionary = _legacy_map()
	for old: String in map:
		if String(map[old]) == String(cat):
			tab_changed.emit(StringName(old))
			return


func _on_category_pressed(id: StringName) -> void:
	if id == &"remove":
		return
	_emit_tab(id)
	if id == &"research" or (id == &"crew" and _dock.window_open(id)):
		window_requested.emit(id) # Crew opens its flyout first; this only closes the window


## Rows for the Crew flyout: role label, count, idle count and names.
func _crew_rows(command: CommandController) -> Array:
	var rows: Array = []
	for entry: Dictionary in command.role_summary():
		var role: StringName = entry["role"]
		var label: String = String(_texts.get("role_%s" % role, String(role).capitalize()))
		rows.append({"role": role, "label": label if int(entry["count"]) == 1 else label + "s",
			"count": entry["count"], "idle": entry["idle"], "idle_names": entry["idle_names"]})
	return rows


## Adds the Defence tab's flag buttons and the unit command bar, and switches the bar to
## unit commands while crew are selected. Call after bind_selection_card() and bind_tools().
func bind_command_bar(mode: CommandMode, command: CommandController) -> void:
	_command_mode = mode
	_command_bar = CommandBar.new()
	_command_bar.setup(_selection_model, command, mode, _texts)
	(_tools_view.get_parent() as Control).add_child(_command_bar)
	if _selection_card != null:
		_selection_card.set_panel_enabled(false)
	mode.refused.connect(func(reason: String) -> void: show_status(_text(reason)))
	mode.changed.connect(_sync_bottom_bar)
	command.selection.changed.connect(_sync_bottom_bar)
	command.selection.changed.connect(func() -> void:
		if not command.selection.is_empty():
			_dock.close_flyout()) # unit commands take the bottom bar; no flyout beside it
	_dock.crew_provider = _crew_rows.bind(command)
	_dock.crew_role_pressed.connect(func(role: StringName) -> void:
		command.select_role(role)
		_dock.close_flyout()) # selecting closes the flyout so the command bar shows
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
	if _zone_title != null:
		_zone_title.text = _info_title.text if _sel_zone != &"" else ""
		_zone_title.visible = _sel_zone != &""
		_prisoners_button.visible = _sel_zone == HOLDING_ZONE and _prisoner_screen != null


func _on_tool_button(tool: ToolController.Tool) -> void:
	if _tools != null:
		_tools.set_tool(tool)


## Frames a toolbar button in every state and reserves its full text width, so a selected
## (amber) button can never be narrower than its label.
func style_button(button: Button, active: bool) -> void:
	for state: String in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, _button_style(active or state == "pressed"))
	var colour: Color = UiPalette.CHARCOAL if active else UiPalette.TEXT
	button.add_theme_color_override("font_color", colour)
	button.add_theme_color_override("font_hover_color", colour)
	button.add_theme_color_override("font_pressed_color", UiPalette.CHARCOAL)
	var focus := StyleBoxFlat.new() # keyboard focus: a bright outline, not colour alone
	focus.draw_center = false
	focus.set_border_width_all(3)
	focus.border_color = UiPalette.TEXT
	button.add_theme_stylebox_override("focus", focus)
	var font: Font = button.get_theme_font("font")
	var size: int = button.get_theme_font_size("font_size")
	var width: float = font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 2.0 * 8.0 + 2.0
	if button.icon != null:
		width += float(button.get_theme_constant("icon_max_width") if button.get_theme_constant("icon_max_width") > 0 else button.icon.get_width()) + 4.0
	button.custom_minimum_size.x = ceilf(width)


func _button_style(active: bool) -> StyleBox:
	return UiChrome.button("gold" if active else "slate", "normal")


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
	_topbar_row = HBoxContainer.new()
	_topbar_row.name = "TopBarButtons"
	_topbar_row.add_theme_constant_override("separation", 6)
	_topbar_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_topbar_row)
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
	_info_scroll = ScrollContainer.new()
	_info_scroll.name = "InfoScroll"
	_info_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_info_scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_info_scroll)
	_info_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info_scroll.add_child(_info_body)
	return panel


func _label(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _panel_style(background: Color, _border: Color) -> StyleBox:
	return UiChrome.panel("dark" if background == UiPalette.CHARCOAL else "slate")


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
	# The screen opens from the zone panel's Prisoners button, not on selection; it closes with the zone.
	if _sel_zone != HOLDING_ZONE:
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

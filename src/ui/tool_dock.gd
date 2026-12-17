class_name ToolDock
extends HBoxContainer
## The fixed bottom-left tool dock and its flyout (menu rework, stage 1). A column of
## icon+label category buttons (Dig, Zones, Defence, Crew, Research) plus Remove. Dig, Zones and
## Defence open a flyout beside the dock, bottom-aligned, that scrolls past its maximum size;
## Crew and Research are window categories: the dock only exposes their buttons and the game
## opens the window. Everything is laid out by containers (the Hud docks this node), nothing is
## hand-placed. Layout, categories, keys and texts come from assets/data/ui_dock.json; icons and
## frames through UiSkin; motion through UiMotion. The dock shows state and emits requests; it
## never changes the game itself.

## A dock or Remove button was pressed (any kind), after the flyout reacted.
signal category_pressed(id: StringName)
## The open flyout changed; &"" when closed.
signal flyout_changed(id: StringName)
## A tool item or Remove was chosen.
signal tool_requested(tool: ToolController.Tool)
## A zone type was chosen in the zone grid.
signal zone_requested(type_id: StringName)
## A floor swatch was chosen.
signal floor_requested(floor_id: StringName)

const PATH := "res://assets/data/ui_dock.json"
## Height kept free above the flyout: top bar and status lines.
const TOP_RESERVE := 140.0
const FLYOUT_BOTTOM_MARGIN := 12.0
## Set by the Hud: the bottom edge of the top-left panels; the flyout never grows above it.
var top_limit_y: float = 0.0
## Crew flyout: rows come from the game (Callable returning Array of {role, label, count, idle, idle_names}).
var crew_provider: Callable = Callable()
var _crew_box: VBoxContainer
var _crew_age: float = 0.0
var _window_active: Dictionary = {} # window category -> its centre window is open
signal crew_role_pressed(role: StringName)
signal crew_window_pressed
const ZONE_BUTTON_WIDTH := 104.0

var _cfg: Dictionary = {}
var _texts: Dictionary = {}
var _categories: Array[Dictionary] = []
var _dock_panel: PanelContainer
var _dock_column: VBoxContainer
var _dock_buttons: Dictionary = {} # category id -> Button
var _remove_button: Button
var _slot: Control # plain Control: its child can slide
var _flyout: PanelContainer
var _title: Label
var _chips: HBoxContainer
var _chip_buttons: Dictionary = {} # group id -> Button
var _scroll: ScrollContainer
var _content: VBoxContainer
var _strip: Label # fixed detail line under the zone grid
var _pages: Dictionary = {} # category id -> VBoxContainer
var _details: Dictionary = {} # category id -> VBoxContainer (detail strip inside the page)
var _item_buttons: Dictionary = {} # ToolController.Tool -> Button
var _item_actions: Dictionary = {} # Button -> key action
var _zone_buttons: Dictionary = {} # zone id -> Button
var _zone_group: Dictionary = {} # zone id -> group id
var _zone_catalog: RoomCatalog
var _zone_names: Dictionary = {}
var _zone_stand_in: Dictionary = {}
var _zone_grid: GridContainer
var _group: StringName = &""
var _selected_zone: StringName = &""
var _floor_buttons: Dictionary = {} # floor id -> Button
var _open_id: StringName = &""
var _category: StringName = &"dig" # last category used (for the legacy tab shim)
var _active_tool: int = -1
var _size_row: Dictionary = {}


## Builds the dock from ui_dock.json. Call once, before docking the node.
func setup() -> void:
	name = "ToolDock"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 8)
	size_flags_vertical = Control.SIZE_SHRINK_END
	_cfg = DataFile.load_dict(PATH)
	var texts: Variant = _cfg.get("texts", {})
	_texts = texts if texts is Dictionary else {}
	for entry: Variant in _cfg.get("categories", []):
		_categories.append(entry as Dictionary)
	var skin: Theme = UiSkin.theme()
	if skin != null:
		theme = skin
	_build_dock()
	_build_flyout()
	get_viewport().size_changed.connect(_apply_sizes)
	_apply_sizes()


# ---------------------------------------------------------------- public API

## Category ids in dock order.
func category_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for cat: Dictionary in _categories:
		out.append(StringName(String(cat["id"])))
	return out


## The dock button of a category ("dig", "zones", "defence", "crew", "research"), or null.
func dock_button(id: StringName) -> Button:
	return _dock_buttons.get(id)


## The Remove button.
func remove_button() -> Button:
	return _remove_button


## The flyout item button of a tool (Wall, Door, Dig, ...), or null.
func item_button(tool: ToolController.Tool) -> Button:
	return _item_buttons.get(tool)


## Zone id -> its button in the zone grid.
func zone_buttons() -> Dictionary:
	return _zone_buttons


## Floor id -> its swatch button.
func floor_buttons() -> Dictionary:
	return _floor_buttons


## Id of the open flyout, &"" when closed.
func flyout_id() -> StringName:
	return _open_id


## True while a flyout is open.
func is_flyout_open() -> bool:
	return _open_id != &""


## The flyout panel (for layout checks), null-safe.
func flyout_panel() -> Control:
	return _flyout


## The dock button column panel.
func dock_panel() -> Control:
	return _dock_panel


## The last category used, whatever the flyout state (legacy tab shim, evidence runs).
func category() -> StringName:
	return _category


## Records a window category (crew, research) as the last one used.
func note_category(id: StringName) -> void:
	_category = id


## Zone group chip currently shown ("work", "living", ...).
func zone_group() -> StringName:
	return _group


## Group chip buttons by group id.
func chip_buttons() -> Dictionary:
	return _chip_buttons


## Text of the detail strip under the zone grid.
func detail_text() -> String:
	return _strip.text


## Presses a category as its key would: a flyout category toggles its flyout, a window category
## presses its button (the game owns the window).
func activate(id: StringName) -> void:
	var button: Button = dock_button(id)
	if button != null and not button.disabled:
		button.pressed.emit()


## Opens the flyout of a category (no-op for window categories). Focus goes to its first enabled item.
func open_flyout(id: StringName) -> void:
	if not _pages.has(id):
		return
	var was_open: StringName = _open_id
	_open_id = id
	_category = id
	for page_id: StringName in _pages:
		(_pages[page_id] as Control).visible = page_id == id
	var cat: Dictionary = _category_of(id)
	_title.text = String(_texts.get(String(cat.get("title", "")), String(cat.get("label", ""))))
	_chips.visible = id == &"zones"
	_strip.visible = id == &"zones"
	_refresh_keys()
	if id == &"zones":
		if _selected_zone != &"" and _zone_group.has(_selected_zone):
			_group = _zone_group[_selected_zone]
		_sync_zone_group()
		_show_zone_detail(&"")
	if id == &"crew":
		refresh_crew()
	_slot.visible = true
	_fit()
	_flyout.mouse_filter = Control.MOUSE_FILTER_STOP
	if was_open == &"":
		_flyout.modulate.a = 0.0
		_flyout.offset_left = -UiMotion.slide_px()
	UiMotion.flyout(_flyout, true)
	_sync_active()
	var first: Control = _first_focusable(id)
	_wire_focus(id, first)
	if first != null and first.is_inside_tree():
		first.grab_focus()
	if was_open != id:
		flyout_changed.emit(id)


## Closes the flyout. Focus returns to its dock button when it was inside the flyout.
func close_flyout() -> void:
	if _open_id == &"":
		return
	var closing: StringName = _open_id
	_open_id = &""
	var focus: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if focus != null and _flyout.is_ancestor_of(focus):
		var button: Button = dock_button(closing)
		if button != null:
			button.grab_focus()
	_flyout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiMotion.flyout(_flyout, false, _on_close_done)
	_sync_active()
	flyout_changed.emit(&"")


## Marks the tool being used: highlights its item, Remove and the category that owns it.
func set_active_tool(tool: int) -> void:
	_active_tool = tool
	_sync_active()


## Marks the zone type being painted in the grid.
func set_selected_zone(type_id: StringName) -> void:
	_selected_zone = type_id
	for id: StringName in _zone_buttons:
		UiSkin.style_button(_zone_buttons[id] as Button, id == type_id, _font(18))
	if _open_id == &"zones":
		_show_zone_detail(&"")


## Marks a floor swatch as chosen.
func set_selected_floor(floor_id: StringName) -> void:
	for id: StringName in _floor_buttons:
		UiSkin.style_button(_floor_buttons[id] as Button, id == floor_id, _font(18))


## Highlights a window category button while its window is open.
func set_category_active(id: StringName, active: bool) -> void:
	_window_active[id] = active
	var button: Button = dock_button(id)
	if button != null:
		UiSkin.style_button(button, active, _font(20))


## Builds the zone grid from the room catalog. `short_names` and `stand_in` come from hud.json "zone_bar".
func bind_zones(catalog: RoomCatalog, short_names: Dictionary, stand_in: Dictionary, icon_for: Callable) -> void:
	_zone_catalog = catalog
	_zone_names = short_names
	_zone_stand_in = stand_in
	var page: VBoxContainer = _pages[&"zones"]
	_zone_grid = GridContainer.new()
	_zone_grid.name = "ZoneGrid"
	_zone_grid.columns = int((_cfg.get("flyout", {}) as Dictionary).get("zone_columns", 3))
	_zone_grid.add_theme_constant_override("h_separation", 6)
	_zone_grid.add_theme_constant_override("v_separation", 6)
	_zone_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(_zone_grid)
	var groups: Array = _cfg.get("zone_groups", [])
	var default_group: String = String(_cfg.get("default_group", "work"))
	for g: Variant in groups:
		for zid: Variant in (g as Dictionary).get("zones", []):
			_zone_group[StringName(String(zid))] = StringName(String((g as Dictionary)["id"]))
	var used: Dictionary = {}
	for id: StringName in catalog.type_ids():
		if not _zone_group.has(id):
			_zone_group[id] = StringName(default_group)
		used[_zone_group[id]] = true
		var button := Button.new()
		button.name = "Room_%s" % id
		button.focus_mode = Control.FOCUS_ALL
		button.mouse_filter = Control.MOUSE_FILTER_STOP
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.expand_icon = false
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size = Vector2(ZONE_BUTTON_WIDTH, 92.0)
		button.set_meta("icon", icon_for.call(id))
		button.mouse_entered.connect(_show_zone_detail.bind(id))
		button.focus_entered.connect(_show_zone_detail.bind(id))
		button.mouse_exited.connect(_show_zone_detail.bind(&""))
		button.focus_exited.connect(_show_zone_detail.bind(&""))
		button.pressed.connect(_on_zone_pressed.bind(id))
		UiMotion.bind_button(button)
		_zone_grid.add_child(button)
		_zone_buttons[id] = button
	for g: Variant in groups:
		var gid := StringName(String((g as Dictionary)["id"]))
		if not used.has(gid):
			continue
		var chip := Button.new()
		chip.name = "Chip_%s" % gid
		chip.text = String(_texts.get("group_%s" % gid, String(gid).capitalize()))
		chip.focus_mode = Control.FOCUS_ALL
		chip.mouse_filter = Control.MOUSE_FILTER_STOP
		chip.toggle_mode = true
		chip.pressed.connect(select_group.bind(gid))
		chip.focus_entered.connect(select_group.bind(gid))
		UiMotion.bind_button(chip)
		_chips.add_child(chip)
		_chip_buttons[gid] = chip
	if _group == &"" and not _chip_buttons.is_empty():
		_group = _chip_buttons.keys()[0]
	refresh_zones()


## Re-reads locked / unlocked state of every zone button (call after research unlocks one).
func refresh_zones() -> void:
	if _zone_catalog == null:
		return
	for id: StringName in _zone_buttons:
		var button := _zone_buttons[id] as Button
		var unlocked: bool = _zone_catalog.is_unlocked(id)
		var short: String = String(_zone_names.get(String(id), _zone_catalog.display_name(id)))
		button.disabled = not unlocked
		if unlocked:
			button.text = short
			button.icon = button.get_meta("icon") as Texture2D
			button.tooltip_text = _zone_catalog.display_name(id)
		else:
			var tier: int = _zone_catalog.tier_of(id)
			button.text = "%s\n%s" % [short, (String(_texts.get("zone_tier", "Tier %d")) % tier) if tier > 0 else "Locked"]
			button.icon = UiSkin.icon("lock")
			button.tooltip_text = (String(_texts.get("zone_locked_tip", "Unlocks at tier %d")) % tier) if tier > 0 else "Locked"
		UiSkin.style_button(button, id == _selected_zone, _font(18))
	_sync_zone_group()


## Shows one zone group in the grid (Work, Living, Store, Prison).
func select_group(group: StringName) -> void:
	if not _chip_buttons.has(group):
		return
	_group = group
	_sync_zone_group()
	_fit()


## Builds the floor swatches in the Dig flyout. `tint_of` draws a swatch colour for a floor id.
func bind_floors(catalog: FloorCatalog) -> void:
	var holder: VBoxContainer = _details[&"dig"]
	var head := Label.new()
	head.text = String(_texts.get("floors_header", "Floor"))
	head.add_theme_color_override("font_color", UiPalette.AMBER)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(head)
	for id: StringName in catalog.ids():
		var price: String = String(_texts.get("floor_price", "%dc/tile")) % catalog.coin_per_tile(id)
		if catalog.supplies_per_tile(id) > 0.0:
			price = String(_texts.get("floor_price_supplies", "%dc + %s Supp/tile")) % [catalog.coin_per_tile(id), str(catalog.supplies_per_tile(id))]
		var button := Button.new()
		button.name = "Floor_%s" % id
		button.text = "%s\n%s" % [catalog.display_name(id), price] # two lines keep the flyout narrow
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.focus_mode = Control.FOCUS_ALL
		button.mouse_filter = Control.MOUSE_FILTER_STOP
		button.expand_icon = false
		button.icon = UiSkin.icon("floor_%s" % id) if UiSkin.icon("floor_%s" % id) != null else UiSkin.swatch(catalog.tint(id))
		button.pressed.connect(func() -> void: floor_requested.emit(id))
		UiMotion.bind_button(button)
		holder.add_child(button)
		_floor_buttons[id] = button
		UiSkin.style_button(button, false, _font(18))


## True when pressing the category should toggle its centre window rather than open its flyout.
func window_open(id: StringName) -> bool:
	return bool(_window_active.get(id, false))


## Rebuilds the Crew flyout's role rows from crew_provider (role, count, idle, why idle).
func refresh_crew() -> void:
	_crew_age = 0.0
	if _crew_box == null:
		return
	var focus: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var refocus: String = focus.name if focus != null and _crew_box.is_ancestor_of(focus) else ""
	for child: Node in _crew_box.get_children():
		_crew_box.remove_child(child)
		child.queue_free()
	var rows: Array = crew_provider.call() if crew_provider.is_valid() else []
	if rows.is_empty():
		var none := Label.new()
		none.text = String(_texts.get("crew_none", "No crew yet."))
		none.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_crew_box.add_child(none)
		return
	var idle_lines: PackedStringArray = []
	for row: Variant in rows:
		var r := row as Dictionary
		var count: int = int(r["count"])
		var idle: int = int(r["idle"])
		var text: String = String(_texts.get("crew_row", "%s  %d")) % [r["label"], count]
		if idle > 0: # words, not only colour
			text = String(_texts.get("crew_row_idle", "%s  %d   idle %d")) % [r["label"], count, idle]
			idle_lines.append(", ".join(PackedStringArray(r["idle_names"])))
		var button := _new_button("CrewRole_%s" % r["role"], text, null)
		button.pressed.connect(func() -> void: crew_role_pressed.emit(StringName(String(r["role"]))))
		_crew_box.add_child(button)
		UiSkin.style_button(button, false, _font(20))
		if button.name == refocus:
			button.grab_focus()
	if not idle_lines.is_empty():
		var why := Label.new()
		why.text = String(_texts.get("crew_idle_line", "Idle: %s")) % ", ".join(idle_lines)
		why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		why.custom_minimum_size = Vector2(ZONE_BUTTON_WIDTH * 3.0, 0.0)
		why.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_crew_box.add_child(why)


## Puts a control (the barrier palette) into a category's detail strip.
func set_detail(id: StringName, control: Control) -> void:
	if not _details.has(id):
		return
	if control.get_parent() != null:
		control.get_parent().remove_child(control)
	(_details[id] as VBoxContainer).add_child(control)


# ---------------------------------------------------------------- building

func _build_dock() -> void:
	_dock_panel = PanelContainer.new()
	_dock_panel.name = "DockPanel"
	_dock_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_dock_panel.size_flags_vertical = Control.SIZE_SHRINK_END
	_dock_panel.add_theme_stylebox_override("panel", UiSkin.panel("dark"))
	add_child(_dock_panel)
	_dock_column = VBoxContainer.new()
	_dock_column.name = "DockColumn"
	_dock_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dock_column.add_theme_constant_override("separation", 4)
	_dock_panel.add_child(_dock_column)
	for cat: Dictionary in _categories:
		var id := StringName(String(cat["id"]))
		var button := _new_button("Dock_%s" % id, String(cat["label"]), UiSkin.icon(String(cat.get("icon", "")), String(cat.get("fallback_icon", ""))))
		button.set_meta("key_action", String(cat.get("key_action", "")))
		button.pressed.connect(_on_dock_pressed.bind(id))
		_dock_column.add_child(button)
		_dock_buttons[id] = button
	var rule := HSeparator.new()
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dock_column.add_child(rule)
	var remove: Dictionary = _cfg.get("remove", {})
	_remove_button = _new_button("Tool_Remove", String(remove.get("label", "Remove")), UiSkin.icon(String(remove.get("icon", "")), String(remove.get("icon", ""))))
	_remove_button.set_meta("key_action", String(remove.get("key_action", "")))
	_remove_button.pressed.connect(_on_remove_pressed)
	_dock_column.add_child(_remove_button)
	_refresh_keys()


func _build_flyout() -> void:
	_slot = Control.new()
	_slot.name = "FlyoutSlot"
	_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slot.size_flags_vertical = Control.SIZE_SHRINK_END
	_slot.visible = false
	add_child(_slot)
	_flyout = PanelContainer.new()
	_flyout.name = "Flyout"
	_flyout.mouse_filter = Control.MOUSE_FILTER_STOP
	_flyout.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flyout.add_theme_stylebox_override("panel", UiSkin.panel("slate"))
	_slot.add_child(_flyout)
	var body := VBoxContainer.new()
	body.name = "FlyoutBody"
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_theme_constant_override("separation", 6)
	var inset := MarginContainer.new() # keeps the title and the last row off the ornate frame
	inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right", "top", "bottom"]:
		inset.add_theme_constant_override("margin_" + side, 8)
	_flyout.add_child(inset)
	inset.add_child(body)
	_title = Label.new()
	_title.name = "FlyoutTitle"
	_title.add_theme_color_override("font_color", UiPalette.AMBER)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_title)
	_chips = HBoxContainer.new()
	_chips.name = "GroupChips"
	_chips.add_theme_constant_override("separation", 4)
	_chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_chips)
	_scroll = ScrollContainer.new()
	_scroll.name = "FlyoutScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	body.add_child(_scroll)
	_content = VBoxContainer.new()
	_content.name = "FlyoutContent"
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_content)
	_strip = Label.new()
	_strip.name = "DetailStrip"
	_strip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_strip.custom_minimum_size = Vector2(ZONE_BUTTON_WIDTH * 3.0, 0.0)
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strip.visible = false
	body.add_child(_strip)
	for cat: Dictionary in _categories:
		if String(cat.get("kind", "")) != "flyout":
			continue
		var id := StringName(String(cat["id"]))
		var page := VBoxContainer.new()
		page.name = "Page_%s" % id
		page.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.add_theme_constant_override("separation", 6)
		page.visible = false
		_content.add_child(page)
		_pages[id] = page
		for item: Variant in cat.get("items", []):
			var def := item as Dictionary
			var tool: int = int(ToolController.Tool.get(String(def["tool"]), -1))
			var button := _new_button("Tool_%s" % String(def["label"]), String(def["label"]), UiSkin.icon(String(def.get("icon", "")), String(def.get("icon", ""))))
			button.set_meta("key_action", String(def.get("key_action", "")))
			button.set_meta("base_text", String(def["label"]))
			button.pressed.connect(_on_item_pressed.bind(tool, id))
			page.add_child(button)
			_item_buttons[tool] = button
		if bool(cat.get("crew", false)):
			var hire := _new_button("Crew_HireJobs", String(_texts.get("crew_hire", "Hire & Jobs")), null)
			hire.pressed.connect(func() -> void:
				close_flyout()
				crew_window_pressed.emit())
			page.add_child(hire)
			_crew_box = VBoxContainer.new()
			_crew_box.name = "CrewRoles"
			_crew_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_crew_box.add_theme_constant_override("separation", 4)
			page.add_child(_crew_box)
		var detail := VBoxContainer.new()
		detail.name = "Detail_%s" % id
		detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
		detail.add_theme_constant_override("separation", 4)
		page.add_child(detail)
		_details[id] = detail


func _new_button(button_name: String, text: String, icon: Texture2D) -> Button:
	var button := Button.new()
	button.name = button_name
	button.text = text
	button.icon = icon
	button.expand_icon = false
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	UiMotion.bind_button(button)
	return button


# ---------------------------------------------------------------- sizing

func _apply_sizes() -> void:
	var width: float = get_viewport_rect().size.x if is_inside_tree() else 1280.0
	for row: Variant in _cfg.get("sizes", []):
		if width >= float((row as Dictionary).get("min_width", 0.0)):
			_size_row = row as Dictionary
			break
	var height: float = float(_size_row.get("button_height", 56.0))
	var button_width: float = float(_size_row.get("button_width", 150.0))
	var icon: int = int(_size_row.get("icon", 32))
	var buttons: Array[Button] = []
	for id: StringName in _dock_buttons:
		buttons.append(_dock_buttons[id])
	buttons.append(_remove_button)
	for button: Button in buttons:
		button.custom_minimum_size = Vector2(button_width, 44.0 if button == _remove_button else height) # Remove is a small, rarely used button
		button.add_theme_constant_override("icon_max_width", icon)
		UiSkin.style_button(button, false, _font(int(_size_row.get("font", 18))))
	for tool: int in _item_buttons:
		var item := _item_buttons[tool] as Button
		item.custom_minimum_size = Vector2(0.0, height)
		item.add_theme_constant_override("icon_max_width", icon)
		UiSkin.style_button(item, false, _font(20))
	for id: StringName in _zone_buttons:
		(_zone_buttons[id] as Button).add_theme_constant_override("icon_max_width", icon)
	_sync_active()
	if is_flyout_open():
		_fit()


func _font(px: int) -> int:
	return roundi(float(px) * GameSettings.ui_scale)


## Sizes the flyout: at most max_width x max_height (and what fits under the top bar), scrolling beyond.
func _fit() -> void:
	if not _slot.visible and _open_id == &"":
		return
	var limits: Dictionary = _cfg.get("flyout", {})
	var view: Vector2 = get_viewport_rect().size
	var max_h: float = minf(float(limits.get("max_height", 420.0)), view.y - TOP_RESERVE)
	if top_limit_y > 0.0:
		max_h = minf(max_h, view.y - FLYOUT_BOTTOM_MARGIN - top_limit_y) # stay under the top-left panels
	var max_w: float = minf(float(limits.get("max_width", 400.0)), view.x - _dock_panel.get_combined_minimum_size().x - 60.0)
	_flyout.custom_minimum_size.x = 0.0
	_scroll.custom_minimum_size.y = 0.0
	var natural: Vector2 = _flyout.get_combined_minimum_size()
	var chrome: float = natural.y - _scroll.get_combined_minimum_size().y
	var content: float = _content.get_combined_minimum_size().y
	_scroll.custom_minimum_size.y = clampf(content, 60.0, maxf(max_h - chrome, 60.0))
	var width: float = clampf(natural.x, 240.0, maxf(max_w, 240.0))
	_flyout.custom_minimum_size.x = width
	_slot.custom_minimum_size = Vector2(width, _flyout.get_combined_minimum_size().y)


func _process(delta: float) -> void:
	if _open_id != &"":
		_fit()
		if _open_id == &"crew":
			_crew_age += delta
			if _crew_age > 0.5:
				refresh_crew()


# ---------------------------------------------------------------- behaviour

func _on_dock_pressed(id: StringName) -> void:
	var cat: Dictionary = _category_of(id)
	if bool(cat.get("crew", false)) and bool(_window_active.get(id, false)):
		close_flyout() # the Crew window is open: the dock button closes it (hud toggles the window)
	elif String(cat.get("kind", "")) == "flyout":
		if _open_id == id:
			close_flyout()
		else:
			open_flyout(id)
	else:
		_category = id
		close_flyout()
	category_pressed.emit(id)


func _on_remove_pressed() -> void:
	close_flyout()
	tool_requested.emit(ToolController.Tool.REMOVE)
	category_pressed.emit(&"remove")


func _on_item_pressed(tool: int, id: StringName) -> void:
	tool_requested.emit(tool as ToolController.Tool)
	if bool(_category_of(id).get("close_on_pick", false)):
		close_flyout()


func _on_zone_pressed(id: StringName) -> void:
	zone_requested.emit(id)
	if bool(_category_of(&"zones").get("close_on_pick", false)):
		close_flyout()


func _on_close_done() -> void:
	if _open_id == &"":
		_slot.visible = false
		_slot.custom_minimum_size = Vector2.ZERO


func _category_of(id: StringName) -> Dictionary:
	for cat: Dictionary in _categories:
		if StringName(String(cat["id"])) == id:
			return cat
	return {}


func _sync_zone_group() -> void:
	if _zone_catalog == null:
		return
	for id: StringName in _zone_buttons:
		(_zone_buttons[id] as Control).visible = _zone_group.get(id, &"") == _group
	for gid: StringName in _chip_buttons:
		var chip := _chip_buttons[gid] as Button
		chip.button_pressed = gid == _group
		UiSkin.style_button(chip, gid == _group, _font(18))


func _show_zone_detail(id: StringName) -> void:
	if _zone_catalog == null or _strip == null:
		return
	var shown: StringName = id if id != &"" else _selected_zone
	if shown == &"":
		_strip.text = String(_texts.get("zone_hint", ""))
		return
	var name_text: String = _zone_catalog.display_name(shown)
	if not _zone_catalog.is_unlocked(shown):
		var tier: int = _zone_catalog.tier_of(shown)
		_strip.text = (String(_texts.get("zone_locked_detail", "%s: unlocks at tier %d")) % [name_text, tier]) if tier > 0 else (String(_texts.get("zone_locked_unknown", "%s: locked")) % name_text)
		return
	var size: Vector2i = _zone_catalog.min_size(shown)
	if _zone_catalog.supplies_per_tile(shown) > 0:
		_strip.text = String(_texts.get("zone_detail_supplies", "%s: min %dx%d, %d coin + %d Supplies per tile")) % [name_text, size.x, size.y, _zone_catalog.cost_per_tile(shown), _zone_catalog.supplies_per_tile(shown)]
	else:
		_strip.text = String(_texts.get("zone_detail", "%s: min %dx%d, %d coin per tile")) % [name_text, size.x, size.y, _zone_catalog.cost_per_tile(shown)]


func _refresh_keys() -> void:
	for id: StringName in _dock_buttons:
		var button := _dock_buttons[id] as Button
		button.tooltip_text = _tip(button.text, String(button.get_meta("key_action", "")))
	_remove_button.tooltip_text = _tip(_remove_button.text, String(_remove_button.get_meta("key_action", "")))
	_remove_button.text = "%s [%s]" % [String(_cfg.get("remove", {}).get("label", "Remove")), _key(String(_remove_button.get_meta("key_action", "")))]
	for tool: int in _item_buttons:
		var item := _item_buttons[tool] as Button
		var key: String = _key(String(item.get_meta("key_action", "")))
		item.text = "%s [%s]" % [String(item.get_meta("base_text", item.text)), key]


func _tip(label: String, action: String) -> String:
	var key: String = _key(action)
	return label if key == "" else "%s (%s)" % [label, key]


func _key(action: String) -> String:
	if action == "" or not InputMap.has_action(action):
		return ""
	return InputSetup.key_text(StringName(action))


## Highlights the open category, the tool's item and Remove (state, not colour alone: gold frame + dark text).
func _sync_active() -> void:
	var font: int = _font(int(_size_row.get("font", 18)))
	for id: StringName in _dock_buttons:
		var cat: Dictionary = _category_of(id)
		if String(cat.get("kind", "")) != "flyout":
			continue
		var owns_tool: bool = false
		for item: Variant in cat.get("items", []):
			if int(ToolController.Tool.get(String((item as Dictionary)["tool"]), -2)) == _active_tool:
				owns_tool = true
		if id == &"zones" and _active_tool == ToolController.Tool.PLACE_ROOM:
			owns_tool = true
		UiSkin.style_button(_dock_buttons[id] as Button, _open_id == id or owns_tool, font)
	UiSkin.style_button(_remove_button, _active_tool == ToolController.Tool.REMOVE, font)
	for tool: int in _item_buttons:
		UiSkin.style_button(_item_buttons[tool] as Button, tool == _active_tool, _font(20))


func _first_focusable(id: StringName) -> Control:
	if id == &"zones":
		var selected: Button = _zone_buttons.get(_selected_zone)
		if selected != null and selected.visible and not selected.disabled:
			return selected
	var page: Control = _pages.get(id)
	if page == null:
		return null
	for node: Node in page.find_children("*", "Button", true, false):
		var button := node as Button
		if button.is_visible_in_tree() and not button.disabled and button.focus_mode == Control.FOCUS_ALL:
			return button
	if id == &"zones" and _chip_buttons.has(_group):
		return _chip_buttons[_group]
	return null


## Focus order dock -> flyout: Right from the category goes to the first item, Left from any item comes back.
func _wire_focus(id: StringName, first: Control) -> void:
	var owner_button: Button = dock_button(id)
	for key: StringName in _dock_buttons:
		(_dock_buttons[key] as Button).focus_neighbor_right = NodePath()
	if owner_button != null and first != null:
		owner_button.focus_neighbor_right = owner_button.get_path_to(first)
		for node: Node in _flyout.find_children("*", "Button", true, false):
			(node as Button).focus_neighbor_left = (node as Button).get_path_to(owner_button)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
		var pad := event as InputEventJoypadButton
		if pad.button_index == JOY_BUTTON_LEFT_SHOULDER:
			_cycle_category(-1)
			get_viewport().set_input_as_handled()
		elif pad.button_index == JOY_BUTTON_RIGHT_SHOULDER:
			_cycle_category(1)
			get_viewport().set_input_as_handled()
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and _open_id == &"zones":
		var key := event as InputEventKey
		if key.keycode == KEY_PAGEUP:
			_cycle_group(-1)
			get_viewport().set_input_as_handled()
		elif key.keycode == KEY_PAGEDOWN:
			_cycle_group(1)
			get_viewport().set_input_as_handled()


func _cycle_group(step: int) -> void:
	var ids: Array = _chip_buttons.keys()
	if ids.is_empty():
		return
	select_group(ids[posmod(ids.find(_group) + step, ids.size())])
	var first: Control = _first_focusable(&"zones")
	if first != null:
		first.grab_focus()


func _cycle_category(step: int) -> void:
	var ids: Array[StringName] = []
	for id: StringName in category_ids():
		if _pages.has(id):
			ids.append(id)
	if ids.is_empty():
		return
	var at: int = ids.find(_open_id if _open_id != &"" else _category)
	var next: StringName = ids[posmod(at + step, ids.size())]
	open_flyout(next)
	category_pressed.emit(next)

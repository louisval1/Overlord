class_name Hud
extends CanvasLayer
## Milestone 1 HUD: top resource bar (stub values from assets/data/hud.json),
## a selection info panel on the right and a controls hint.

var _info_title: Label
var _info_body: Label
var _wallet: Wallet
var _resource_labels: Dictionary = {}
var _tools: ToolController
var _tool_buttons: Dictionary = {}
var _status_label: Label
var _status_timer: Timer
var _status_seconds: float = 0.0

## Toolbar layout: tool, button text, shortcut hint, enabled yet.
const TOOLBAR: Array = [
	[ToolController.Tool.SELECT, "Select", "1", true],
	[ToolController.Tool.DIG, "Dig", "2", true],
	[ToolController.Tool.PLACE_ROOM, "Place room", "", false],
	[ToolController.Tool.REMOVE, "Remove", "", false],
]


## Builds the HUD from stub values.
func setup(values: Dictionary) -> void:
	var root := Control.new()
	root.name = "Root"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.add_child(_build_top_bar(values))
	root.add_child(_build_info_panel())
	root.add_child(_build_hint())
	root.add_child(_build_toolbar())
	_status_timer = Timer.new()
	_status_timer.one_shot = true
	_status_timer.timeout.connect(_on_status_timeout)
	add_child(_status_timer)
	clear_selection()


## Shows the funds of a wallet and keeps them current via funds_changed.
## Call after setup().
func bind_wallet(wallet: Wallet) -> void:
	if _wallet != null and _wallet.funds_changed.is_connected(_on_funds_changed):
		_wallet.funds_changed.disconnect(_on_funds_changed)
	_wallet = wallet
	_wallet.funds_changed.connect(_on_funds_changed)
	_on_funds_changed(_wallet.funds)


## Connects the toolbar to a tool controller: buttons switch the tool, the
## active tool is highlighted, and "Dug N tiles" shows after a dig for
## status_seconds. Call after setup().
func bind_tools(tools: ToolController, status_seconds: float) -> void:
	_tools = tools
	_status_seconds = status_seconds
	_tools.tool_changed.connect(_on_tool_changed)
	_tools.dug.connect(_on_dug)
	_on_tool_changed(_tools.current_tool())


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
	var lines: PackedStringArray = [
		"Position: %d, %d" % [info.cell.x, info.cell.y],
		"Walkable: %s" % ("no" if info.solid else "yes"),
		"Diggable: %s" % ("yes" if info.diggable else "no"),
	]
	_info_body.text = "\n".join(lines)


## Resets the info panel to its empty state.
func clear_selection() -> void:
	_info_title.text = "Nothing selected"
	_info_body.text = "Click a tile to inspect it."


func _on_tool_changed(tool: ToolController.Tool) -> void:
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
	var panel := PanelContainer.new()
	panel.name = "Toolbar"
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", _panel_style(UiPalette.CHARCOAL, UiPalette.TEAL))
	column.add_child(panel)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	panel.add_child(row)
	for entry: Array in TOOLBAR:
		var id: ToolController.Tool = entry[0]
		var button := Button.new()
		button.name = "Tool_%s" % entry[1]
		button.text = ("%s [%s]" % [entry[1], entry[2]]) if entry[2] != "" else String(entry[1])
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_filter = Control.MOUSE_FILTER_STOP
		button.disabled = not bool(entry[3])
		if button.disabled:
			button.tooltip_text = "Coming soon"
		else:
			button.pressed.connect(_on_tool_button.bind(id))
		_tool_buttons[id] = button
		row.add_child(button)
	return column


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
		(_resource_labels["funds"] as Label).text = "Funds  %d" % funds


func _build_top_bar(values: Dictionary) -> Control:
	var bar := PanelContainer.new()
	bar.name = "TopBar"
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	bar.add_theme_stylebox_override("panel", _panel_style(UiPalette.CHARCOAL, UiPalette.TEAL))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	bar.add_child(row)
	var entries: Array = [
		["funds", "Funds", "0"],
		["power", "Power", "%d / %d" % [int(values.get("start_power_used", 0)), int(values.get("start_power_capacity", 0))]],
		["supplies", "Supplies", "%d" % int(values.get("start_supplies", 0))],
		["intel", "Intel", "%d" % int(values.get("start_intel", 0))],
		["heat", "Heat", "%d%%" % int(values.get("start_heat", 0))],
	]
	for entry: Array in entries:
		var label := _label("%s  %s" % [entry[1], entry[2]], UiPalette.TEXT)
		_resource_labels[entry[0]] = label
		row.add_child(label)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	row.add_child(_label(String(values.get("start_clock", "")), UiPalette.AMBER))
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
	_info_body = _label("", UiPalette.TEXT)
	column.add_child(_info_body)
	return panel


func _build_hint() -> Control:
	var hint := _label("WASD / edge / middle-drag: pan    Wheel: zoom    Q / E: rotate    1/2: tools    Click / drag: use tool    Esc / right-click: cancel", UiPalette.TEXT_DIM)
	hint.name = "ControlsHint"
	hint.set_anchors_preset(Control.PRESET_TOP_LEFT)
	hint.offset_left = 12.0
	hint.offset_top = 50.0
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

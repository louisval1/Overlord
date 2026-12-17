class_name BarrierPalette
extends PanelContainer
## Barrier palette (M45-S03c): while the Wall or Door tool is active it lists every tier as a
## button with its numbers in plain words, and names the weakest piece on the cheapest
## intruder route. Clicking a tier selects it on the tool. Shows data only.

const WEAKEST_TEMPLATE := "Weakest link: the %s %s, about %d s to get through."

var _tools: ToolController
var _catalog: BarrierCatalog
var _route_source: Callable
var _names: Dictionary = {}
var _title: Label
var _rows: VBoxContainer
var _weakest: Label
var _detail: Label


## `route_source` returns {found, barriers: Array} like IntruderRoute.plan, or {}.
var _scroll: ScrollContainer
var _column: VBoxContainer


var _embedded: bool = false


## Makes the palette a plain block inside the Defence flyout (the flyout scrolls, not the palette).
func embed() -> void:
	_embedded = true
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	offset_left = 0.0
	offset_right = 0.0
	offset_top = 0.0
	custom_minimum_size = Vector2.ZERO
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _scroll != null:
		_scroll.custom_minimum_size.y = 0.0
		_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL


func _process(_delta: float) -> void:
	if _embedded:
		if _scroll != null and visible:
			_scroll.custom_minimum_size.y = _column.get_combined_minimum_size().y
		return
	if not visible or _scroll == null:
		return
	var area: Control = get_tree().root.find_child("ToolbarArea", true, false)
	var content: float = _column.get_combined_minimum_size().y
	if area == null:
		_scroll.custom_minimum_size.y = content
		return
	var free: float = area.get_global_rect().position.y - _scroll.get_global_rect().position.y - 14.0 - 16.0 - 44.0
	_scroll.custom_minimum_size.y = clampf(minf(content, free), 60.0, maxf(content, 60.0))


func setup(tools: ToolController, catalog: BarrierCatalog, resolver: BreachResolver, registry: BarrierRegistry,
		route_source: Callable, style: StyleBox, names: Dictionary = {}) -> void:
	_tools = tools
	_catalog = catalog
	_route_source = route_source
	_names = names
	name = "BarrierPalette"
	set_meta("resolver", resolver)
	set_meta("registry", registry)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_right = -12.0
	offset_top = 140.0 # below the info panel
	custom_minimum_size = Vector2(320, 0)
	add_theme_stylebox_override("panel", style)
	_scroll = ScrollContainer.new() # keeps the palette above the toolbar on small windows
	_scroll.name = "Scroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(column)
	_column = column
	_title = Label.new()
	_title.add_theme_color_override("font_color", UiPalette.AMBER)
	_title.add_theme_font_size_override("font_size", 18)
	column.add_child(_title)
	_rows = VBoxContainer.new()
	_rows.name = "Rows"
	column.add_child(_rows)
	_detail = Label.new()
	_detail.name = "Detail"
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_detail)
	_weakest = Label.new()
	_weakest.name = "Weakest"
	_weakest.add_theme_color_override("font_color", UiPalette.TEXT_DIM)
	_weakest.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_weakest)
	visible = false
	_tools.tool_changed.connect(func(_t: ToolController.Tool) -> void: refresh())
	_tools.barrier_tier_changed.connect(func(_k: StringName, _t: StringName) -> void: refresh())
	registry.edge_changed.connect(func(_a: Vector2i, _b: Vector2i) -> void: refresh())


## Rebuilds the panel for the active tool; hides it when no barrier tool is active.
func refresh() -> void:
	var kind: StringName = _tools.barrier_kind()
	visible = kind != &""
	if not visible:
		return
	_title.text = "Walls" if kind == &"wall" else "Doors"
	for child: Node in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	var current: StringName = _tools.tier()
	for tier: StringName in _tools.barrier_tier_ids():
		var b := Button.new()
		b.name = "Tier_%s" % tier
		b.text = String(_names.get(String(tier), String(tier).replace("_", " ").capitalize()))
		b.toggle_mode = true
		b.button_pressed = tier == current
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var index: int = _tools.barrier_tier_ids().find(tier)
		b.pressed.connect(func() -> void: _tools.set_tier_index(index))
		_rows.add_child(b)
	_detail.text = "\n".join(BarrierPaletteText.lines(_catalog, kind, current))
	_weakest.text = _weakest_text()


## The weakest-link line for the current route, "" when there is none.
func _weakest_text() -> String:
	if not _route_source.is_valid():
		return ""
	var route: Dictionary = _route_source.call()
	if not bool(route.get("found", false)):
		return ""
	var link: Dictionary = WeakestLink.of_route(route.get("barriers", []), get_meta("registry"), get_meta("resolver"), &"burglar")
	return WeakestLink.warning_text(link, _names, WEAKEST_TEMPLATE)


func weakest_text() -> String:
	return _weakest.text

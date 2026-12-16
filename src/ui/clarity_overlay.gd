class_name ClarityOverlay
extends Control
## First-minute clarity (design review, 2026-12-16): a PAUSED banner with a screen tint, a
## first-three-steps checklist that ends when the steps are done, and a "?" help panel
## (controls plus the status-bubble legend) that replaces the old grey hotkey line.
## Shows data only: step tests are Callables from main, the controls text and the bubble legend
## come from hud.json.

const STEP_REFRESH_SECONDS := 0.25

var _clock: SimClock
var _banner: Control
var _steps_panel: PanelContainer
var _header: HBoxContainer # the ? button and the First steps list, docked top-left by the HUD
var _steps_done: bool = false
## Optional Callable() -> bool: true while a big panel is open on the left, so the checklist steps aside.
var covered_by: Callable
var _step_labels: Array[Label] = []
var _step_tests: Array[Callable] = []
var _step_texts: Array[String] = []
var _help: PanelContainer
var _help_button: Button
var _since_refresh: float = 0.0


## `values` is hud.json. `step_tests` are Callables returning bool, one per entry of
## values.first_steps (same order).
func setup(values: Dictionary, clock: SimClock, step_tests: Array[Callable]) -> void:
	name = "ClarityOverlay"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clock = clock
	_step_tests = step_tests
	var texts: Dictionary = values.get("texts", {})
	_header = HBoxContainer.new()
	_header.name = "Header"
	_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header.add_theme_constant_override("separation", 8)
	add_child(_header)
	_build_banner(String(texts.get("paused_banner", "PAUSED  (Space to resume)")))
	_build_steps(values.get("first_steps", []), String(texts.get("first_steps_title", "First steps")))
	_build_help(texts, values.get("status_icons", {}).get("states", {}), values.get("legend", {}))
	_clock.speed_changed.connect(func(_s: int) -> void: _sync_banner())
	_sync_banner()
	refresh_steps()


## Toggles the help panel.
func toggle_help() -> void:
	_help.visible = not _help.visible


func help_visible() -> bool:
	return _help.visible


func banner_visible() -> bool:
	return _banner.visible


func steps_visible() -> bool:
	return _steps_panel.visible


## Number of checklist steps done right now.
func steps_done() -> int:
	var n: int = 0
	for test: Callable in _step_tests:
		if bool(test.call()):
			n += 1
	return n


## Re-reads the step tests; the panel hides itself once every step is done.
func refresh_steps() -> void:
	var done: int = 0
	for i: int in _step_labels.size():
		var ok: bool = i < _step_tests.size() and bool(_step_tests[i].call())
		_step_labels[i].text = ("[x] " if ok else "[ ] ") + _step_texts[i]
		_step_labels[i].add_theme_color_override("font_color", UiPalette.TEAL if ok else UiPalette.TEXT)
		done += 1 if ok else 0
	_steps_done = done >= _step_labels.size()
	_sync_steps()


func _sync_steps() -> void:
	var covered: bool = covered_by.is_valid() and bool(covered_by.call())
	_steps_panel.visible = not _steps_done and not covered


func _process(delta: float) -> void:
	_sync_steps()
	if _steps_done:
		return
	_since_refresh += delta
	if _since_refresh >= STEP_REFRESH_SECONDS:
		_since_refresh = 0.0
		refresh_steps()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"help_toggle"):
		toggle_help()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"cancel") and _help.visible:
		_help.visible = false


func _sync_banner() -> void:
	_banner.visible = _clock != null and _clock.speed() == 0


func _build_banner(text: String) -> void:
	_banner = Control.new()
	_banner.name = "PausedBanner"
	_banner.set_anchors_preset(Control.PRESET_FULL_RECT)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tint := ColorRect.new()
	tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	tint.color = Color(UiPalette.CHARCOAL, 0.28)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_child(tint)
	var label := Label.new()
	label.name = "PausedLabel"
	label.text = text
	label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	label.offset_top = 70.0
	label.add_theme_font_size_override("font_size", 28)
	label.add_theme_color_override("font_color", UiPalette.AMBER)
	label.add_theme_color_override("font_outline_color", UiPalette.CHARCOAL)
	label.add_theme_constant_override("outline_size", 8)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_child(label)
	add_child(_banner)


## The ? button and First steps list in one row; dock it with Hud.dock_left (it is a child of this overlay until then).
func header() -> Control:
	return _header


func _build_steps(steps: Variant, title: String) -> void:
	_steps_panel = PanelContainer.new()
	_steps_panel.name = "FirstSteps"
	_steps_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_steps_panel.add_theme_stylebox_override("panel", _style(UiPalette.NAVY, UiPalette.AMBER))
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_steps_panel.add_child(column)
	var head := Label.new()
	head.text = title
	head.add_theme_color_override("font_color", UiPalette.AMBER)
	column.add_child(head)
	for entry: Variant in steps as Array:
		var label := Label.new()
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_step_texts.append(String(entry))
		_step_labels.append(label)
		column.add_child(label)
	_header.add_child(_steps_panel)


func _build_help(texts: Dictionary, states: Dictionary, legend: Dictionary) -> void:
	_help_button = Button.new()
	_help_button.name = "HelpButton"
	_help_button.text = "?"
	_help_button.tooltip_text = "Controls and icon legend (/)"
	_help_button.focus_mode = Control.FOCUS_NONE
	_help_button.custom_minimum_size = Vector2(32, 32)
	_help_button.pressed.connect(toggle_help)
	# Bottom-left corner: clear of the top bar and the side docks.
	_help_button.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_help_button.offset_left = 12.0
	_help_button.offset_top = -44.0
	_help_button.offset_right = 44.0
	_help_button.offset_bottom = -12.0
	_help_button.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_help_button)
	_help = PanelContainer.new()
	_help.name = "HelpPanel"
	_help.set_anchors_preset(Control.PRESET_CENTER)
	_help.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_help.grow_vertical = Control.GROW_DIRECTION_BOTH
	_help.add_theme_stylebox_override("panel", _style(UiPalette.NAVY, UiPalette.TEAL, 1.0))
	_help.visible = false
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 28)
	_help.add_child(columns)
	var column := VBoxContainer.new() # controls
	columns.add_child(column)
	var side := VBoxContainer.new() # legend
	columns.add_child(side)
	var title := Label.new()
	title.text = String(texts.get("help_title", "Controls"))
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", UiPalette.AMBER)
	column.add_child(title)
	for part: String in String(texts.get("controls_hint", "")).split("  ", false):
		column.add_child(_line(part))
	var legend_title := Label.new()
	legend_title.text = String(texts.get("legend_title", "Bubbles over crew"))
	legend_title.add_theme_font_size_override("font_size", 20)
	legend_title.add_theme_color_override("font_color", UiPalette.AMBER)
	side.add_child(legend_title)
	for state: Variant in states:
		var def: Dictionary = states[state]
		var row := Label.new()
		row.name = "Legend_%s" % state
		row.text = "%s  %s" % [String(def.get("letter", "?")), String(legend.get(String(state), String(state)))]
		row.add_theme_color_override("font_color", Color(String(def.get("color", "#ffffff"))))
		side.add_child(row)
	var ring := Label.new()
	ring.text = String(texts.get("ring_legend", "Teal ring: your crew.  Red ring: an intruder."))
	ring.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ring.custom_minimum_size = Vector2(230, 0)
	ring.add_theme_color_override("font_color", UiPalette.TEXT_DIM)
	side.add_child(ring)
	var close := Label.new()
	close.text = String(texts.get("help_close", "Press / or Esc to close."))
	close.add_theme_color_override("font_color", UiPalette.TEXT_DIM)
	side.add_child(close)
	add_child(_help)


func _line(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", UiPalette.TEXT)
	label.add_theme_font_size_override("font_size", 14)
	return label


func _style(_background: Color, _border: Color, _alpha: float = 0.92) -> StyleBox:
	return UiChrome.panel("slate")
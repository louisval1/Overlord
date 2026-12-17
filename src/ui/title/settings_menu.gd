class_name SettingsMenu
extends PanelContainer
## Settings panel: master volume, camera pan speed, fullscreen. Edits apply
## live and are saved when the player presses Back.

## Emitted when the player leaves the menu.
signal closed

var _volume: HSlider
var _pan: HSlider
var _fullscreen: CheckButton
var _scale: HSlider
var _reduce_motion: CheckButton
var _keys_scroll: ScrollContainer
var _listening: StringName = &""
var _key_buttons: Dictionary = {}


func _init() -> void:
	name = "SettingsMenu"
	add_theme_stylebox_override("panel", TitleStyle.panel())
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	add_child(box)
	box.add_child(TitleStyle.heading("Settings"))
	_volume = _slider_row(box, "Master volume", GameSettings.VOLUME_MIN, GameSettings.VOLUME_MAX, 0.05)
	_pan = _slider_row(box, "Camera pan speed", GameSettings.PAN_MIN, GameSettings.PAN_MAX, 0.1)
	_scale = _slider_row(box, "Text size", GameSettings.SCALE_MIN, GameSettings.SCALE_MAX, 0.1)
	_fullscreen = CheckButton.new()
	_fullscreen.text = "Fullscreen"
	_fullscreen.add_theme_color_override("font_color", UiPalette.TEXT)
	box.add_child(_fullscreen)
	_reduce_motion = CheckButton.new()
	_reduce_motion.name = "ReduceMotion"
	_reduce_motion.text = "Reduce motion"
	_reduce_motion.add_theme_color_override("font_color", UiPalette.TEXT)
	box.add_child(_reduce_motion)
	box.add_child(TitleStyle.heading("Keys"))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 200)
	_keys_scroll = scroll
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	for action: StringName in InputSetup.REBINDABLE:
		var label := Label.new()
		label.text = String(InputSetup.REBINDABLE[action])
		label.add_theme_color_override("font_color", UiPalette.TEXT)
		grid.add_child(label)
		var kb := Button.new()
		kb.name = "Key_" + String(action)
		kb.custom_minimum_size = Vector2(70, 0)
		kb.pressed.connect(_start_listening.bind(action))
		grid.add_child(kb)
		_key_buttons[action] = kb
	var reset := TitleStyle.button("Reset keys")
	reset.pressed.connect(_on_reset_keys)
	box.add_child(reset)
	var back := TitleStyle.button("Back")
	back.pressed.connect(_on_back)
	box.add_child(back)
	_volume.value_changed.connect(_on_changed)
	_pan.value_changed.connect(_on_changed)
	_fullscreen.toggled.connect(_on_changed)
	_reduce_motion.toggled.connect(_on_changed)
	_scale.value_changed.connect(_on_changed)
	refresh()


## Syncs the controls from GameSettings without triggering saves.
func refresh() -> void:
	if _keys_scroll != null and is_inside_tree():
		# Leave room above and below on small windows: the key list scrolls.
		_keys_scroll.custom_minimum_size.y = clampf(get_viewport_rect().size.y - 430.0, 70.0, 200.0)
	_volume.set_value_no_signal(GameSettings.master_volume)
	_pan.set_value_no_signal(GameSettings.pan_speed_mult)
	_fullscreen.set_pressed_no_signal(GameSettings.fullscreen)
	_scale.set_value_no_signal(GameSettings.ui_scale)
	_reduce_motion.set_pressed_no_signal(GameSettings.reduce_motion)
	_refresh_keys()


func _slider_row(parent: Control, label_text: String, lo: float, hi: float, step: float) -> HSlider:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(190, 0)
	label.add_theme_color_override("font_color", UiPalette.TEXT)
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = lo
	slider.max_value = hi
	slider.step = step
	slider.custom_minimum_size = Vector2(240, 0)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(slider)
	parent.add_child(row)
	return slider


func _on_changed(_value: Variant = null) -> void:
	GameSettings.master_volume = _volume.value
	GameSettings.pan_speed_mult = _pan.value
	GameSettings.fullscreen = _fullscreen.button_pressed
	GameSettings.ui_scale = _scale.value
	GameSettings.reduce_motion = _reduce_motion.button_pressed
	GameSettings.apply()


func _on_back() -> void:
	GameSettings.save_to()
	closed.emit()


func _refresh_keys() -> void:
	for action: StringName in _key_buttons:
		(_key_buttons[action] as Button).text = "press a key" if action == _listening else InputSetup.key_text(action)


func _start_listening(action: StringName) -> void:
	_listening = action
	_refresh_keys()


## While a key button is waiting, the next key press becomes its binding (Esc cancels).
func _input(event: InputEvent) -> void:
	if _listening == &"" or not visible or not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	get_viewport().set_input_as_handled()
	if key.physical_keycode != KEY_ESCAPE:
		InputSetup.rebind(_listening, key.physical_keycode)
		GameSettings.key_overrides[_listening] = int(key.physical_keycode)
	_listening = &""
	_refresh_keys()


func _on_reset_keys() -> void:
	InputSetup.reset_bindings()
	GameSettings.key_overrides = {}
	_refresh_keys()

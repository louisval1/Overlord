class_name SettingsMenu
extends PanelContainer
## Settings panel: master volume, camera pan speed, fullscreen. Edits apply
## live and are saved when the player presses Back.

## Emitted when the player leaves the menu.
signal closed

var _volume: HSlider
var _pan: HSlider
var _fullscreen: CheckButton


func _init() -> void:
	name = "SettingsMenu"
	add_theme_stylebox_override("panel", TitleStyle.panel())
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	add_child(box)
	box.add_child(TitleStyle.heading("Settings"))
	_volume = _slider_row(box, "Master volume", GameSettings.VOLUME_MIN, GameSettings.VOLUME_MAX, 0.05)
	_pan = _slider_row(box, "Camera pan speed", GameSettings.PAN_MIN, GameSettings.PAN_MAX, 0.1)
	_fullscreen = CheckButton.new()
	_fullscreen.text = "Fullscreen"
	_fullscreen.add_theme_color_override("font_color", UiPalette.TEXT)
	box.add_child(_fullscreen)
	var back := TitleStyle.button("Back")
	back.pressed.connect(_on_back)
	box.add_child(back)
	_volume.value_changed.connect(_on_changed)
	_pan.value_changed.connect(_on_changed)
	_fullscreen.toggled.connect(_on_changed)
	refresh()


## Syncs the controls from GameSettings without triggering saves.
func refresh() -> void:
	_volume.set_value_no_signal(GameSettings.master_volume)
	_pan.set_value_no_signal(GameSettings.pan_speed_mult)
	_fullscreen.set_pressed_no_signal(GameSettings.fullscreen)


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
	GameSettings.apply()


func _on_back() -> void:
	GameSettings.save_to()
	closed.emit()

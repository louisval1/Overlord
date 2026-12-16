class_name TitleScreen
extends Control
## Boot scene: New Game, Settings and (non-web only) Quit.

const GAME_SCENE := "res://src/main.tscn"

var _menu: VBoxContainer
var _settings: SettingsMenu
var quit_button: Button
var continue_button: Button # only when a save file exists


func _ready() -> void:
	GameSettings.load_from()
	GameSettings.apply()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = UiPalette.SOOT
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 12)
	center.add_child(_menu)
	var title := TitleStyle.heading("THE UNDERCROFT")
	title.add_theme_font_size_override("font_size", 56)
	_menu.add_child(title)
	var sub := Label.new()
	sub.text = "A thieves' guild beneath Varrow"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_color", UiPalette.TEXT_DIM)
	_menu.add_child(sub)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 24)
	_menu.add_child(spacer)
	if SaveStore.exists():
		continue_button = _add_button("Continue", continue_game)
	_add_button("New Game", start_game)
	_add_button("Settings", show_settings)
	if not OS.has_feature("web"):
		quit_button = _add_button("Quit", func() -> void: get_tree().quit())
	_settings = SettingsMenu.new()
	_settings.visible = false
	_settings.closed.connect(hide_settings)
	center.add_child(_settings)


## Loads the gameplay scene.
func start_game() -> void:
	get_tree().change_scene_to_file(GAME_SCENE)


## Loads the gameplay scene and applies the save file once it is up.
func continue_game() -> void:
	var data: Dictionary = SaveStore.read()
	if not data.is_empty():
		SaveStore.pending = data
	start_game()


## Shows the settings panel in place of the main menu.
func show_settings() -> void:
	_settings.refresh()
	_menu.visible = false
	_settings.visible = true


## Returns from settings to the main menu.
func hide_settings() -> void:
	_settings.visible = false
	_menu.visible = true


func _add_button(text: String, action: Callable) -> Button:
	var b := TitleStyle.button(text)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(action)
	_menu.add_child(b)
	return b

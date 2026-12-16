class_name GameMenu
extends PanelContainer
## The game menu (Esc, the Menu button): Resume, Save, Load. Opening it pauses the
## game and closing it restores the speed. Save and Load moved here from the tool bar.

signal save_requested
signal load_requested

var _clock: SimClock
var _speed_before: int = 1
var _first: Button


## Builds the menu over `clock` (paused while open). Starts closed.
func setup(clock: SimClock, panel_style: StyleBox, style_button: Callable) -> void:
	name = "GameMenu"
	_clock = clock
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	add_theme_stylebox_override("panel", panel_style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	var title := Label.new()
	title.text = "Menu"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	_first = _button(column, "Resume", close, style_button)
	_first.name = "Menu_Resume"
	_button(column, "Save", func() -> void:
		close() # restore the running speed first, so the save does not store the paused clock
		save_requested.emit(), style_button).name = "Menu_Save"
	_button(column, "Load", func() -> void:
		close()
		load_requested.emit(), style_button).name = "Menu_Load"


func _button(parent: Control, text: String, action: Callable, style_button: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(220, 40)
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(action)
	parent.add_child(b)
	style_button.call(b, false)
	return b


## Opens the menu, pauses, and puts keyboard focus on Resume.
func open() -> void:
	if visible:
		return
	_speed_before = _clock.speed()
	_clock.set_speed(0)
	visible = true
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_first.grab_focus()


## Closes the menu and restores the speed from before it opened.
func close() -> void:
	if not visible:
		return
	visible = false
	_clock.set_speed(_speed_before)


func is_open() -> bool:
	return visible

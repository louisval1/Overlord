class_name EventFeedPanel
extends Control
## Corner list of recent alerts (design/m45-intruders-and-command.md section 6, M45-S13).
## Newest first, at most `max_visible` lines; each line is removed `fade_seconds`
## of game time after it was recorded (alpha drops over the last FADE_TAIL seconds).
## A line is amber or red by alert level (command.json pings), carries an icon
## per kind, and clicking it emits `cell_focus_requested`. `next_alert()` (Tab)
## steps through the recent records the same way. Time comes from `advance`.

## Emitted when the camera should centre on a cell.
signal cell_focus_requested(cell: Vector2i)

const ICON_DIR := "res://assets/ui/icons/alerts/"
## Alert kind -> icon file name (without .png).
const KIND_ICONS := {
	&"seen": "intruder_sighted", &"intruder_sighted": "intruder_sighted",
	&"heard": "door_breached", &"door_breached": "door_breached",
	&"bell": "trap_fired", &"trap_fired": "trap_fired",
	&"table": "raid_warning", &"raid_warning": "raid_warning",
	&"no_slot": "raid_warning", &"trapped": "raid_warning",
	&"escape": "captive_escaping", &"captive_escaping": "captive_escaping",
}
const FADE_TAIL := 2.0
const PANEL_WIDTH := 340.0

var _feed: EventFeed
var _config: CommandConfig
var _lines: Array[Dictionary] = [] # {record, age, row}, newest first
var _column: VBoxContainer
var _cycle_index: int = -1


## Binds the feed and config; existing records are not shown (only new ones).
func bind(feed: EventFeed, config: CommandConfig) -> void:
	_feed = feed
	_config = config
	feed.recorded.connect(_on_recorded)


func _init() -> void:
	name = "EventFeedPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -(Hud.RIGHT_DOCK_WIDTH + 8.0 + PANEL_WIDTH)
	offset_right = -(Hud.RIGHT_DOCK_WIDTH + 8.0)
	offset_top = 112.0
	_column = VBoxContainer.new()
	_column.name = "Lines"
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_theme_constant_override("separation", 2)
	_column.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_column)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"alert_next"):
		next_alert()
		get_viewport().set_input_as_handled()


## Ages the lines by game seconds and drops the expired ones.
func advance(seconds: float) -> void:
	var fade: float = _config.feed_fade_seconds
	for line: Dictionary in _lines:
		line["age"] = float(line["age"]) + seconds
	for i: int in range(_lines.size() - 1, -1, -1):
		if float(_lines[i]["age"]) >= fade:
			(_lines[i]["row"] as Node).queue_free()
			_lines.remove_at(i)
	for line: Dictionary in _lines:
		(line["row"] as Control).modulate.a = _alpha_of(float(line["age"]))


## Number of visible lines.
func line_count() -> int:
	return _lines.size()


## Text colour of line `index` (0 = newest).
func line_color(index: int) -> Color:
	return (_lines[index]["row"] as Button).get_theme_color("font_color")


## Alpha of line `index`.
func line_alpha(index: int) -> float:
	return _alpha_of(float(_lines[index]["age"]))


## Record behind line `index`.
func line_record(index: int) -> Dictionary:
	return _lines[index]["record"]


## Icon path used for a kind ("" when none exists).
static func icon_path(kind: StringName) -> String:
	var file: String = String(KIND_ICONS.get(kind, ""))
	return "" if file == "" else "%s%s.png" % [ICON_DIR, file]


## Clicks line `index`: asks the camera to focus its cell.
func click_line(index: int) -> void:
	if index >= 0 and index < _lines.size():
		cell_focus_requested.emit(_lines[index]["record"]["cell"])


## Jumps to the next recent alert (newest first, wrapping); returns its cell or (-1,-1) when none.
func next_alert() -> Vector2i:
	if _feed == null or _feed.size() == 0:
		return Vector2i(-1, -1)
	var recent: Array[Dictionary] = _feed.recent(_config.feed_max_visible)
	_cycle_index = (_cycle_index + 1) % recent.size()
	var cell: Vector2i = recent[_cycle_index]["cell"]
	cell_focus_requested.emit(cell)
	return cell


func _alpha_of(age: float) -> float:
	var left: float = _config.feed_fade_seconds - age
	return clampf(left / FADE_TAIL, 0.0, 1.0)


func _on_recorded(record: Dictionary) -> void:
	_cycle_index = -1
	var kind: StringName = record["kind"]
	var level: StringName = AlertService.level_of(kind)
	var row := Button.new()
	row.name = "Line%d" % record["tick"]
	row.alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.focus_mode = Control.FOCUS_NONE
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.text = String(record["text"])
	row.clip_text = true
	row.custom_minimum_size = Vector2(PANEL_WIDTH, 28)
	var color := Color(_config.ping_color(level)) if level != &"" else UiPalette.TEXT
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		row.add_theme_color_override(state, color)
	row.add_theme_constant_override("icon_max_width", 22)
	var path: String = icon_path(kind)
	if path != "" and ResourceLoader.exists(path):
		row.icon = load(path) as Texture2D
	var back := StyleBoxFlat.new()
	back.bg_color = Color(UiPalette.SOOT, 0.65)
	back.set_content_margin_all(3)
	row.add_theme_stylebox_override("normal", back)
	row.add_theme_stylebox_override("hover", back)
	row.add_theme_stylebox_override("pressed", back)
	_column.add_child(row)
	_column.move_child(row, 0)
	_lines.push_front({"record": record, "age": 0.0, "row": row})
	var index_of: Callable = func() -> int:
		for i: int in _lines.size():
			if _lines[i]["row"] == row:
				return i
		return -1
	row.pressed.connect(func() -> void: click_line(index_of.call()))
	while _lines.size() > _config.feed_max_visible:
		var old: Dictionary = _lines.pop_back()
		(old["row"] as Node).queue_free()

class_name DirectivePanel
extends PanelContainer
## Shows the current opening Directive (title + briefing) and, for a few seconds after one is
## finished, its closing line. Text only; the tracker decides what is current.

var _title: Label
var _body: Label
var _done: Label
var _tracker: DirectiveTracker
var _clock: float = 0.0
var _label: String = "Directive"


func setup(tracker: DirectiveTracker, label: String = "Directive") -> void:
	name = "DirectivePanel"
	_tracker = tracker
	_label = label
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(300, 0)
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var style := StyleBoxFlat.new()
	style.bg_color = Color(UiPalette.NAVY, 0.92)
	style.border_color = UiPalette.AMBER
	style.set_border_width_all(1)
	style.set_content_margin_all(8)
	add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	_title = Label.new()
	_title.add_theme_color_override("font_color", UiPalette.AMBER)
	box.add_child(_title)
	_body = Label.new()
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size = Vector2(280, 0)
	box.add_child(_body)
	_done = Label.new()
	_done.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_done.custom_minimum_size = Vector2(280, 0)
	_done.add_theme_color_override("font_color", UiPalette.TEAL)
	box.add_child(_done)
	refresh()


func _process(delta: float) -> void:
	if _tracker == null:
		return
	_clock += delta
	_tracker.update(_clock)
	refresh()


func refresh() -> void:
	if _tracker == null:
		return
	var current: Dictionary = _tracker.current()
	var recent: Dictionary = _tracker.recent_done(_clock)
	visible = not current.is_empty() or not recent.is_empty()
	_title.visible = not current.is_empty()
	_body.visible = not current.is_empty()
	if not current.is_empty():
		_title.text = "%s %d of %d: %s" % [_label, _tracker.index() + 1, _tracker.total(), String(current.get("title", ""))]
		_body.text = String(current.get("briefing", ""))
	_done.visible = not recent.is_empty()
	_done.text = String(recent.get("done_text", ""))


## Current directive id for tests ("" when finished).
func current_id() -> String:
	return String(_tracker.current().get("id", "")) if _tracker != null else ""

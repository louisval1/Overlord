class_name DirectiveTracker
extends RefCounted
## Walks the opening Directives in order (assets/data/directives.json). The current one
## completes when its `when` probe reaches `min`; the next waits for it. A directive that is
## already satisfied the moment it becomes current is skipped silently (the player got ahead).
## Pure logic: `probe` is a Callable(name: String, arg: String) -> int supplied by the game.

signal completed(directive: Dictionary)

var _list: Array = []
var _index: int = 0
var _probe: Callable
var _done_seconds: float
var _done_until: float = -1.0
var _last_done: Dictionary = {}


func _init(config: Dictionary, probe: Callable) -> void:
	var list: Variant = config.get("directives", [])
	_list = list if list is Array else []
	_probe = probe
	_done_seconds = float(config.get("done_seconds", 6.0))


## The active directive ({id, title, briefing, ...}), or {} when all are done.
func current() -> Dictionary:
	return _list[_index] if _index < _list.size() else {}


func index() -> int:
	return _index


func total() -> int:
	return _list.size()


func is_finished() -> bool:
	return _index >= _list.size()


## The finished directive whose done_text is still showing, or {}.
func recent_done(clock: float) -> Dictionary:
	return _last_done if clock < _done_until else {}


## Re-reads the probe. `clock` = seconds, used only for the done_text display window.
## `announce` is false for the first call, so directives done before the tracker started are skipped quietly.
func update(clock: float, announce: bool = true) -> void:
	while _index < _list.size():
		var d: Dictionary = _list[_index]
		var when: Dictionary = d.get("when", {})
		if int(_probe.call(String(when.get("probe", "")), String(when.get("arg", "")))) < int(when.get("min", 1)):
			return
		_index += 1
		if announce and _index > 0:
			_last_done = d
			_done_until = clock + _done_seconds
			completed.emit(d)
			return # show each completion once; the next one is read on the next update

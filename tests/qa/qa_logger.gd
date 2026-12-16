class_name QaLogger
extends Logger
## Collects engine and script errors while a QA run is going, so a run fails on a push_error
## or a script error even when the game itself carries on. Thread-safe (errors can come from
## worker threads).

var errors: Array[String] = []
var _mutex := Mutex.new()


func _log_error(function: String, file: String, line: int, code: String, rationale: String,
		_editor_notify: bool, error_type: int, script_backtraces: Array[ScriptBacktrace]) -> void:
	if error_type == ERROR_TYPE_WARNING:
		return
	var text: String = rationale if rationale != "" else code
	var trace: String = ""
	for bt: ScriptBacktrace in script_backtraces:
		if bt.get_frame_count() > 0:
			var lines: PackedStringArray = bt.format(0, 2).split("\n")
			trace = " <- ".join(lines.slice(0, 4)).strip_edges()
			break
	_mutex.lock()
	errors.append("%s (%s:%d in %s)%s" % [text, file.get_file(), line, function, ("  Script: " + trace) if trace != "" else ""])
	_mutex.unlock()


## Returns the errors seen since the last call and forgets them.
func drain() -> Array[String]:
	_mutex.lock()
	var out: Array[String] = errors.duplicate()
	errors.clear()
	_mutex.unlock()
	return out

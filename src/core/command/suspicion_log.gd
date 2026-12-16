class_name SuspicionLog
extends RefCounted
## Plain suspicion log (design/m45-intruders-and-command.md section 9, M45-S11):
## entries {kind, amount, tick}; M6 consumes it. Capped at holding.json
## `suspicion_log_max` (oldest dropped first).

var _max: int
var _entries: Array[Dictionary] = []


func _init(max_entries: int = 200) -> void:
	_max = maxi(max_entries, 1)


## Appends an entry; drops the oldest beyond the cap.
func add(kind: StringName, amount: int, tick: int = 0) -> void:
	_entries.append({"kind": kind, "amount": amount, "tick": tick})
	while _entries.size() > _max:
		_entries.remove_at(0)


func entries() -> Array[Dictionary]:
	return _entries.duplicate()


func size() -> int:
	return _entries.size()


## Sum of all amounts of one kind (or every kind when empty).
func total(kind: StringName = &"") -> int:
	var sum: int = 0
	for e: Dictionary in _entries:
		if kind == &"" or e["kind"] == kind:
			sum += int(e["amount"])
	return sum

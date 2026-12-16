class_name IntruderSchedule
extends RefCounted
## Fixed arrival schedule (intruders.json `schedule`, spec section 6; M6
## replaces it). `poll(day, hour)` returns the rows that became due since the
## last call, each exactly once: a row is due once the clock reaches its day
## and hour (day 1 is the first day).

var _rows: Array[Dictionary]
var _fired: Dictionary = {} # row index -> true


func _init(rows: Array[Dictionary]) -> void:
	_rows = rows


## Newly due rows {day, hour, type, count}.
func poll(day: int, hour: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in _rows.size():
		if _fired.has(i):
			continue
		var row: Dictionary = _rows[i]
		if day > int(row["day"]) or (day == int(row["day"]) and hour >= float(row["hour"])):
			_fired[i] = true
			out.append(row)
	return out

class_name SelectionModel
extends RefCounted
## The set of selected crew units (M45-S09, spec section 7). Crew only: every
## id is checked against `is_crew`, so intruders never enter it. The cap is
## command.json selection_max (40). Pure logic: box selection is given the
## units' screen points by the caller.

signal changed

var _max: int
var _is_crew: Callable
var _ids: Array[int] = []


## `is_crew` is Callable(id: int) -> bool; an invalid Callable accepts every id.
func _init(max_count: int = 40, is_crew: Callable = Callable()) -> void:
	_max = maxi(max_count, 1)
	_is_crew = is_crew


## Selected ids in selection order.
func ids() -> Array[int]:
	return _ids.duplicate()


func count() -> int:
	return _ids.size()


func is_empty() -> bool:
	return _ids.is_empty()


func contains(id: int) -> bool:
	return _ids.has(id)


func max_count() -> int:
	return _max


## Click: selects exactly this unit. False (selection cleared) if it is not crew.
func select_one(id: int) -> bool:
	return set_ids([id] as Array[int]) == 1


## Replaces the selection with the crew ids given (duplicates dropped, capped).
## Returns how many were selected.
func set_ids(wanted: Array[int]) -> int:
	var next: Array[int] = []
	for id: int in wanted:
		if next.size() >= _max:
			break
		if not next.has(id) and _crew(id):
			next.append(id)
	if next != _ids:
		_ids = next
		changed.emit()
	return next.size()


## Adds one unit (shift-click). False if not crew, already in, or the cap is hit.
func add(id: int) -> bool:
	if _ids.has(id) or _ids.size() >= _max or not _crew(id):
		return false
	_ids.append(id)
	changed.emit()
	return true


func remove(id: int) -> void:
	if _ids.has(id):
		_ids.erase(id)
		changed.emit()


func clear() -> void:
	if not _ids.is_empty():
		_ids.clear()
		changed.emit()


## Box select: `points` maps unit id -> screen position. Selects every crew
## unit whose point lies inside `rect` (ascending id, capped). Returns the count.
func box_select(rect: Rect2, points: Dictionary) -> int:
	var inside: Array[int] = []
	for id: Variant in points:
		if rect.has_point(points[id]):
			inside.append(int(id))
	inside.sort()
	return set_ids(inside)


## Drops ids no longer valid (units that left the roster).
func prune(valid_ids: Array[int]) -> void:
	var keep: Array[int] = []
	for id: int in _ids:
		if valid_ids.has(id):
			keep.append(id)
	if keep != _ids:
		_ids = keep
		changed.emit()


func _crew(id: int) -> bool:
	return not _is_crew.is_valid() or bool(_is_crew.call(id))

class_name MapData
extends RefCounted
## The base's tile grid: one kind id per cell. Pure data, no nodes.
##
## Cells are Vector2i(x, y); x runs along world +X and y along world +Z.

## Emitted after a cell's kind actually changed (not on same-kind writes).
signal cell_changed(cell: Vector2i, old_kind: StringName, new_kind: StringName)

## Kind reported for cells outside the map.
const OUTSIDE_KIND: StringName = &"bedrock"

## Map width in cells.
var width: int = 0
## Map height (depth) in cells.
var height: int = 0
var _cells: Array[StringName] = []


## Creates a map of the given size filled with one kind.
func _init(map_width: int = 0, map_height: int = 0, fill: StringName = OUTSIDE_KIND) -> void:
	width = maxi(map_width, 0)
	height = maxi(map_height, 0)
	_cells.resize(width * height)
	_cells.fill(fill)


## True if the cell lies inside the map.
func in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < width and cell.y < height


## Kind at a cell; OUTSIDE_KIND for cells outside the map.
func get_kind(cell: Vector2i) -> StringName:
	if not in_bounds(cell):
		return OUTSIDE_KIND
	return _cells[cell.y * width + cell.x]


## Sets the kind at a cell. Returns false (and changes nothing) if outside.
## Emits cell_changed only when the kind differs from the current one.
func set_kind(cell: Vector2i, kind: StringName) -> bool:
	if not in_bounds(cell):
		return false
	var index: int = cell.y * width + cell.x
	var old_kind: StringName = _cells[index]
	if old_kind == kind:
		return true
	_cells[index] = kind
	cell_changed.emit(cell, old_kind, kind)
	return true


## Number of cells of a kind.
func count_kind(kind: StringName) -> int:
	return _cells.count(kind)


## Map size as Vector2i(width, height).
func size() -> Vector2i:
	return Vector2i(width, height)

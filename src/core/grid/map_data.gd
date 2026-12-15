class_name MapData
extends RefCounted
## The base's tile grid: one kind id per cell. Pure data, no nodes.
##
## Cells are Vector2i(x, y); x runs along world +X and y along world +Z.

## Emitted after a cell's kind actually changed (not on same-kind writes).
signal cell_changed(cell: Vector2i, old_kind: StringName, new_kind: StringName)

## Kind reported for cells outside the map.
const OUTSIDE_KIND: StringName = &"bedrock"

## Where per-cell field defaults live (tiles.json "cell_defaults").
const TILES_PATH := "res://assets/data/tiles.json"
## Per-cell field names (plain data; no rule reads them yet, spec section 2).
const FIELDS: Array[StringName] = [&"level", &"wet", &"support", &"hidden", &"fittings"]

static var _defaults_cache: Dictionary = {}

## Map width in cells.
var width: int = 0
## Map height (depth) in cells.
var height: int = 0
var _cells: Array[StringName] = []
## Cell -> {field: value}, holding only non-default fields.
var _extra: Dictionary = {}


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


## Default value of each cell field, from tiles.json "cell_defaults".
## Missing or bad data logs an error and falls back to 0 / false / empty.
static func cell_defaults() -> Dictionary:
	if _defaults_cache.is_empty():
		var raw: Variant = DataFile.load_dict(TILES_PATH).get("cell_defaults", null)
		var src: Dictionary = raw if typeof(raw) == TYPE_DICTIONARY else {}
		if src.is_empty():
			push_error("MapData: %s has no 'cell_defaults'; using built-in zeros" % TILES_PATH)
		_defaults_cache = {
			&"level": int(src.get("level", 0)),
			&"wet": int(src.get("wet", 0)),
			&"support": int(src.get("support", 0)),
			&"hidden": bool(src.get("hidden", false)),
			&"fittings": [],
		}
	return _defaults_cache


## Level of a cell (default from data; also for cells outside the map).
func get_level(cell: Vector2i) -> int:
	return int(_get_field(cell, &"level"))


## Sets a cell's level. Returns false if outside.
func set_level(cell: Vector2i, value: int) -> bool:
	return _set_field(cell, &"level", value)


## Wetness of a cell.
func get_wet(cell: Vector2i) -> int:
	return int(_get_field(cell, &"wet"))


## Sets a cell's wetness. Returns false if outside.
func set_wet(cell: Vector2i, value: int) -> bool:
	return _set_field(cell, &"wet", value)


## Support value of a cell.
func get_support(cell: Vector2i) -> int:
	return int(_get_field(cell, &"support"))


## Sets a cell's support. Returns false if outside.
func set_support(cell: Vector2i, value: int) -> bool:
	return _set_field(cell, &"support", value)


## Hidden flag of a cell.
func is_hidden(cell: Vector2i) -> bool:
	return bool(_get_field(cell, &"hidden"))


## Sets a cell's hidden flag. Returns false if outside.
func set_hidden(cell: Vector2i, value: bool) -> bool:
	return _set_field(cell, &"hidden", value)


## Fittings on a cell (a copy).
func get_fittings(cell: Vector2i) -> Array[StringName]:
	var result: Array[StringName] = []
	for id: Variant in _get_field(cell, &"fittings"):
		result.append(StringName(id))
	return result


## Replaces a cell's fittings. Returns false if outside.
func set_fittings(cell: Vector2i, value: Array[StringName]) -> bool:
	var plain: Array = []
	for id: StringName in value:
		plain.append(id)
	return _set_field(cell, &"fittings", plain)


## True if both maps have the same size, kinds and cell fields.
func equals(other: MapData) -> bool:
	return other != null and width == other.width and height == other.height \
			and _cells == other._cells and _extra == other._extra


## Sparse dictionary: size, kinds row-major as strings, and "cells" holding
## "x,y" -> non-default fields only.
func to_dict() -> Dictionary:
	var kinds: Array = []
	for kind: StringName in _cells:
		kinds.append(String(kind))
	var cells: Dictionary = {}
	for cell: Vector2i in _extra:
		var fields: Dictionary = {}
		for field: StringName in _extra[cell]:
			var value: Variant = (_extra[cell] as Dictionary)[field]
			fields[String(field)] = (value as Array).duplicate() if value is Array else value
		cells["%d,%d" % [cell.x, cell.y]] = fields
	return {"width": width, "height": height, "kinds": kinds, "cells": cells}


## Rebuilds a map from to_dict() output. Unknown keys are ignored with an
## error log. Returns null (and logs) if size or kinds are unusable.
static func from_dict(data: Dictionary) -> MapData:
	for key: Variant in data:
		if not ["width", "height", "kinds", "cells"].has(key):
			push_error("MapData.from_dict: ignoring unknown key '%s'" % key)
	var w: int = int(data.get("width", -1))
	var h: int = int(data.get("height", -1))
	var kinds: Variant = data.get("kinds", null)
	if w < 0 or h < 0 or typeof(kinds) != TYPE_ARRAY or (kinds as Array).size() != w * h:
		push_error("MapData.from_dict: bad size or kinds")
		return null
	var map := MapData.new(w, h)
	for i: int in (kinds as Array).size():
		map._cells[i] = StringName(str((kinds as Array)[i]))
	var cells: Variant = data.get("cells", {})
	if typeof(cells) != TYPE_DICTIONARY:
		push_error("MapData.from_dict: 'cells' is not an object")
		return map
	for key: String in cells:
		var parts: PackedStringArray = key.split(",")
		var cell := Vector2i(int(parts[0]), int(parts[1])) if parts.size() == 2 else Vector2i(-1, -1)
		if not map.in_bounds(cell) or typeof(cells[key]) != TYPE_DICTIONARY:
			push_error("MapData.from_dict: ignoring bad cell entry '%s'" % key)
			continue
		var fields: Dictionary = cells[key]
		for name: String in fields:
			if not FIELDS.has(StringName(name)):
				push_error("MapData.from_dict: ignoring unknown cell field '%s'" % name)
				continue
			map._set_field(cell, StringName(name), fields[name])
	return map


func _get_field(cell: Vector2i, field: StringName) -> Variant:
	if _extra.has(cell) and (_extra[cell] as Dictionary).has(field):
		return (_extra[cell] as Dictionary)[field]
	return cell_defaults()[field]


func _set_field(cell: Vector2i, field: StringName, value: Variant) -> bool:
	if not in_bounds(cell):
		return false
	var fields: Dictionary = _extra.get(cell, {})
	value = _normalise(field, value)
	if value == cell_defaults()[field]:
		fields.erase(field)
	else:
		fields[field] = value
	if fields.is_empty():
		_extra.erase(cell)
	else:
		_extra[cell] = fields
	return true


## Coerces a value (e.g. a JSON float) to the field's type.
func _normalise(field: StringName, value: Variant) -> Variant:
	if field == &"hidden":
		return bool(value)
	if field == &"fittings":
		var ids: Array = []
		for id: Variant in value:
			ids.append(StringName(str(id)))
		return ids
	return int(value)

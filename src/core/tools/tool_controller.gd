class_name ToolController
extends RefCounted
## Routes click / hover / cancel to the active tool. Pure logic: it reports
## results through signals and never touches nodes. Only SELECT acts so far;
## DIG, PLACE_ROOM and REMOVE arrive in Milestone 2 batches 2-4.

## Emitted after the hovered cell changed (INVALID_CELL = none).
signal hover_changed(cell: Vector2i)
## Emitted after a cell was selected, with what to show about it.
signal cell_selected(info: CellInfo)
## Emitted after the selection was cleared.
signal selection_cleared
## Emitted after the active tool changed.
signal tool_changed(tool: Tool)

enum Tool { SELECT, DIG, PLACE_ROOM, REMOVE }

## Currently selected cell (INVALID_CELL = none).
var selected_cell := GridMath.INVALID_CELL
var _tool: Tool = Tool.SELECT
var _map: MapData
var _catalog: TileCatalog


## Creates a controller over a map and catalog (injected for testability).
func _init(map: MapData, catalog: TileCatalog) -> void:
	_map = map
	_catalog = catalog


## Active tool.
func current_tool() -> Tool:
	return _tool


## Switches tool.
func set_tool(tool: Tool) -> void:
	if tool == _tool:
		return
	_tool = tool
	tool_changed.emit(tool)


## Pointer moved over a cell (INVALID_CELL when over nothing).
func hover(cell: Vector2i) -> void:
	hover_changed.emit(cell)


## Primary click on a cell.
func click(cell: Vector2i) -> void:
	match _tool:
		Tool.SELECT:
			_select(cell)
		_:
			pass # Other tools are added in later batches.


## Cancel (Esc / right-click): clears the selection.
func cancel() -> void:
	_select(GridMath.INVALID_CELL)


func _select(cell: Vector2i) -> void:
	selected_cell = cell
	if cell == GridMath.INVALID_CELL:
		selection_cleared.emit()
	else:
		cell_selected.emit(CellInfo.from_map(cell, _map, _catalog))

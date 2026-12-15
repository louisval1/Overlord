class_name ToolController
extends RefCounted
## Routes click / hover / cancel to the active tool. Pure logic: it reports
## results through signals and never touches nodes. SELECT and DIG act so far;
## PLACE_ROOM and REMOVE arrive in Milestone 2 batches 3-4.
## DIG: press starts a rectangle drag, motion resizes it, release digs it once.

## Emitted after the hovered cell changed (INVALID_CELL = none).
signal hover_changed(cell: Vector2i)
## Emitted after a cell was selected, with what to show about it.
signal cell_selected(info: CellInfo)
## Emitted after the selection was cleared.
signal selection_cleared
## Emitted after the active tool changed.
signal tool_changed(tool: Tool)
## Emitted when a dig drag starts or its rectangle changes; diggable_count is
## how many cells in the rectangle can be dug (0 = nothing to dig).
signal drag_changed(rect: Rect2i, diggable_count: int)
## Emitted when a drag ends, whether applied or cancelled.
signal drag_ended
## Emitted after a dig applied, with how many cells were dug (never 0).
signal dug(count: int)

enum Tool { SELECT, DIG, PLACE_ROOM, REMOVE }

## Currently selected cell (INVALID_CELL = none).
var selected_cell := GridMath.INVALID_CELL
var _tool: Tool = Tool.SELECT
var _map: MapData
var _catalog: TileCatalog
var _config: ConstructionConfig
var _dragging: bool = false
var _drag_anchor := GridMath.INVALID_CELL
var _drag_cell := GridMath.INVALID_CELL


## Creates a controller over a map and catalog (injected for testability).
## The construction config says what a dug cell becomes; without one, digging
## does nothing.
func _init(map: MapData, catalog: TileCatalog, config: ConstructionConfig = null) -> void:
	_map = map
	_catalog = catalog
	_config = config if config != null else ConstructionConfig.new()


## Active tool.
func current_tool() -> Tool:
	return _tool


## Switches tool.
func set_tool(tool: Tool) -> void:
	if tool == _tool:
		return
	_end_drag()
	_tool = tool
	tool_changed.emit(tool)


## Pointer moved over a cell (INVALID_CELL when over nothing).
func hover(cell: Vector2i) -> void:
	hover_changed.emit(cell)


## True while a dig drag is in progress.
func is_dragging() -> bool:
	return _dragging


## Primary button pressed on a cell: SELECT selects it, DIG starts a drag.
## Pressing off the map (INVALID_CELL) starts nothing.
func press(cell: Vector2i) -> void:
	match _tool:
		Tool.SELECT:
			_select(cell)
		Tool.DIG:
			if _map.in_bounds(cell):
				_dragging = true
				_drag_anchor = cell
				_drag_cell = cell
				_emit_drag()
		_:
			pass # Other tools are added in later batches.


## Pointer moved while the primary button is held: resizes the dig rectangle.
## INVALID_CELL (pointer over nothing) and unchanged cells are ignored.
func drag_to(cell: Vector2i) -> void:
	if not _dragging or cell == GridMath.INVALID_CELL or cell == _drag_cell:
		return
	_drag_cell = cell
	_emit_drag()


## Primary button released: applies the dig once (DIG) and ends the drag.
## Does nothing if no drag is active (e.g. it was cancelled).
func release(cell: Vector2i) -> void:
	if not _dragging:
		return
	if cell != GridMath.INVALID_CELL:
		_drag_cell = cell
	var rect: Rect2i = _drag_rect()
	_end_drag()
	var cells: Array[Vector2i] = DigRules.dig_rect(_map, _catalog, rect, _config.dug_kind)
	if not cells.is_empty():
		dug.emit(cells.size())


## Primary click on a cell: a press and release without movement.
func click(cell: Vector2i) -> void:
	press(cell)
	release(cell)


## Cancel (Esc / right-click): abandons an active drag without digging;
## otherwise clears the selection.
func cancel() -> void:
	if _dragging:
		_end_drag()
		return
	_select(GridMath.INVALID_CELL)


func _drag_rect() -> Rect2i:
	return CellRect.from_cells(_drag_anchor, _drag_cell, _map.size())


func _emit_drag() -> void:
	var rect: Rect2i = _drag_rect()
	drag_changed.emit(rect, DigRules.count_diggable(_map, _catalog, rect))


func _end_drag() -> void:
	if not _dragging:
		return
	_dragging = false
	_drag_anchor = GridMath.INVALID_CELL
	_drag_cell = GridMath.INVALID_CELL
	drag_ended.emit()


func _select(cell: Vector2i) -> void:
	selected_cell = cell
	if cell == GridMath.INVALID_CELL:
		selection_cleared.emit()
	else:
		cell_selected.emit(CellInfo.from_map(cell, _map, _catalog))

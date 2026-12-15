class_name ToolController
extends RefCounted
## Routes click / hover / cancel to the active tool. Pure logic: it reports
## results through signals and never touches nodes.
## DIG: press starts a rectangle drag, motion resizes it, release digs it once.
## PLACE_ROOM: same drag, but the preview carries a PlacementResult and release
## calls ConstructionService.try_place once. REMOVE: a click removes the room
## under the cell. Cancel abandons a drag with no change.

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
## Emitted in designate mode when a dig drag is released: the diggable cells
## in the rectangle. The map is not changed.
signal designated(cells: Array[Vector2i])
## Emitted when a clear drag (DIG tool, secondary button) starts or its
## rectangle changes. Show the red-tinted drag preview.
signal clear_drag_changed(rect: Rect2i)
## Emitted when a clear drag is released after moving: the rectangle whose
## designations should be cancelled.
signal clear_requested(rect: Rect2i)
## Emitted after a dig applied, with how many cells were dug (never 0).
signal dug(count: int)

## Emitted while a room drag starts or changes: the normalised rectangle and
## what placing it would do (ok, reason text, bad cells, cost).
signal place_preview(rect: Rect2i, result: PlacementResult)
## Emitted after the room type to place changed.
signal room_type_selected(type_id: StringName)
## Emitted when a placement or removal was refused, with the player-facing text.
signal action_failed(text: String)
## FURNITURE tool: what placing the chosen piece at the hovered cell would do.
signal furniture_preview(piece_id: StringName, origin: Vector2i, rotation: int, result: FurnitureResult)
## The furniture preview should disappear (cancel, tool change, pointer off map).
signal furniture_preview_cleared
## A piece was chosen (&"" = none) or its rotation changed.
signal furniture_piece_selected(piece_id: StringName, rotation: int)
## A piece was placed (unbuilt, paid).
signal furniture_placed(placed: PlacedFurniture)
## A furniture placement was refused, with the player-facing text.
signal placement_refused(text: String)

enum Tool { SELECT, DIG, PLACE_ROOM, REMOVE, FURNITURE }

## Currently selected cell (INVALID_CELL = none).
var selected_cell := GridMath.INVALID_CELL
var _tool: Tool = Tool.SELECT
var _map: MapData
var _catalog: TileCatalog
var _config: ConstructionConfig
var _dragging: bool = false
var _clearing: bool = false # the active drag is a clear drag (secondary button)
var _drag_anchor := GridMath.INVALID_CELL
var _drag_cell := GridMath.INVALID_CELL
var _service: ConstructionService
var _room_type: StringName = &""
var _furniture_service: FurnitureService
var _furniture_registry: FurnitureRegistry
var _piece_id: StringName = &""
var _rotation: int = 0
var _hover_cell := GridMath.INVALID_CELL


## Creates a controller over a map and catalog (injected for testability).
## The construction config says what a dug cell becomes; without one, digging
## does nothing.
func _init(map: MapData, catalog: TileCatalog, config: ConstructionConfig = null, service: ConstructionService = null,
		furniture_service: FurnitureService = null, furniture_registry: FurnitureRegistry = null) -> void:
	_furniture_service = furniture_service
	_furniture_registry = furniture_registry
	_map = map
	_catalog = catalog
	_service = service
	_config = config if config != null else ConstructionConfig.new()


## Active tool.
func current_tool() -> Tool:
	return _tool


## Switches tool. Entering PLACE_ROOM with no room type chosen picks the
## first unlocked type (the Guildmaster's Table in the shipped data).
func set_tool(tool: Tool) -> void:
	if tool == _tool:
		return
	_end_drag()
	if _tool == Tool.FURNITURE:
		furniture_preview_cleared.emit()
	_tool = tool
	tool_changed.emit(tool)
	if tool == Tool.PLACE_ROOM and _room_type == &"" and _service != null:
		var ids: Array[StringName] = _service.room_catalog().unlocked_ids()
		if not ids.is_empty():
			select_room_type(ids[0])


## Chooses the room type to place and switches to the PLACE_ROOM tool.
func select_room_type(type_id: StringName) -> void:
	_end_drag()
	var changed: bool = type_id != _room_type
	_room_type = type_id
	if changed:
		room_type_selected.emit(type_id)
	set_tool(Tool.PLACE_ROOM)


## Room type that PLACE_ROOM places (&"" = none yet).
func room_type() -> StringName:
	return _room_type


## Pointer moved over a cell (INVALID_CELL when over nothing).
func hover(cell: Vector2i) -> void:
	_hover_cell = cell
	hover_changed.emit(cell)
	if _tool == Tool.FURNITURE:
		_emit_furniture_preview()


## Chooses the furniture piece to place and switches to the FURNITURE tool
## (inert and ignored when furniture is not wired). Keeps the rotation.
func select_piece(piece_id: StringName) -> void:
	if not _furniture_ready():
		return
	_piece_id = piece_id
	set_tool(Tool.FURNITURE)
	furniture_piece_selected.emit(_piece_id, _rotation)
	_emit_furniture_preview()


## Piece the FURNITURE tool places (&"" = none).
func piece() -> StringName:
	return _piece_id


## Turns the piece one 90 degree step (rotation 0-3). Only in the FURNITURE tool.
func rotate_piece() -> void:
	if _tool != Tool.FURNITURE or not _furniture_ready():
		return
	_rotation = (_rotation + 1) % 4
	furniture_piece_selected.emit(_piece_id, _rotation)
	_emit_furniture_preview()


## Current piece rotation, 0-3.
func rotation() -> int:
	return _rotation


func _furniture_ready() -> bool:
	return _furniture_service != null and _furniture_registry != null and _service != null


func _emit_furniture_preview() -> void:
	if not _furniture_ready() or _piece_id == &"" or not _map.in_bounds(_hover_cell):
		furniture_preview_cleared.emit()
		return
	var room: PlacedRoom = _service.room_at(_hover_cell)
	var room_id: int = room.id if room != null else -1
	furniture_preview.emit(_piece_id, _hover_cell, _rotation,
		_furniture_service.validate(_piece_id, room_id, _hover_cell, _rotation))


func _place_furniture(cell: Vector2i) -> void:
	if not _furniture_ready() or _piece_id == &"" or not _map.in_bounds(cell):
		return
	var room: PlacedRoom = _service.room_at(cell)
	var room_id: int = room.id if room != null else -1
	var res: FurnitureResult = _furniture_service.try_place(_piece_id, room_id, cell, _rotation)
	if res.ok:
		furniture_placed.emit(res.item)
	else:
		placement_refused.emit(res.text)
	_emit_furniture_preview()


## True while a dig drag is in progress.
func is_dragging() -> bool:
	return _dragging


## Primary button pressed on a cell: SELECT selects it, DIG starts a drag.
## Pressing off the map (INVALID_CELL) starts nothing.
func press(cell: Vector2i) -> void:
	if _clearing:
		return
	match _tool:
		Tool.SELECT:
			_select(cell)
		Tool.DIG, Tool.PLACE_ROOM:
			if _map.in_bounds(cell) and (_tool == Tool.DIG or _can_place()):
				_dragging = true
				_drag_anchor = cell
				_drag_cell = cell
				_emit_drag()
		Tool.REMOVE:
			_remove_at(cell)
		Tool.FURNITURE:
			_place_furniture(cell)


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
	if not _dragging or _clearing:
		return
	if cell != GridMath.INVALID_CELL:
		_drag_cell = cell
	var rect: Rect2i = _drag_rect()
	var placing: bool = _tool == Tool.PLACE_ROOM
	_end_drag()
	if placing:
		if _service != null:
			var result: PlacementResult = _service.try_place(_room_type, rect)
			if not result.ok:
				action_failed.emit(result.text)
		return
	if _config.dig_mode == ConstructionConfig.MODE_DESIGNATE:
		var picked: Array[Vector2i] = DigRules.diggable_cells(_map, _catalog, rect)
		if not picked.is_empty():
			designated.emit(picked)
		return
	var cells: Array[Vector2i] = DigRules.dig_rect(_map, _catalog, rect, _config.dug_kind)
	if not cells.is_empty():
		dug.emit(cells.size())


## Primary click on a cell: a press and release without movement.
func click(cell: Vector2i) -> void:
	press(cell)
	release(cell)


## Cancel (Esc, or a right-click that did not start a clear drag): abandons an active drag without digging;
## otherwise clears the selection.
func cancel() -> void:
	if _dragging:
		_end_drag()
		return
	if _tool == Tool.FURNITURE and _piece_id != &"":
		_piece_id = &""
		furniture_preview_cleared.emit()
		furniture_piece_selected.emit(_piece_id, _rotation)
		return
	_select(GridMath.INVALID_CELL)


## Secondary button (right mouse) pressed on a cell. With the DIG tool and no
## drag running it starts a clear drag; otherwise it means cancel, as before.
func press_secondary(cell: Vector2i) -> void:
	if _tool == Tool.DIG and not _dragging and _map.in_bounds(cell):
		_dragging = true
		_clearing = true
		_drag_anchor = cell
		_drag_cell = cell
		_emit_drag()
		return
	cancel()


## Secondary button released. A clear drag that moved off its first cell emits
## clear_requested with the rectangle; one that never moved is a plain
## right-click and only cancels (clears the selection). Does nothing when no
## clear drag is active.
func release_secondary(cell: Vector2i) -> void:
	if not _clearing:
		return
	if cell != GridMath.INVALID_CELL:
		_drag_cell = cell
	var rect: Rect2i = _drag_rect()
	var moved: bool = _drag_cell != _drag_anchor
	_end_drag()
	if moved:
		clear_requested.emit(rect)
	else:
		cancel()


func _drag_rect() -> Rect2i:
	return CellRect.from_cells(_drag_anchor, _drag_cell, _map.size())


func _can_place() -> bool:
	return _service != null and _room_type != &""


func _remove_at(cell: Vector2i) -> void:
	if _service == null:
		return
	if _furniture_ready():
		var item: PlacedFurniture = _furniture_registry.at_cell(cell)
		if item != null:
			var res: Dictionary = _furniture_service.try_remove(item.id)
			if not bool(res["ok"]):
				action_failed.emit(String(res["text"]))
			return
	var room: PlacedRoom = _service.room_at(cell)
	if room == null:
		return
	var outcome: Dictionary = _service.try_remove(room.id)
	if not bool(outcome["ok"]):
		action_failed.emit(String(outcome["text"]))


func _emit_drag() -> void:
	var rect: Rect2i = _drag_rect()
	if _clearing:
		clear_drag_changed.emit(rect)
		return
	if _tool == Tool.PLACE_ROOM:
		place_preview.emit(rect, _service.validate(_room_type, rect))
		return
	drag_changed.emit(rect, DigRules.count_diggable(_map, _catalog, rect))


func _end_drag() -> void:
	if not _dragging:
		return
	_dragging = false
	_clearing = false
	_drag_anchor = GridMath.INVALID_CELL
	_drag_cell = GridMath.INVALID_CELL
	drag_ended.emit()


func _select(cell: Vector2i) -> void:
	selected_cell = cell
	if cell == GridMath.INVALID_CELL:
		selection_cleared.emit()
	else:
		cell_selected.emit(CellInfo.from_map(cell, _map, _catalog))

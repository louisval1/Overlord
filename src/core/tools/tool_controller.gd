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

enum Tool { SELECT, DIG, PLACE_ROOM, REMOVE, FURNITURE, WALL, DOOR, RESIZE, TRAP, FLOOR }

## RESIZE tool: a zone was picked (-1 = none).
signal zone_picked(room_id: int)
## RESIZE drag: the dragged rectangle and what resizing to it would do (green / red).
signal resize_preview(rect: Rect2i, result: PlacementResult)
## A zone was resized (room, rectangle before, net Coin change).
signal zone_resized(room: PlacedRoom, old_rect: Rect2i, coin_delta: int)
## Delete was pressed once: press it again to confirm. Carries the refund shown.
signal delete_confirm_requested(room: PlacedRoom, coin_refund: int, supplies_refund: int)
## A zone was deleted (room, Coin refund, Supplies refund).
signal zone_deleted(room: PlacedRoom, coin_refund: int, supplies_refund: int)

var _rooms: RoomService
var _picked_room: int = -1
var _resize_handle := Vector2i.ZERO
var _delete_armed: int = -1

## WALL / DOOR tools: the edges a drag or click would build (EdgeMath edges) and
## whether every one is valid.
signal barrier_preview(edges: Array[Vector3i], ok: bool)
## The barrier preview should disappear.
signal barrier_preview_cleared
## The tier of the wall or door tool changed.
signal barrier_tier_changed(kind: StringName, tier: StringName)
## Barrier pieces were placed (count of pieces).
signal barriers_placed(count: int)

## TRAP tool: the hovered cell and whether a trap of `kind` fits (text = refusal, or "" when ok).
signal trap_preview(kind: StringName, cell: Vector2i, ok: bool, text: String)
## The trap preview should disappear.
signal trap_preview_cleared
## The trap kind of the TRAP tool changed; text is the hint with the cost.
signal trap_kind_changed(kind: StringName, text: String)
## A trap foundation was placed.
signal trap_placed(kind: StringName, cell: Vector2i)
## A trap was removed with this refund.
signal trap_removed_refund(cell: Vector2i, coin: int, supplies: int)

## FLOOR tool: floors were painted (status text with the price).
signal floor_painted(text: String)
## FLOOR tool: the floor to paint changed.
signal floor_chosen(floor_id: StringName)

var _floor_painter: FloorPainter
var _floor_id: StringName = &""
var _traps: TrapRegistry
var _trap_texts: Dictionary = {}
var _trap_index: int = 0
var _placer: BarrierPlacer
var _barrier_texts: Dictionary = {}
var _tier_index: Dictionary = {&"wall": 0, &"door": 0}
var _edge_anchor: Vector3i = EdgeMath.NONE
var _edge_last: Vector3i = EdgeMath.NONE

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
## first unlocked type (the Guildmaster's Office in the shipped data).
func set_tool(tool: Tool) -> void:
	if tool == _tool:
		return
	_end_drag()
	_delete_armed = -1
	if _tool == Tool.RESIZE:
		_pick_zone(-1)
	if _tool == Tool.FURNITURE:
		furniture_preview_cleared.emit()
	if _tool == Tool.WALL or _tool == Tool.DOOR:
		_edge_anchor = EdgeMath.NONE
		barrier_preview_cleared.emit()
	_tool = tool
	tool_changed.emit(tool)
	if tool == Tool.RESIZE and _rooms != null and _service != null:
		var current: PlacedRoom = _service.room_at(selected_cell)
		if current != null:
			_pick_zone(current.id) # Select a zone, press G: it is the picked one
	if tool == Tool.WALL or tool == Tool.DOOR:
		barrier_tier_changed.emit(barrier_kind(), tier())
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
	elif _tool == Tool.TRAP:
		_emit_trap_preview()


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
		Tool.RESIZE:
			_press_resize(cell)
		Tool.TRAP:
			_place_trap(cell)
		Tool.FLOOR:
			if _map.in_bounds(cell) and _floor_painter != null:
				_dragging = true
				_drag_anchor = cell
				_drag_cell = cell
				_emit_drag()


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
	if _tool == Tool.RESIZE:
		_release_resize()
		return
	var rect: Rect2i = _drag_rect()
	var placing: bool = _tool == Tool.PLACE_ROOM
	var painting: bool = _tool == Tool.FLOOR
	var anchor: Vector2i = _drag_anchor
	_end_drag()
	if painting:
		_paint_floor(rect, anchor)
		return
	if placing:
		if _service != null and rect.size == Vector2i.ONE and _service.room_at(rect.position) != null:
			_select(rect.position) # a click on an existing zone selects it (its furniture menu opens)
			return
		if _service != null:
			var result: PlacementResult = _service.try_place(_room_type, rect)
			if not result.ok:
				action_failed.emit(result.text)
			else:
				# A placed zone is selected at once, so its furniture menu opens with no tool hunting.
				set_tool(Tool.SELECT)
				_select(Vector2i(rect.position.x + rect.size.x / 2, rect.position.y + rect.size.y / 2))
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
	if _edge_anchor != EdgeMath.NONE:
		_edge_anchor = EdgeMath.NONE
		barrier_preview_cleared.emit()
		return
	if _tool == Tool.WALL or _tool == Tool.DOOR or _tool == Tool.TRAP:
		set_tool(Tool.SELECT) # leaving the barrier and trap tools with Esc / right-click
		return
	if _delete_armed != -1 or _picked_room != -1:
		_delete_armed = -1
		_pick_zone(-1)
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


## Wires zone editing (RESIZE tool, delete).
func bind_rooms(rooms: RoomService) -> void:
	_rooms = rooms


## The zone the RESIZE tool holds (-1 = none).
func picked_zone() -> int:
	return _picked_room


## True when Delete would target a zone (a picked zone, or a selected cell inside one).
func has_zone_target() -> bool:
	if _rooms == null or _service == null:
		return false
	return _picked_room != -1 or _service.room_at(selected_cell) != null


## Delete the picked (else selected) zone. The first call arms it and emits
## delete_confirm_requested with the refund; the second call on the same zone
## deletes it. Returns true when a zone was deleted.
func request_delete_zone() -> bool:
	if _rooms == null or _service == null:
		return false
	var room: PlacedRoom = null
	if _picked_room != -1:
		room = _rooms_registry_get(_picked_room)
	elif _service.room_at(selected_cell) != null:
		room = _service.room_at(selected_cell)
	if room == null:
		return false
	if _delete_armed != room.id:
		_delete_armed = room.id
		var back: Dictionary = _rooms.delete_refund(room.id)
		delete_confirm_requested.emit(room, int(back["coin"]), int(back["supplies"]))
		return false
	_delete_armed = -1
	var outcome: Dictionary = _rooms.delete(room.id)
	if not bool(outcome["ok"]):
		action_failed.emit(String(outcome["text"]))
		return false
	_pick_zone(-1)
	zone_deleted.emit(room, int(outcome["coin"]), int(outcome["supplies"]))
	return true


func _rooms_registry_get(id: int) -> PlacedRoom:
	return _rooms.room(id) if _rooms != null else null


func _pick_zone(room_id: int) -> void:
	if room_id != _picked_room:
		_delete_armed = -1
	_picked_room = room_id
	zone_picked.emit(room_id)


## RESIZE press: an edge or corner cell (or the cell just outside it) of the
## picked zone starts a resize drag; any other zone's cell picks that zone.
func _press_resize(cell: Vector2i) -> void:
	if _rooms == null or _service == null or not _map.in_bounds(cell):
		return
	var picked: PlacedRoom = _rooms_registry_get(_picked_room) if _picked_room != -1 else null
	if picked != null:
		var handle: Vector2i = _handle_at(picked.rect, cell)
		if handle != Vector2i.ZERO:
			_dragging = true
			_resize_handle = handle
			_drag_anchor = cell
			_drag_cell = cell
			_emit_drag()
			return
	var hit: PlacedRoom = _service.room_at(cell)
	_pick_zone(hit.id if hit != null else -1)


## Which edges a cell grabs: x -1 left / 1 right, y -1 top / 1 bottom, 0 none.
## A cell on the edge row or one tile outside it grabs it; corners grab both.
static func _handle_at(rect: Rect2i, cell: Vector2i) -> Vector2i:
	if cell.x < rect.position.x - 1 or cell.x > rect.end.x or cell.y < rect.position.y - 1 or cell.y > rect.end.y:
		return Vector2i.ZERO
	var hx: int = 0
	if cell.x <= rect.position.x:
		hx = -1
	elif cell.x >= rect.end.x - 1:
		hx = 1
	var hy: int = 0
	if cell.y <= rect.position.y:
		hy = -1
	elif cell.y >= rect.end.y - 1:
		hy = 1
	return Vector2i(hx, hy)


## The rectangle the active resize drag shows.
func _resize_rect() -> Rect2i:
	var room: PlacedRoom = _rooms_registry_get(_picked_room)
	if room == null:
		return Rect2i()
	var x0: int = room.rect.position.x
	var x1: int = room.rect.end.x
	var y0: int = room.rect.position.y
	var y1: int = room.rect.end.y
	if _resize_handle.x < 0:
		x0 = mini(_drag_cell.x, x1 - 1)
	elif _resize_handle.x > 0:
		x1 = maxi(_drag_cell.x + 1, x0 + 1)
	if _resize_handle.y < 0:
		y0 = mini(_drag_cell.y, y1 - 1)
	elif _resize_handle.y > 0:
		y1 = maxi(_drag_cell.y + 1, y0 + 1)
	return Rect2i(x0, y0, x1 - x0, y1 - y0)


func _release_resize() -> void:
	var rect: Rect2i = _resize_rect()
	var id: int = _picked_room
	_end_drag()
	if rect.size == Vector2i.ZERO or id == -1:
		return
	var room: PlacedRoom = _rooms_registry_get(id)
	if room == null or rect == room.rect:
		return
	var old: Rect2i = room.rect
	var outcome: Dictionary = _rooms.resize(id, rect)
	if bool(outcome["ok"]):
		zone_resized.emit(room, old, int(outcome["coin_delta"]))
	else:
		action_failed.emit(String(outcome["text"]))


func _drag_rect() -> Rect2i:
	return CellRect.from_cells(_drag_anchor, _drag_cell, _map.size())


func _can_place() -> bool:
	return _service != null and _room_type != &""


func _remove_at(cell: Vector2i) -> void:
	if _traps != null and _traps.has_trap(cell):
		var gone: Dictionary = _traps.remove(cell)
		if bool(gone["ok"]):
			var back: Dictionary = gone["refund"]
			trap_removed_refund.emit(cell, int(back["coin"]), int(back["supplies"]))
		return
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
	if _tool == Tool.RESIZE:
		var shown: Rect2i = _resize_rect()
		resize_preview.emit(shown, _rooms.validate_resize(_picked_room, shown))
		return
	var rect: Rect2i = _drag_rect()
	if _clearing:
		clear_drag_changed.emit(rect)
		return
	if _tool == Tool.PLACE_ROOM:
		place_preview.emit(rect, _service.validate(_room_type, rect))
		return
	if _tool == Tool.FLOOR:
		var q: Dictionary = _floor_quote(rect)
		var shown := PlacementResult.new()
		shown.ok = bool(q["ok"])
		shown.text = String(q["text"])
		shown.cost = int(q["coin"])
		shown.supplies_cost = int(q["supplies"])
		place_preview.emit(rect, shown)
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


## Wires the wall and door tools (placer) and the refusal texts (hud.json `texts`).
func bind_barriers(placer: BarrierPlacer, texts: Dictionary) -> void:
	_placer = placer
	_barrier_texts = texts


## Wires the TRAP tool (registry) and its texts (hud.json `texts`, keys `trap_*`).
func bind_traps(traps: TrapRegistry, texts: Dictionary) -> void:
	_traps = traps
	_trap_texts = texts


## Trap kind the TRAP tool places (&"" when traps are not wired).
func trap_kind() -> StringName:
	if _traps == null:
		return &""
	var kinds: Array[StringName] = _traps.catalog().placeable_kinds()
	if kinds.is_empty():
		return &""
	return kinds[clampi(_trap_index, 0, kinds.size() - 1)]


## Picks a trap kind by 0-based index. False if out of range or the TRAP tool is not active.
func set_trap_index(index: int) -> bool:
	if _tool != Tool.TRAP or _traps == null:
		return false
	if index < 0 or index >= _traps.catalog().placeable_kinds().size():
		return false
	_trap_index = index
	_announce_trap_kind()
	_emit_trap_preview()
	return true


func _announce_trap_kind() -> void:
	var kind: StringName = trap_kind()
	if kind == &"":
		return
	var cat: TrapCatalog = _traps.catalog()
	var text: String = String(_trap_texts.get("trap_hint", "%s: %d Coin, %d Supplies")) % [
		String(_trap_texts.get("trap_name_%s" % kind, kind)), cat.cost_coin(kind), cat.cost_supplies(kind)]
	trap_kind_changed.emit(kind, text)


func _emit_trap_preview() -> void:
	if _traps == null or _tool != Tool.TRAP or not _map.in_bounds(_hover_cell):
		trap_preview_cleared.emit()
		return
	var check: Dictionary = _traps.validate(trap_kind(), _hover_cell)
	trap_preview.emit(trap_kind(), _hover_cell, bool(check["ok"]), _trap_refusal(check["reason"]))


func _trap_refusal(reason: StringName) -> String:
	if reason == &"":
		return ""
	return String(_trap_texts.get("trap_refuse_%s" % reason, reason))


func _place_trap(cell: Vector2i) -> void:
	if _traps == null or not _map.in_bounds(cell):
		return
	var kind: StringName = trap_kind()
	var res: Dictionary = _traps.place(kind, cell)
	if bool(res["ok"]):
		trap_placed.emit(kind, cell)
	else:
		action_failed.emit(_trap_refusal(res["reason"]))
	_emit_trap_preview()


## &"wall" or &"door" for the active barrier tool, else &"".
func barrier_kind() -> StringName:
	if _tool == Tool.WALL:
		return &"wall"
	return &"door" if _tool == Tool.DOOR else &""


## Tier ids of the active barrier tool (empty for other tools).
func barrier_tier_ids() -> Array[StringName]:
	if _placer == null or barrier_kind() == &"":
		return [] as Array[StringName]
	return _placer.catalog().placeable_tiers(barrier_kind())


## The tier the active barrier tool builds (&"" if none).
func tier() -> StringName:
	var ids: Array[StringName] = barrier_tier_ids()
	if ids.is_empty():
		return &""
	return ids[clampi(int(_tier_index[barrier_kind()]), 0, ids.size() - 1)]


## Picks a tier by 0-based index (keys 1-5). False if out of range or no barrier tool.
func set_tier_index(index: int) -> bool:
	if _tool == Tool.TRAP:
		return set_trap_index(index)
	var ids: Array[StringName] = barrier_tier_ids()
	if index < 0 or index >= ids.size():
		return false
	_tier_index[barrier_kind()] = index
	barrier_tier_changed.emit(barrier_kind(), tier())
	_refresh_edge_preview()
	return true


## Next / previous tier (keys ] and [), wrapping.
func cycle_tier(step: int) -> void:
	if _tool == Tool.TRAP:
		if _traps != null and not _traps.catalog().placeable_kinds().is_empty():
			set_trap_index(posmod(_trap_index + step, _traps.catalog().placeable_kinds().size()))
		return
	var ids: Array[StringName] = barrier_tier_ids()
	if ids.is_empty():
		return
	set_tier_index(posmod(int(_tier_index[barrier_kind()]) + step, ids.size()))


## Primary press on an edge with the WALL or DOOR tool: starts a line.
func press_edge(e: Vector3i) -> void:
	if not _barrier_ready() or e == EdgeMath.NONE:
		return
	_edge_anchor = e
	_edge_last = e
	_refresh_edge_preview()


## Pointer over an edge (no button): shows the single-edge preview.
func hover_edge(e: Vector3i) -> void:
	if not _barrier_ready():
		return
	_edge_last = e
	_refresh_edge_preview()


## Pointer moved to another edge with the button held.
func drag_edge(e: Vector3i) -> void:
	if _edge_anchor == EdgeMath.NONE or e == _edge_last:
		return
	_edge_last = e
	_refresh_edge_preview()


## Primary release: places everything the preview showed.
func release_edge(e: Vector3i) -> void:
	if _edge_anchor == EdgeMath.NONE:
		return
	if e != EdgeMath.NONE:
		_edge_last = e
	var edges: Array[Vector3i] = _edges_for(_edge_anchor, _edge_last)
	_edge_anchor = EdgeMath.NONE
	barrier_preview_cleared.emit()
	var kind: StringName = barrier_kind()
	var placed: int = 0
	var failure: StringName = &""
	if kind == &"door" and _placer.catalog().leaves(kind, tier()) == 2:
		if edges.size() == 2:
			var res: Dictionary = _placer.place_double(tier(), EdgeMath.cell_a(edges[0]), EdgeMath.cell_b(edges[0]),
				EdgeMath.cell_a(edges[1]), EdgeMath.cell_b(edges[1]))
			placed = 1 if bool(res["ok"]) else 0
			failure = res["reason"]
		else:
			failure = &"double_needs_two"
	else:
		for edge: Vector3i in edges:
			var one: Dictionary = _placer.place(kind, tier(), EdgeMath.cell_a(edge), EdgeMath.cell_b(edge))
			if bool(one["ok"]):
				placed += 1
			elif failure == &"":
				failure = one["reason"]
	if placed > 0:
		barriers_placed.emit(placed)
	if failure != &"":
		action_failed.emit(String(_barrier_texts.get("barrier_refuse_%s" % failure, failure)))


## Press and release on one edge.
func click_edge(e: Vector3i) -> void:
	press_edge(e)
	release_edge(e)


## Removes the barrier on an edge (refund rules). False if there is none.
func remove_edge(e: Vector3i) -> bool:
	if _placer == null or e == EdgeMath.NONE:
		return false
	return bool(_placer.remove_at(EdgeMath.cell_a(e), EdgeMath.cell_b(e))["ok"])


func _barrier_ready() -> bool:
	return _placer != null and (_tool == Tool.WALL or _tool == Tool.DOOR)


## Edges a line from `anchor` to `last` builds: a wall line, one door, or two
## parallel edges for a double door (the dragged pair, else the first free pair).
func _edges_for(anchor: Vector3i, last: Vector3i) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	if barrier_kind() == &"wall":
		return EdgeMath.line(anchor, last)
	if _placer.catalog().leaves(&"door", tier()) != 2:
		out.append(anchor)
		return out
	var pairs: Array = []
	if last != anchor and last.z == anchor.z and EdgeMath.line(anchor, last).size() == 2:
		pairs.append([anchor, last] as Array[Vector3i])
	pairs.append([anchor, EdgeMath.next_along(anchor, 1)] as Array[Vector3i])
	pairs.append([EdgeMath.next_along(anchor, -1), anchor] as Array[Vector3i])
	for pair: Array[Vector3i] in pairs:
		if bool(_placer.validate_double(tier(), EdgeMath.cell_a(pair[0]), EdgeMath.cell_b(pair[0]),
				EdgeMath.cell_a(pair[1]), EdgeMath.cell_b(pair[1]))["ok"]):
			return pair
	return pairs[0]


func _refresh_edge_preview() -> void:
	if not _barrier_ready() or _edge_last == EdgeMath.NONE:
		return
	var edges: Array[Vector3i] = _edges_for(_edge_anchor if _edge_anchor != EdgeMath.NONE else _edge_last, _edge_last)
	var ok: bool = not edges.is_empty()
	if barrier_kind() == &"wall":
		for edge: Vector3i in edges:
			ok = ok and bool(_placer.validate(&"wall", tier(), EdgeMath.cell_a(edge), EdgeMath.cell_b(edge))["ok"])
	elif edges.size() == 2:
		ok = bool(_placer.validate_double(tier(), EdgeMath.cell_a(edges[0]), EdgeMath.cell_b(edges[0]),
			EdgeMath.cell_a(edges[1]), EdgeMath.cell_b(edges[1]))["ok"])
	else:
		ok = bool(_placer.validate(&"door", tier(), EdgeMath.cell_a(edges[0]), EdgeMath.cell_b(edges[0]))["ok"])
	barrier_preview.emit(edges, ok)


func _select(cell: Vector2i) -> void:
	selected_cell = cell
	if cell == GridMath.INVALID_CELL:
		selection_cleared.emit()
	else:
		cell_selected.emit(CellInfo.from_map(cell, _map, _catalog))


## Wires the FLOOR tool.
func bind_floors(painter: FloorPainter) -> void:
	_floor_painter = painter
	var ids: Array[StringName] = painter.catalog().ids()
	if _floor_id == &"" and not ids.is_empty():
		_floor_id = ids[0]


## Chooses the floor the FLOOR tool paints and switches to the tool.
func select_floor(floor_id: StringName) -> void:
	if _floor_painter == null or not _floor_painter.catalog().has_floor(floor_id):
		return
	_floor_id = floor_id
	floor_chosen.emit(floor_id)
	set_tool(Tool.FLOOR)


func floor_id() -> StringName:
	return _floor_id


## The zone under the rectangle's anchor and the part of the rectangle inside it.
func _floor_target(rect: Rect2i, anchor: Vector2i) -> Dictionary:
	var room: PlacedRoom = _service.room_at(anchor) if _service != null else null
	var cells: Array[Vector2i] = []
	if room != null:
		for y: int in range(rect.position.y, rect.end.y):
			for x: int in range(rect.position.x, rect.end.x):
				var c := Vector2i(x, y)
				if room.rect.has_point(c):
					cells.append(c)
	return {"room": room, "cells": cells}


func _floor_quote(rect: Rect2i) -> Dictionary:
	var t: Dictionary = _floor_target(rect, _drag_anchor)
	if t["room"] == null:
		return {"ok": false, "text": "Start on a finished room.", "coin": 0, "supplies": 0}
	return _floor_painter.quote(t["room"], t["cells"], _floor_id)


func _paint_floor(rect: Rect2i, anchor: Vector2i) -> void:
	var t: Dictionary = _floor_target(rect, anchor)
	if t["room"] == null:
		action_failed.emit("Start on a finished room.")
		return
	var r: Dictionary = _floor_painter.paint(t["room"], t["cells"], _floor_id)
	if bool(r["ok"]):
		floor_painted.emit("%s on %d tiles: %d Coin, %d Supplies." % [_floor_painter.catalog().display_name(_floor_id),
			(r["changed"] as Array).size(), int(r["coin"]), int(r["supplies"])])
	else:
		action_failed.emit(String(r["text"]))

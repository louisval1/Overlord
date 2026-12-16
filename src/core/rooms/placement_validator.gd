class_name PlacementValidator
extends RefCounted
## Room placement rules (design-bible section 4). First failure wins, in this
## order: unknown_type, locked, out_of_bounds, not_dug, overlap,
## blocked_by_worker, too_small,
## table_exists, no_table, not_connected, cannot_afford, cannot_afford_supplies.


## ignore_room_id >= 0 validates RESIZING that room: its own tiles do not count
## as overlap, the unique-type rule skips it, and only the new tiles are charged
## and checked for workers (RoomService).
## Validates placing a room of type_id on rect. "Dug floor" means any
## non-solid tile kind. Never mutates anything.
static func validate(type_id: StringName, rect: Rect2i, map: MapData, tile_catalog: TileCatalog,
		room_catalog: RoomCatalog, registry: RoomRegistry, wallet: Wallet,
		worker_cells: Array[Vector2i] = [], ignore_room_id: int = -1) -> PlacementResult:
	var area: Rect2i = rect.abs()
	var cells: Array[Vector2i] = RoomCells.of(area)
	var result := PlacementResult.new()
	if not room_catalog.has_type(type_id):
		return _fail(result, room_catalog, &"unknown_type")
	var own: PlacedRoom = registry.get_room(ignore_room_id) if ignore_room_id >= 0 else null
	var charged: int = area.get_area()
	if own != null:
		charged = 0
		for cell: Vector2i in cells:
			if not own.rect.has_point(cell):
				charged += 1
	result.cost = room_catalog.cost_per_tile(type_id) * charged
	result.supplies_cost = room_catalog.supplies_per_tile(type_id) * charged
	if not room_catalog.is_unlocked(type_id):
		return _fail(result, room_catalog, &"locked")
	var outside: Array[Vector2i] = []
	var undug: Array[Vector2i] = []
	var occupied: Array[Vector2i] = []
	for cell: Vector2i in cells:
		if not map.in_bounds(cell):
			outside.append(cell)
		elif tile_catalog.is_solid(map.get_kind(cell)):
			undug.append(cell)
		if registry.is_occupied(cell) and registry.room_at(cell) != own:
			occupied.append(cell)
	if cells.is_empty() or not outside.is_empty():
		result.bad_cells = outside
		return _fail(result, room_catalog, &"out_of_bounds")
	if not undug.is_empty():
		result.bad_cells = undug
		return _fail(result, room_catalog, &"not_dug")
	if not occupied.is_empty():
		result.bad_cells = occupied
		return _fail(result, room_catalog, &"overlap")
	var stood_on: Array[Vector2i] = []
	for cell: Vector2i in worker_cells:
		if area.has_point(cell) and (own == null or not own.rect.has_point(cell)):
			stood_on.append(cell)
	if not stood_on.is_empty():
		result.bad_cells = stood_on
		return _fail(result, room_catalog, &"blocked_by_worker")
	var min_size: Vector2i = room_catalog.min_size(type_id)
	var fits: bool = (area.size.x >= min_size.x and area.size.y >= min_size.y) \
		or (area.size.x >= min_size.y and area.size.y >= min_size.x)
	if not fits:
		return _fail(result, room_catalog, &"too_small", [min_size.x, min_size.y])
	var max_size: Vector2i = room_catalog.max_size(type_id)
	if max_size != Vector2i.ZERO:
		var within: bool = (area.size.x <= max_size.x and area.size.y <= max_size.y) \
			or (area.size.x <= max_size.y and area.size.y <= max_size.x)
		if not within:
			return _fail(result, room_catalog, &"too_big", [max_size.x, max_size.y])
	var cc_id: StringName = room_catalog.command_center_id()
	if room_catalog.is_unique(type_id) and registry.count_of_type(type_id) > (1 if own != null and own.type_id == type_id else 0):
		return _fail(result, room_catalog, &"table_exists")
	if type_id != cc_id:
		# GT-03 choice: a foundation Table counts as existing for no_table and
		# the connectivity seeds, so rooms can be planned before it is built.
		var centers: Array[PlacedRoom] = registry.rooms_of_type(cc_id)
		if centers.is_empty():
			return _fail(result, room_catalog, &"no_table")
		var seeds: Array[Vector2i] = []
		for center: PlacedRoom in centers:
			seeds.append_array(center.cells())
		if not Connectivity.is_linked(map, tile_catalog, cells, seeds):
			return _fail(result, room_catalog, &"not_connected")
	if not wallet.can_afford(result.cost):
		return _fail(result, room_catalog, &"cannot_afford", [result.cost])
	if not wallet.can_afford_supplies(result.supplies_cost):
		return _fail(result, room_catalog, &"cannot_afford_supplies", [result.supplies_cost])
	result.ok = true
	return result


static func _fail(result: PlacementResult, catalog: RoomCatalog, reason: StringName, params: Array = []) -> PlacementResult:
	result.ok = false
	result.reason = reason
	result.text = catalog.reason_text(reason, params)
	return result

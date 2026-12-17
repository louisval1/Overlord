class_name RoomCatalog
extends RefCounted
## Room type definitions loaded from assets/data/rooms.json (design-bible
## section 4). Pure data. Unknown ids get safe fallbacks.

const PATH := "res://assets/data/rooms.json"

var _types: Dictionary = {}
var _texts: Dictionary = {}
var _command_center_id: StringName = &""
var _furniture: FurnitureRegistry
var _furniture_catalog: FurnitureCatalog

## Emitted when furniture was added, removed or built, so stores that sum
## furniture `adds` (Supplies cap, stations, lamps) can recompute.
signal furniture_changed


## Builds a catalog from JSON text. Returns null and pushes an error if invalid.
static func from_json_text(text: String) -> RoomCatalog:
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY or not (parsed as Dictionary).has("types"):
		push_error("RoomCatalog: JSON has no 'types' object")
		return null
	var data: Dictionary = parsed
	var catalog := RoomCatalog.new()
	var types: Dictionary = data["types"]
	for id: String in types:
		catalog._types[StringName(id)] = types[id]
	catalog._texts = data.get("reason_texts", {})
	catalog._command_center_id = StringName(String(data.get("command_center_id", "")))
	return catalog


## Loads a catalog from a res:// or user:// path.
static func load_file(path: String = PATH) -> RoomCatalog:
	return from_json_text(FileAccess.get_file_as_string(path))


## All type ids, in file order.
func type_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: StringName in _types:
		ids.append(id)
	return ids


## Ids of the types that are currently unlocked.
func unlocked_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: StringName in _types:
		if is_unlocked(id):
			ids.append(id)
	return ids


## True if the catalog defines this type.
func has_type(id: StringName) -> bool:
	return _types.has(id)


## True if the type exists and is unlocked.
func is_unlocked(id: StringName) -> bool:
	return bool(_def(id).get("unlocked", false))


## The zone's default floor id (free), &"" when the type names none.
func default_floor(id: StringName) -> StringName:
	return StringName(String(_def(id).get("default_floor", "")))


## Floor ids this zone type does not take.
func blocked_floors(id: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for f: Variant in _def(id).get("blocked_floors", []):
		out.append(StringName(String(f)))
	return out


## Makes a zone type buildable (a finished research project).
func set_unlocked(id: StringName) -> void:
	if _types.has(id):
		(_types[id] as Dictionary)["unlocked"] = true
		furniture_changed.emit() # views refresh their lists


## Unlock tier of the type (0 = from the start).
func tier_of(id: StringName) -> int:
	return int(_def(id).get("tier", 0))


## Player-facing name; the id itself for unknown types.
func display_name(id: StringName) -> String:
	return String(_def(id).get("display_name", String(id)))


## Cost per tile in funds (0 for unknown types).
func cost_per_tile(id: StringName) -> int:
	return int(_def(id).get("cost_per_tile", 0))


## Supplies per tile paid on placement (0 for unknown types or when absent).
func supplies_per_tile(id: StringName) -> int:
	return maxi(int(_def(id).get("supplies_per_tile", 0)), 0)


## Minimum size as an orientation-free pair (0, 0 for unknown types).
## Largest allowed [w, d] (orientation-free), or Vector2i.ZERO when unlimited.
func max_size(id: StringName) -> Vector2i:
	var pair: Array = _def(id).get("max_size", [0, 0])
	return Vector2i(int(pair[0]), int(pair[1]))


func min_size(id: StringName) -> Vector2i:
	var pair: Array = _def(id).get("min_size", [0, 0])
	if pair.size() != 2:
		return Vector2i.ZERO
	return Vector2i(int(pair[0]), int(pair[1]))


## Placeholder colour of the type (charcoal for unknown types or bad values).
func color_of(id: StringName) -> Color:
	return Color.from_string(String(_def(id).get("color", "")), Color("#2B2D31"))


## True if only one room of this type may exist.
func is_unique(id: StringName) -> bool:
	return bool(_def(id).get("unique", false))


## True if the room may be removed (unknown types: false).
func is_removable(id: StringName) -> bool:
	return bool(_def(id).get("removable", false))


## True if units may walk through rooms of this type (default true; set
## "walkable": false on a type in rooms.json to block it).
func is_walkable(id: StringName) -> bool:
	return bool(_def(id).get("walkable", true))


## Id of the Guildmaster's Office type.
func command_center_id() -> StringName:
	return _command_center_id


## Player-facing text for a failure reason; "%d" placeholders are filled from
## params. Unknown reasons give the reason code itself.
func reason_text(reason: StringName, params: Array = []) -> String:
	var template: String = String(_texts.get(String(reason), String(reason)))
	if params.is_empty():
		return template
	return template % params


## Tiles per seat or bed (rooms.json "tiles_per_slot", default 2; M4 spec 6).
func tiles_per_slot(id: StringName) -> int:
	return maxi(int(_def(id).get("tiles_per_slot", 2)), 1)


## One plain-English line saying what the room does and needs ("" if none).
func purpose(id: StringName) -> String:
	return String(_def(id).get("purpose", ""))


## "Adds by furniture" sentence of the type ("" if none), plain data text.
func size_rule(id: StringName) -> String:
	return String(_def(id).get("size_rule", ""))


## Station block of the type (rooms.json "station"): {job_type, resource,
## shift_seconds, yield_per_shift}. Station count and cells come from furniture. Empty if the type has
## no valid station.
func station_of(id: StringName) -> Dictionary:
	var raw: Variant = _def(id).get("station")
	if typeof(raw) != TYPE_DICTIONARY:
		return {}
	var d: Dictionary = raw
	var job_type := StringName(String(d.get("job_type", "")))
	var resource := StringName(String(d.get("resource", "")))
	if job_type == &"" or (resource != &"supplies" and resource != &"research"):
		return {}
	return {
		"job_type": job_type,
		"resource": resource,
		"shift_seconds": maxf(float(d.get("shift_seconds", 30.0)), 0.0),
		"yield_per_shift": maxi(int(d.get("yield_per_shift", 1)), 0),
	}


## What the room's slots are called ("Beds", "Seats"); "" when it has none.
func slot_label(id: StringName) -> String:
	return String(_def(id).get("slot_label", ""))


## Art block of the type: {floor: String, footprint: Vector2}. Props come only
## from furniture. Empty when the type has no valid art block.
func art_of(id: StringName) -> Dictionary:
	var art: Variant = _def(id).get("art")
	if typeof(art) != TYPE_DICTIONARY:
		return {}
	var fp: Variant = (art as Dictionary).get("footprint")
	var floor_path: String = String((art as Dictionary).get("floor", ""))
	if floor_path.is_empty() or typeof(fp) != TYPE_ARRAY or (fp as Array).size() != 2 \
			or float(fp[0]) <= 0.0 or float(fp[1]) <= 0.0:
		return {}
	return {
		"floor": floor_path,
		"footprint": Vector2(float(fp[0]), float(fp[1])),
	}


## Binds the furniture that supplies beds and seats (Z4, design/zones-and-furniture.md
## section 4). Without it slot_cells() is empty.
func bind_furniture(registry: FurnitureRegistry, catalog: FurnitureCatalog) -> void:
	_furniture = registry
	_furniture_catalog = catalog
	registry.furniture_added.connect(func(_i: PlacedFurniture) -> void: furniture_changed.emit())
	registry.furniture_removed.connect(func(_i: PlacedFurniture) -> void: furniture_changed.emit())
	registry.furniture_built.connect(func(_i: PlacedFurniture) -> void: furniture_changed.emit())


## What the room type's slots count in furniture "adds" ("beds", "seats"); "" = no slots.
func slot_key(id: StringName) -> StringName:
	return StringName(String(_def(id).get("slot_key", "")))


## True if the piece is solid (units cannot stand in it).
func is_solid_piece(piece_id: StringName) -> bool:
	if _furniture_catalog == null:
		return false
	var piece: FurniturePiece = _furniture_catalog.get_piece(piece_id)
	return piece != null and piece.solid


## Bed/seat cells of a room, from BUILT furniture only, in placement order. A piece
## adding N of the slot key gives its first N cells (bunk: 2 beds on its two cells;
## trestle table or bench: 2 seats on its 2 cells). Empty for incomplete rooms,
## types without a slot_key, zones whose required pieces are not all built, and
## when no furniture is bound.
func slot_cells(room: PlacedRoom) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var key: StringName = slot_key(room.type_id)
	if key == &"" or _furniture == null or _furniture_catalog == null or not room.is_complete():
		return out
	if missing_required(room) != null:
		return out # a required piece is missing or not built yet: the zone does nothing
	var items: Array[PlacedFurniture] = _furniture.by_room(room.id)
	for item: PlacedFurniture in items:
		var piece: FurniturePiece = _furniture_catalog.get_piece(item.piece_id)
		if not item.built or piece == null:
			continue
		var cells: Array[Vector2i] = item.cells()
		for i: int in mini(int(piece.adds.get(String(key), 0)), cells.size()):
			if piece.solid:
				# A solid piece (a table) cannot be stood in: its seat is a free tile beside it.
				var seat: Vector2i = _free_neighbour(room, items, cells, out)
				if seat != GridMath.INVALID_CELL:
					out.append(seat) # no free tile beside the piece: no seat
			else:
				out.append(cells[i])
	return out


## Recreation points per second the piece serving `cell` gives (its `recreation_per_minute` / 60);
## `fallback` when no piece with that key serves the cell.
func recreation_rate_at(room: PlacedRoom, cell: Vector2i, fallback: float) -> float:
	if _furniture == null or _furniture_catalog == null:
		return fallback
	for item: PlacedFurniture in _furniture.by_room(room.id):
		var piece: FurniturePiece = _furniture_catalog.get_piece(item.piece_id)
		if not item.built or piece == null or float(piece.data.get("recreation_per_minute", 0.0)) <= 0.0:
			continue
		for c: Vector2i in item.cells():
			if c == cell or (piece.solid and absi(c.x - cell.x) + absi(c.y - cell.y) == 1):
				return float(piece.data["recreation_per_minute"]) / 60.0
	return fallback


## Largest numeric `key` (from the piece data, e.g. light_radius) among the BUILT pieces of a working
## room within `radius_key` cells (Chebyshev) of `cell`; 0 when none. For key "light_radius" the piece's own radius is the reach.
func light_at(room: PlacedRoom, cell: Vector2i) -> int:
	if _furniture == null or _furniture_catalog == null or not is_working(room):
		return 0
	var best: int = 0
	for item: PlacedFurniture in _furniture.by_room(room.id):
		var piece: FurniturePiece = _furniture_catalog.get_piece(item.piece_id)
		if not item.built or piece == null:
			continue
		var radius: int = int(piece.data.get("light_radius", 0))
		if radius <= 0:
			continue
		for c: Vector2i in item.cells():
			if maxi(absi(c.x - cell.x), absi(c.y - cell.y)) <= radius:
				best = maxi(best, radius)
	return best


## Sum of a numeric piece-data key (loyalty_points ...) over the BUILT pieces of a working room.
func data_sum(room: PlacedRoom, key: String) -> int:
	if not is_working(room):
		return 0
	var total: int = 0
	for item: PlacedFurniture in _furniture.by_room(room.id):
		var piece: FurniturePiece = _furniture_catalog.get_piece(item.piece_id)
		if item.built and piece != null:
			total += int(piece.data.get(key, 0))
	return total


## Step noise change (rugs: -1) of a BUILT piece standing on `cell`; 0 when none.
func step_noise_delta_at(room: PlacedRoom, cell: Vector2i) -> int:
	if _furniture == null or _furniture_catalog == null or not is_working(room):
		return 0
	var item: PlacedFurniture = _furniture.at_cell(cell)
	if item == null or not item.built:
		return 0
	var piece: FurniturePiece = _furniture_catalog.get_piece(item.piece_id)
	return int(piece.data.get("step_noise_delta", 0)) if piece != null else 0


## A tile of `room` next to a solid piece that holds no furniture and is not already a slot
## (INVALID_CELL when the zone has no free tile beside it).
func _free_neighbour(room: PlacedRoom, items: Array[PlacedFurniture], piece_cells: Array[Vector2i],
		taken: Array[Vector2i]) -> Vector2i:
	var blocked: Dictionary = {}
	for other: PlacedFurniture in items:
		for c: Vector2i in other.cells():
			blocked[c] = true
	for c: Vector2i in piece_cells:
		for step: Vector2i in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
			var n: Vector2i = c + step
			if room.rect.has_point(n) and not blocked.has(n) and not taken.has(n):
				return n
	return GridMath.INVALID_CELL


## First required piece of the room's zone type that is not BUILT in the room
## (null when all are built, or when no furniture is bound). Z5: a zone with a
## missing required piece does nothing.
func missing_required(room: PlacedRoom) -> FurniturePiece:
	if _furniture == null or _furniture_catalog == null:
		return null
	var items: Array[PlacedFurniture] = _furniture.by_room(room.id)
	for req: FurniturePiece in _furniture_catalog.required_for_zone(room.type_id):
		var have: bool = false
		for item: PlacedFurniture in items:
			have = have or (item.built and item.piece_id == req.id)
		if not have:
			return req
	return null


## Number of BUILT pieces in the room whose `adds` has a positive `key` (bunks for
## "beds", chests for "supplies_cap"). 0 when no furniture is bound.
func furniture_count(room: PlacedRoom, key: String) -> int:
	if _furniture == null or _furniture_catalog == null:
		return 0
	var n: int = 0
	for item: PlacedFurniture in _furniture.by_room(room.id):
		var piece: FurniturePiece = _furniture_catalog.get_piece(item.piece_id)
		if item.built and piece != null and int(piece.adds.get(key, 0)) > 0:
			n += 1
	return n


## Built furniture of a room grouped by piece type, in first-placed order:
## [{"id": StringName, "name": String, "count": int, "adds": Dictionary}] where adds
## is the per-piece adds of the type. Ghosts (unbuilt pieces) are not listed.
func furniture_breakdown(room: PlacedRoom) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _furniture == null or _furniture_catalog == null:
		return out
	var index: Dictionary = {}
	for item: PlacedFurniture in _furniture.by_room(room.id):
		var piece: FurniturePiece = _furniture_catalog.get_piece(item.piece_id)
		if not item.built or piece == null:
			continue
		if index.has(piece.id):
			out[index[piece.id]]["count"] += 1
		else:
			index[piece.id] = out.size()
			out.append({"id": piece.id, "name": piece.display_name, "count": 1, "adds": piece.adds})
	return out


## Tiles covered by furniture in the room, ghosts included (the "Space" line).
func furniture_tiles(room: PlacedRoom) -> int:
	if _furniture == null:
		return 0
	var n: int = 0
	for item: PlacedFurniture in _furniture.by_room(room.id):
		n += item.rect().get_area()
	return n


## Word for the slot pieces in the panel ("bunks"); "" = none.
func slot_piece_word(id: StringName) -> String:
	return String(_def(id).get("slot_piece_word", ""))


## True if the room is complete and has every required piece built.
func is_working(room: PlacedRoom) -> bool:
	return _furniture != null and _furniture_catalog != null and room.is_complete() \
		and missing_required(room) == null


## Sum of a furniture `adds` key ("supplies_cap", "stations", "lamps", ...) over
## the BUILT pieces of a working room; 0 otherwise.
func furniture_sum(room: PlacedRoom, key: String) -> int:
	if not is_working(room):
		return 0
	var total: int = 0
	for item: PlacedFurniture in _furniture.by_room(room.id):
		var piece: FurniturePiece = _furniture_catalog.get_piece(item.piece_id)
		if item.built and piece != null:
			total += maxi(int(piece.adds.get(key, 0)), 0)
	return total


## Station work cells of a working room: each built piece's "stations" units get one cell (one job
## slot per cell). A walkable piece is worked on its own first cell; a solid piece (chest, desk) cannot
## be stood in, so it is worked from a free tile beside it (none free: no station).
func station_cells(room: PlacedRoom) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if not is_working(room):
		return out
	var items: Array[PlacedFurniture] = _furniture.by_room(room.id)
	for item: PlacedFurniture in items:
		var piece: FurniturePiece = _furniture_catalog.get_piece(item.piece_id)
		if not item.built or piece == null or int(piece.adds.get("stations", 0)) <= 0:
			continue
		var cell: Vector2i = item.origin
		if piece.solid:
			cell = _free_neighbour(room, items, item.cells(), out)
		if cell != GridMath.INVALID_CELL and not out.has(cell):
			out.append(cell)
	return out


func _def(id: StringName) -> Dictionary:
	return _types.get(id, {})

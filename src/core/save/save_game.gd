class_name SaveGame
extends RefCounted
## Versioned save of the base, economy and crew (M8). `capture` turns the live systems
## into a plain Dictionary (JSON-safe); `apply` puts one back onto a FRESH game: the
## registries are empty, so nothing has to be removed first, and every signal the views
## and job creators listen to fires as the pieces come back.
##
## Saved: map, zones (with build progress), furniture, walls and doors, dig marks, Coin and
## Supplies, the clock, and crew with their needs. NOT saved: other jobs in progress (build
## jobs come back from the zones), intruders and captives, orders, training, door
## timers. The game refuses to save while an intruder is on the map.

const VERSION := 1

## Systems to read or write. Keys: map, rooms, furniture, furniture_catalog, barriers,
## wallet, clock, roster.
var _ctx: Dictionary


func _init(context: Dictionary) -> void:
	_ctx = context


## Painted floors of a room as "x,y" -> floor id (JSON-safe).
static func _floors_out(floors: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for cell: Vector2i in floors:
		out["%d,%d" % [cell.x, cell.y]] = String(floors[cell])
	return out


static func _floors_in(saved: Dictionary, into: Dictionary) -> void:
	for key: String in saved:
		var xy: PackedStringArray = key.split(",")
		if xy.size() == 2:
			into[Vector2i(int(xy[0]), int(xy[1]))] = StringName(String(saved[key]))


## The save as a Dictionary.
func capture() -> Dictionary:
	var map: MapData = _ctx["map"]
	var rooms: Array = []
	for room: PlacedRoom in (_ctx["rooms"] as RoomRegistry).rooms():
		rooms.append({"id": room.id, "type": String(room.type_id),
			"x": room.rect.position.x, "y": room.rect.position.y, "w": room.rect.size.x, "h": room.rect.size.y,
			"price": room.price_paid, "supplies": room.supplies_paid, "built": room.built_tiles,
			"floors": _floors_out(room.floors), "pending_floors": _floors_out(room.pending_floors)})
	var furniture: Array = []
	for item: PlacedFurniture in (_ctx["furniture"] as FurnitureRegistry).all():
		furniture.append({"id": item.id, "piece": String(item.piece_id), "room": item.room_id,
			"x": item.origin.x, "y": item.origin.y, "rot": item.rotation, "built": item.built,
			"coin": item.coin_paid, "supplies": item.supplies_paid})
	var barriers: Array = []
	for rec: BarrierRecord in (_ctx["barriers"] as BarrierRegistry).all():
		barriers.append({"id": rec.id, "ax": rec.cell_a.x, "ay": rec.cell_a.y, "bx": rec.cell_b.x, "by": rec.cell_b.y,
			"kind": String(rec.kind), "tier": String(rec.tier), "state": String(rec.state), "hp": rec.hp,
			"mode": String(rec.mode), "roles": rec.roles.map(func(r: StringName) -> String: return String(r)),
			"leaf": rec.leaf, "group": rec.group_id, "built": rec.built, "crew_may_unbar": rec.crew_may_unbar,
			"found": rec.found})
	var crew: Array = []
	for m: StaffMember in (_ctx["roster"] as StaffRoster).members():
		crew.append({"id": m.id, "name": m.name, "role": String(m.role), "x": m.cell.x, "y": m.cell.y,
			"skill": m.skill, "owed": m.owed, "days_late": m.days_late, "food": m.food, "rest": m.rest,
			"recreation": m.recreation, "loyalty": m.loyalty, "informer": m.informer})
	var dig_marks: Array = []
	if _ctx.has("board"):
		var board: JobBoard = _ctx["board"]
		for job: Job in board.with_status(Job.OPEN) + board.with_status(Job.CLAIMED):
			if job.kind != &"":
				dig_marks.append([job.cell.x, job.cell.y])
	var wallet: Wallet = _ctx["wallet"]
	var clock: SimClock = _ctx["clock"]
	return {"version": VERSION, "map": map.to_dict(), "rooms": rooms, "furniture": furniture,
		"barriers": barriers, "crew": crew, "dig_marks": dig_marks,
		"wallet": {"funds": wallet.funds, "supplies": wallet.supplies},
		"clock": {"ticks": clock.total_ticks(), "speed": clock.speed()},
		"research": (_ctx["research"] as ResearchService).capture() if _ctx.has("research") else {}}


## Applies a save onto a fresh game. Returns {ok, text}; on a bad file nothing is changed.
func apply(data: Dictionary) -> Dictionary:
	if int(data.get("version", -1)) != VERSION:
		return {"ok": false, "text": "This save is from a different version of the game."}
	var saved_map: MapData = MapData.from_dict(data.get("map", {}))
	var map: MapData = _ctx["map"]
	if saved_map == null or saved_map.size() != map.size():
		return {"ok": false, "text": "This save does not match the map."}
	_apply_map(map, saved_map)
	var rooms: RoomRegistry = _ctx["rooms"]
	for r: Dictionary in data.get("rooms", []):
		rooms.restore_room(int(r["id"]), StringName(r["type"]),
			Rect2i(int(r["x"]), int(r["y"]), int(r["w"]), int(r["h"])), int(r["price"]), int(r["supplies"]), int(r["built"]))
		_drop_built_tile_jobs(rooms.get_room(int(r["id"])))
		var saved_floors: Dictionary = r.get("floors", {})
		var saved_pending: Dictionary = r.get("pending_floors", {})
		var loaded: PlacedRoom = rooms.get_room(int(r["id"]))
		_floors_in(saved_floors, loaded.floors)
		_floors_in(saved_pending, loaded.pending_floors)
		if _ctx.has("floor_painter") and not (saved_floors.is_empty() and saved_pending.is_empty()):
			var painter: FloorPainter = _ctx["floor_painter"]
			painter.floors_changed.emit(loaded)
			painter.resume(loaded)
	var furniture: FurnitureRegistry = _ctx["furniture"]
	var catalog: FurnitureCatalog = _ctx["furniture_catalog"]
	for f: Dictionary in data.get("furniture", []):
		var piece: FurniturePiece = catalog.get_piece(StringName(f["piece"]))
		if piece != null:
			furniture.restore(int(f["id"]), piece, int(f["room"]), Vector2i(int(f["x"]), int(f["y"])),
				int(f["rot"]), bool(f["built"]), int(f["coin"]), int(f["supplies"]))
	var barriers: BarrierRegistry = _ctx["barriers"]
	for b: Dictionary in data.get("barriers", []):
		barriers.restore(b)
	var roster: StaffRoster = _ctx["roster"]
	for c: Dictionary in data.get("crew", []):
		roster.restore_member(c)
	if _ctx.has("board") and _ctx.has("jobs_config") and _ctx.has("tile_catalog"):
		var marks: Array[Vector2i] = []
		for m: Variant in data.get("dig_marks", []):
			marks.append(Vector2i(int((m as Array)[0]), int((m as Array)[1])))
		JobDesignation.designate(_ctx["board"], map, _ctx["tile_catalog"], _ctx["jobs_config"], marks)
	var w: Dictionary = data.get("wallet", {})
	(_ctx["wallet"] as Wallet).restore(int(w.get("funds", 0)), int(w.get("supplies", 0)))
	if _ctx.has("research") and data.has("research"):
		(_ctx["research"] as ResearchService).restore(data["research"])
	var k: Dictionary = data.get("clock", {})
	(_ctx["clock"] as SimClock).restore(int(k.get("ticks", 0)), int(k.get("speed", 1)))
	return {"ok": true, "text": "Loaded."}


## Makes `map` match `saved`: kinds first (cell_changed fires so views and navigation follow), then the extras.
## BuildJobs posts a job per tile for an unfinished room; the tiles already built need none.
func _drop_built_tile_jobs(room: PlacedRoom) -> void:
	if room == null or room.built_tiles <= 0 or room.is_complete() or not _ctx.has("board"):
		return
	var board: JobBoard = _ctx["board"]
	var to_drop: int = room.built_tiles
	for cell: Vector2i in room.cells():
		if to_drop <= 0:
			break
		var job: Job = board.active_job_at(cell)
		if job != null and job.type_id == BuildJobs.TYPE_ID:
			board.cancel(job.id)
			to_drop -= 1


func _apply_map(map: MapData, saved: MapData) -> void:
	for y: int in map.height:
		for x: int in map.width:
			var cell := Vector2i(x, y)
			if map.get_kind(cell) != saved.get_kind(cell):
				map.set_kind(cell, saved.get_kind(cell))
			map.set_level(cell, saved.get_level(cell))
			map.set_wet(cell, saved.get_wet(cell))
			map.set_support(cell, saved.get_support(cell))
			map.set_hidden(cell, saved.is_hidden(cell))
			map.set_fittings(cell, saved.get_fittings(cell))

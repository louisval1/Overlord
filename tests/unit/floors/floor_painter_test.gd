extends GdUnitTestSuite
## Floors: zone defaults are free, painting is charged per changed tile, blocked floors are refused,
## Bunks rest faster on planks, painted floors survive a save round trip.

var _rooms: RoomCatalog
var _registry: RoomRegistry
var _wallet: Wallet
var _painter: FloorPainter


func before_test() -> void:
	_rooms = RoomCatalog.load_file()
	_registry = RoomRegistry.new()
	_wallet = Wallet.new(1000, 1000)
	_painter = FloorPainter.new(FloorCatalog.load_file(), _rooms, _registry, _wallet)


func _bunks() -> PlacedRoom:
	return _registry.add_room(&"bone_bunks", Rect2i(2, 2, 3, 2), 0)


func _cells(room: PlacedRoom) -> Array[Vector2i]:
	return room.cells()


func test_zone_default_floor_is_free_and_nothing_is_stored() -> void:
	var room: PlacedRoom = _bunks()
	assert_str(String(_painter.floor_of(room, Vector2i(2, 2)))).is_equal("packed_earth")
	var q: Dictionary = _painter.quote(room, _cells(room), &"packed_earth")
	assert_bool(q["ok"]).is_false() # already that floor
	assert_int(room.floors.size()).is_equal(0)


func test_painting_charges_only_changed_tiles() -> void:
	var room: PlacedRoom = _bunks()
	var one: Array[Vector2i] = [Vector2i(2, 2)]
	var r: Dictionary = _painter.paint(room, one, &"herringbone_brick")
	assert_bool(r["ok"]).is_true()
	var paid: int = 1000 - _wallet.funds
	assert_int(paid).is_greater(0)
	# painting the same tile again changes nothing and costs nothing
	assert_bool(_painter.paint(room, one, &"herringbone_brick")["ok"]).is_false()
	assert_int(1000 - _wallet.funds).is_equal(paid)
	assert_str(String(_painter.floor_of(room, Vector2i(2, 2)))).is_equal("herringbone_brick")


func test_no_refund_when_painting_back_to_default() -> void:
	var room: PlacedRoom = _bunks()
	var one: Array[Vector2i] = [Vector2i(2, 2)]
	_painter.paint(room, one, &"herringbone_brick")
	var funds: int = _wallet.funds
	assert_bool(_painter.paint(room, one, &"packed_earth")["ok"]).is_true()
	assert_int(_wallet.funds).is_equal(funds)
	assert_int(room.floors.size()).is_equal(0)


func test_blocked_floor_is_refused() -> void:
	var room: PlacedRoom = _bunks()
	var one: Array[Vector2i] = [Vector2i(2, 2)]
	var kitchen: PlacedRoom = _registry.add_room(&"holding_cells", Rect2i(8, 8, 2, 2), 0)
	var cell: Array[Vector2i] = [Vector2i(8, 8)]
	var r: Dictionary = _painter.paint(kitchen, cell, &"chequer_tile")
	assert_bool(r["ok"]).is_false()
	assert_bool(room.floors.is_empty()).is_true()
	assert_int(one.size()).is_equal(1)


func test_cannot_afford_changes_nothing() -> void:
	var room: PlacedRoom = _bunks()
	var poor := FloorPainter.new(FloorCatalog.load_file(), _rooms, _registry, Wallet.new(0, 0))
	var r: Dictionary = poor.paint(room, _cells(room), &"chequer_tile")
	assert_bool(r["ok"]).is_false()
	assert_bool(room.floors.is_empty()).is_true()


func test_unfinished_zone_refused() -> void:
	var room: PlacedRoom = _registry.add_room(&"bone_bunks", Rect2i(2, 2, 3, 2), 0, false)
	assert_bool(_painter.paint(room, _cells(room), &"chequer_tile")["ok"]).is_false()


func test_plank_rest_bonus_only_in_bunks() -> void:
	var bunks: PlacedRoom = _bunks()
	var one: Array[Vector2i] = [Vector2i(2, 2)]
	assert_float(_painter.rest_multiplier(bunks, Vector2i(2, 2))).is_equal(1.0)
	_painter.paint(bunks, one, &"barge_plank")
	assert_float(_painter.rest_multiplier(bunks, Vector2i(2, 2))).is_equal_approx(1.10, 0.001)
	var table: PlacedRoom = _registry.add_room(&"guildmasters_table", Rect2i(10, 10, 3, 3), 0)
	assert_float(_painter.rest_multiplier(table, Vector2i(10, 10))).is_equal(1.0)


func test_tile_variant_is_stable_per_cell() -> void:
	var c: FloorCatalog = FloorCatalog.load_file()
	assert_str(c.tile_path(&"barge_plank", Vector2i(3, 4))).is_equal(c.tile_path(&"barge_plank", Vector2i(3, 4)))


func test_every_zone_default_floor_exists_and_is_allowed() -> void:
	var c: FloorCatalog = FloorCatalog.load_file()
	for id: StringName in _rooms.type_ids():
		var d: StringName = _rooms.default_floor(id)
		if d != &"":
			assert_bool(c.has_floor(d)).is_true()
			assert_bool(_rooms.blocked_floors(id).has(d)).is_false()


func _with_jobs() -> JobBoard:
	var board := JobBoard.new()
	RepaintJobs.new(board, _painter, _registry)
	return board


func test_runner_jobs_apply_the_floor_chunk_by_chunk() -> void:
	var board: JobBoard = _with_jobs()
	var room: PlacedRoom = _registry.add_room(&"bone_bunks", Rect2i(2, 2, 4, 4), 0) # 16 tiles
	var r: Dictionary = _painter.paint(room, room.cells(), &"barge_plank")
	assert_bool(r["ok"]).is_true()
	assert_int(room.floors.size()).is_equal(0) # nothing is painted until a Runner works
	assert_int(room.pending_floors.size()).is_equal(16)
	var open: Array[Job] = board.open_of_type(RepaintJobs.TYPE_ID)
	assert_int(open.size()).is_equal(3) # 6 + 6 + 4 tiles
	assert_bool(open[0].is_floor_work()).is_true()
	board.claim(open[0].id, 1)
	board.complete(open[0].id)
	assert_int(room.floors.size()).is_equal(6)
	assert_int(room.pending_floors.size()).is_equal(10)


func test_repainting_pending_tiles_charges_again_but_same_floor_is_free() -> void:
	_with_jobs()
	var room: PlacedRoom = _bunks()
	var one: Array[Vector2i] = [Vector2i(2, 2)]
	_painter.paint(room, one, &"barge_plank")
	assert_bool(_painter.paint(room, one, &"barge_plank")["ok"]).is_false() # already ordered
	var funds: int = _wallet.funds
	assert_bool(_painter.paint(room, one, &"herringbone_brick")["ok"]).is_true()
	assert_int(_wallet.funds).is_less(funds)
	assert_str(String(room.pending_floors[Vector2i(2, 2)])).is_equal("herringbone_brick")


func test_pending_floor_survives_a_save_round_trip() -> void:
	_with_jobs()
	var room: PlacedRoom = _bunks()
	_painter.paint(room, [Vector2i(2, 2)] as Array[Vector2i], &"barge_plank")
	var saved: Dictionary = SaveGame._floors_out(room.pending_floors)
	var back: Dictionary = {}
	SaveGame._floors_in(saved, back)
	assert_str(String(back[Vector2i(2, 2)])).is_equal("barge_plank")

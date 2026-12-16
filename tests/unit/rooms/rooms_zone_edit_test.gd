extends GdUnitTestSuite
## RoomService: expand / shrink / delete zones (design/zones-and-furniture.md,
## Louis: "expand, shrink and delete zones").

const BUNKS := &"bone_bunks"
const ZONE := Rect2i(4, 0, 3, 2)

var _registry: RoomRegistry
var _wallet: Wallet
var _furniture: FurnitureRegistry
var _board: JobBoard
var _service: RoomService
var _construction: ConstructionService
var _furniture_service: FurnitureService
var _pieces: FurnitureCatalog
var _released: Array[int] = []
var _build: BuildJobs
var _furniture_jobs: FurnitureBuildJobs


func before_test() -> void:
	var map: MapData = RoomsFixtures.map_of(RoomsFixtures.OPEN_MAP)
	var rooms: RoomCatalog = RoomsFixtures.rooms()
	_registry = RoomsFixtures.registry_with_cc()
	_wallet = Wallet.new(100000, 1000)
	_furniture = FurnitureRegistry.new()
	_pieces = FurnitureCatalog.load_file()
	_board = JobBoard.new()
	_build = BuildJobs.new(_board, _registry, 2.0)
	_furniture_jobs = FurnitureBuildJobs.new(_board, _furniture, _pieces)
	_furniture_service = FurnitureService.new(_pieces, _furniture, _registry, _wallet, 0.5, 1.0)
	_construction = ConstructionService.new(map, RoomsFixtures.tiles(), rooms, _registry, _wallet, 0.5, 1.0)
	_service = RoomService.new(map, RoomsFixtures.tiles(), rooms, _registry, _wallet, _furniture,
		_furniture_service, _board, 0.5, 1.0)
	_released = []
	_service.reservation_release = func(id: int) -> void: _released.append(id)


func _zone(rect: Rect2i = ZONE) -> PlacedRoom:
	assert_bool(_construction.try_place(BUNKS, rect).ok).is_true()
	return _registry.room_at(rect.position)


func _build_jobs() -> int:
	var n: int = 0
	for job: Job in _board.with_status(Job.OPEN) + _board.with_status(Job.CLAIMED):
		if job.type_id == BuildJobs.TYPE_ID:
			n += 1
	return n


func test_expand_pays_only_new_tiles_and_posts_jobs() -> void:
	var room: PlacedRoom = _zone()
	var cpt: int = RoomsFixtures.rooms().cost_per_tile(BUNKS)
	var before: int = _wallet.funds
	var jobs_before: int = _build_jobs()
	var out: Dictionary = _service.resize(room.id, Rect2i(4, 0, 4, 2))
	assert_bool(out["ok"]).is_true()
	assert_int(before - _wallet.funds).is_equal(cpt * 2)
	assert_int(room.rect.size.x).is_equal(4)
	assert_int(_build_jobs() - jobs_before).is_equal(2)
	assert_int(room.built_tiles).is_equal(0)
	assert_object(_registry.room_at(Vector2i(7, 1))).is_same(room)


func test_expand_complete_zone_keeps_built_tiles_and_new_tiles_unbuilt() -> void:
	var room: PlacedRoom = RoomsFixtures.complete(_zone())
	assert_bool(_service.resize(room.id, Rect2i(4, 0, 3, 3))["ok"]).is_true()
	assert_int(room.built_tiles).is_equal(6)
	assert_bool(room.is_complete()).is_false()


func test_shrink_refunds_unbuilt_in_full_and_drops_jobs() -> void:
	var room: PlacedRoom = _zone()
	var cpt: int = RoomsFixtures.rooms().cost_per_tile(BUNKS)
	var before: int = _wallet.funds
	assert_bool(_service.resize(room.id, Rect2i(4, 0, 2, 2))["ok"]).is_true()
	assert_int(_wallet.funds - before).is_equal(cpt * 2)
	assert_int(_build_jobs()).is_equal(4)
	assert_bool(_registry.is_occupied(Vector2i(6, 0))).is_false()


func test_shrink_refunds_half_for_built_tiles() -> void:
	var room: PlacedRoom = RoomsFixtures.complete(_zone())
	var cpt: int = RoomsFixtures.rooms().cost_per_tile(BUNKS)
	var before: int = _wallet.funds
	assert_bool(_service.resize(room.id, Rect2i(4, 0, 2, 2))["ok"]).is_true()
	assert_int(_wallet.funds - before).is_equal(cpt) # 2 built tiles x 50%
	assert_bool(room.is_complete()).is_true()


func test_shrink_refused_when_furniture_would_be_cut() -> void:
	var room: PlacedRoom = _zone()
	_furniture.add(_pieces.get_piece(&"map_table"), room.id, Vector2i(6, 0), 0, true, 10, 0)
	var before: int = _wallet.funds
	var out: Dictionary = _service.resize(room.id, Rect2i(4, 0, 2, 2))
	assert_bool(out["ok"]).is_false()
	assert_str(out["text"]).is_equal("Move or remove the furniture in the cut tiles first")
	assert_int(_wallet.funds).is_equal(before)
	assert_int(room.rect.size.x).is_equal(3)


func test_shrink_allowed_when_furniture_is_clear_of_cut() -> void:
	var room: PlacedRoom = _zone()
	_furniture.add(_pieces.get_piece(&"map_table"), room.id, Vector2i(4, 0), 0, true, 10, 0)
	assert_bool(_service.resize(room.id, Rect2i(4, 0, 2, 2))["ok"]).is_true()


func test_overlap_rock_min_size_and_unchanged_are_refused() -> void:
	var room: PlacedRoom = _zone()
	assert_str(String(_service.resize(room.id, Rect2i(2, 0, 5, 2))["reason"])).is_equal("overlap") # the Table is at 0..2
	assert_str(String(_service.resize(room.id, Rect2i(4, 0, 1, 2))["reason"])).is_equal("too_small")
	assert_str(String(_service.resize(room.id, Rect2i(4, 0, 9, 2))["reason"])).is_equal("out_of_bounds")
	assert_str(String(_service.resize(room.id, ZONE)["reason"])).is_equal("no_change")
	assert_int(room.rect.size.x).is_equal(3)


func test_rock_refused() -> void:
	var map: MapData = RoomsFixtures.map_of(RoomsFixtures.SPLIT_MAP)
	var registry: RoomRegistry = RoomsFixtures.registry_with_cc()
	var rooms: RoomCatalog = RoomsFixtures.rooms()
	var room: PlacedRoom = registry.add_room(BUNKS, Rect2i(3, 0, 2, 2), 20)
	var svc := RoomService.new(map, RoomsFixtures.tiles(), rooms, registry, Wallet.new(1000, 0),
		FurnitureRegistry.new(), _furniture_service, JobBoard.new(), 0.5, 1.0)
	assert_str(String(svc.resize(room.id, Rect2i(3, 0, 4, 2))["reason"])).is_equal("not_dug")


func test_cannot_afford_expansion_changes_nothing() -> void:
	var room: PlacedRoom = _zone()
	_wallet.spend(_wallet.funds)
	assert_str(String(_service.resize(room.id, Rect2i(4, 0, 4, 2))["reason"])).is_equal("cannot_afford")
	assert_int(room.rect.size.x).is_equal(3)


func test_delete_refunds_tiles_and_furniture_and_clears_jobs_and_reservations() -> void:
	var room: PlacedRoom = _zone()
	room.build_tile() # 1 built tile, 5 unbuilt
	var cpt: int = RoomsFixtures.rooms().cost_per_tile(BUNKS)
	_furniture.add(_pieces.get_piece(&"map_table"), room.id, Vector2i(4, 0), 0, true, 20, 0) # built: 50%
	_furniture.add(_pieces.get_piece(&"map_table"), room.id, Vector2i(6, 1), 0, false, 20, 0) # unbuilt: 100%
	var before: int = _wallet.funds
	var out: Dictionary = _service.delete(room.id)
	assert_bool(out["ok"]).is_true()
	var expected: int = 5 * cpt + (cpt / 2) + 10 + 20
	assert_int(_wallet.funds - before).is_equal(expected)
	assert_int(int(out["coin"])).is_equal(expected)
	assert_object(_registry.get_room(room.id)).is_null()
	assert_int(_furniture.all().size()).is_equal(0)
	assert_int(_board.with_status(Job.OPEN).size() + _board.with_status(Job.CLAIMED).size()).is_equal(0)
	assert_array(_released).contains_exactly([room.id])


func test_delete_table_zone_is_allowed() -> void:
	var table: PlacedRoom = _registry.rooms_of_type(&"guildmasters_table")[0]
	assert_bool(_service.delete(table.id)["ok"]).is_true()
	assert_int(_registry.count_of_type(&"guildmasters_table")).is_equal(0)


func test_delete_unknown_zone() -> void:
	assert_bool(_service.delete(999)["ok"]).is_false()

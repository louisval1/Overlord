extends GdUnitTestSuite
## HoldingService slots, assignment and escape rolls (M45-S10).

const ZONE := &"holding_cells"

var _config: HoldingConfig
var _catalog: FurnitureCatalog
var _rooms: RoomRegistry
var _furn: FurnitureRegistry
var _room: PlacedRoom
var _svc: HoldingService
var _alerts: Array[int] = []


func before_test() -> void:
	_config = HoldingConfig.load_file()
	_catalog = FurnitureCatalog.load_file()
	_rooms = RoomRegistry.new()
	_furn = FurnitureRegistry.new()
	_room = _rooms.add_room(ZONE, Rect2i(0, 0, 4, 4), 0, true)
	_svc = HoldingService.new(_config, _rooms, _furn, CombatRng.new(7))
	_alerts.clear()
	_svc.red_alert.connect(func(c: Captive) -> void: _alerts.append(c.intruder_id))


func _put(piece: StringName, x: int, y: int, built: bool = true) -> void:
	_furn.add(_catalog.get_piece(piece), _room.id, Vector2i(x, y), 0, built)


func test_catalog_slots_match_holding_json() -> void:
	for id: StringName in [&"cell_door", &"cot", &"shackle_post", &"interrogation_chair"]:
		var piece: FurniturePiece = _catalog.get_piece(id)
		assert_object(piece).is_not_null()
		assert_int(int(piece.adds.get("holding_slots", 0))).is_equal(_config.slots(id))
	assert_bool(_catalog.get_piece(&"cell_door").required).is_true()


func test_no_door_means_zero_slots() -> void:
	_put(&"cot", 1, 1)
	_put(&"shackle_post", 3, 3)
	assert_int(_svc.total_slots()).is_equal(0)


func test_slots_from_built_furniture_only_with_door() -> void:
	_put(&"cell_door", 0, 0)
	_put(&"cot", 1, 1)
	_put(&"shackle_post", 3, 3)
	_put(&"cot", 2, 0, false) # a foundation gives nothing
	_put(&"interrogation_chair", 0, 3)
	assert_int(_svc.total_slots()).is_equal(2)


func test_unbuilt_door_gives_zero_slots() -> void:
	_put(&"cell_door", 0, 0, false)
	_put(&"cot", 1, 1)
	assert_int(_svc.total_slots()).is_equal(0)


func test_assign_nearest_free_slot() -> void:
	_put(&"cell_door", 0, 0)
	_put(&"shackle_post", 3, 3)
	_put(&"shackle_post", 1, 0)
	var a: Captive = _svc.capture(1, &"burglar", Vector2i(3, 2))
	assert_vector(a.slot_cell).is_equal(Vector2i(3, 3))
	var b: Captive = _svc.capture(2, &"spy", Vector2i(3, 2)) # nearest is taken: next one
	assert_vector(b.slot_cell).is_equal(Vector2i(1, 0))
	assert_int(_svc.used_slots()).is_equal(2)
	assert_int(_svc.captives_in_room(_room.id)).is_equal(2)


func test_no_slot_is_tied_in_place_with_red_alert() -> void:
	_put(&"cell_door", 0, 0)
	_put(&"cot", 1, 1)
	_svc.capture(1, &"burglar", Vector2i(1, 1))
	var c: Captive = _svc.capture(2, &"burglar", Vector2i(2, 2))
	assert_bool(c.is_slotted()).is_false()
	assert_vector(c.cell).is_equal(Vector2i(2, 2))
	assert_array(_alerts).is_equal([2])


func test_release_frees_slot_for_next_capture() -> void:
	_put(&"cell_door", 0, 0)
	_put(&"cot", 1, 1)
	_svc.capture(1, &"burglar", Vector2i(1, 1))
	assert_bool(_svc.release(1)).is_true()
	assert_bool(_svc.release(1)).is_false()
	assert_bool(_svc.capture(2, &"spy", Vector2i(2, 2)).is_slotted()).is_true()


func test_tied_captive_takes_slot_when_furniture_built() -> void:
	_put(&"cell_door", 0, 0)
	var c: Captive = _svc.capture(1, &"burglar", Vector2i(2, 2))
	assert_bool(c.is_slotted()).is_false()
	_put(&"shackle_post", 2, 3)
	_svc.refresh()
	assert_bool(c.is_slotted()).is_true()


func test_unslotted_escape_roll_is_ten_percent_and_deterministic() -> void:
	var escaped: int = 0
	for i: int in 1000:
		_svc.capture(i, &"burglar", Vector2i(2, 2))
	escaped = _svc.advance_hours(1.0).size()
	assert_int(escaped).is_between(70, 130)
	var again := HoldingService.new(_config, _rooms, _furn, CombatRng.new(7))
	for i: int in 1000:
		again.capture(i, &"burglar", Vector2i(2, 2))
	assert_int(again.advance_hours(1.0).size()).is_equal(escaped)


func test_cot_captive_never_escapes_and_shackled_can() -> void:
	_put(&"cell_door", 0, 0)
	_put(&"cot", 1, 1)
	_svc.capture(1, &"burglar", Vector2i(1, 1))
	for _h: int in 200:
		assert_int(_svc.advance_hours(1.0).size()).is_equal(0)
	assert_float(_svc.captive(1).days_held).is_between(8.0, 8.5)
	_svc.release(1)
	_put(&"shackle_post", 3, 3)
	_svc.capture(2, &"burglar", Vector2i(3, 3))
	var gone: int = 0
	for _h: int in 200:
		gone += _svc.advance_hours(1.0).size()
	assert_int(gone).is_equal(1)
	assert_object(_svc.captive(2)).is_null()

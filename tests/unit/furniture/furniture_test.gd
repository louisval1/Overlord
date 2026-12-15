extends GdUnitTestSuite
## Furniture catalog, footprint, registry, validator and service
## (design/zones-and-furniture.md, stories Z1 and Z2 logic).

const BUNKS := &"bone_bunks"
const KITCHEN := &"cellar_kitchen"
const CISTERN := &"lamp_cistern"
const HOARD := &"fences_hoard"

var _catalog: FurnitureCatalog
var _rooms: RoomRegistry
var _reg: FurnitureRegistry
var _wallet: Wallet
var _service: FurnitureService


func before_test() -> void:
	_catalog = FurnitureCatalog.load_file()
	_rooms = RoomRegistry.new()
	_reg = FurnitureRegistry.new()
	_wallet = Wallet.new(1000, 100)
	_service = FurnitureService.new(_catalog, _reg, _rooms, _wallet, 0.5, 1.0)


func _room(type_id: StringName, rect: Rect2i, built: bool = true) -> PlacedRoom:
	return _rooms.add_room(type_id, rect, 0, built)


# --- catalog ---

func test_catalog_has_all_pieces_per_zone() -> void:
	var counts := {&"guildmasters_table": 4, BUNKS: 3, KITCHEN: 3, CISTERN: 3, HOARD: 3}
	for zone: StringName in counts:
		assert_int(_catalog.pieces_for_zone(zone).size()).is_equal(counts[zone])
	assert_int(_catalog.pieces_for_zone(&"nope").size()).is_equal(0)


func test_catalog_piece_fields() -> void:
	var tank: FurniturePiece = _catalog.get_piece(&"oil_tank")
	assert_vector(tank.size).is_equal(Vector2i(2, 2))
	assert_int(tank.coin).is_equal(60)
	assert_int(tank.supplies).is_equal(6)
	assert_int(int(tank.adds["oil_cap"])).is_equal(200)
	assert_int(int(tank.adds["stations"])).is_equal(1)
	assert_bool(tank.required).is_true()
	assert_float(tank.build_seconds).is_equal(6.0)
	assert_str(tank.glb).is_equal("res://assets/models/rooms/lamp_cistern/oil_tank.glb")
	assert_str(String(_catalog.get_piece(&"bench").needs)).is_equal("trestle_table")
	assert_bool(_catalog.get_piece(&"chair").decor).is_true()
	assert_int(int(_catalog.get_piece(&"bunk").adds["beds"])).is_equal(1)
	assert_int(_catalog.required_for_zone(HOARD).size()).is_equal(1)


func test_catalog_glb_files_exist() -> void:
	for zone: StringName in [&"guildmasters_table", BUNKS, KITCHEN, CISTERN, HOARD]:
		for p: FurniturePiece in _catalog.pieces_for_zone(zone):
			assert_str(p.glb).starts_with("res://assets/models/rooms/%s/" % zone)


func test_catalog_bad_input_falls_back_to_empty() -> void:
	for text: String in ["", "not json", "[1]", "{\"x\":1}"]:
		var c: FurnitureCatalog = FurnitureCatalog.from_json_text(text)
		assert_object(c).is_not_null()
		assert_bool(c.has_piece(&"bunk")).is_false()
		assert_object(c.get_piece(&"bunk")).is_null()
	assert_int(FurnitureCatalog.load_file("res://assets/data/missing.json").pieces_for_zone(BUNKS).size()).is_equal(0)


func test_catalog_skips_bad_and_duplicate_pieces() -> void:
	var text := '{"zone_types":{"z":{"pieces":[{"id":"a","size":[1,1]},{"id":"a","size":[1,1]},{"id":"b","size":[0,1]},{"id":"c"},5]}}}'
	var c: FurnitureCatalog = FurnitureCatalog.from_json_text(text)
	assert_int(c.pieces_for_zone(&"z").size()).is_equal(1)
	assert_bool(c.has_piece(&"a")).is_true()


func test_reason_text_formats_argument() -> void:
	assert_str(_catalog.reason_text(&"needs_piece", ["Oil Tank"])).is_equal("Needs a Oil Tank first.")
	assert_str(_catalog.reason_text(&"nonsense")).is_equal("")


# --- footprint / placed furniture ---

func test_rect_rotation_swaps_on_odd() -> void:
	var bunk: FurniturePiece = _catalog.get_piece(&"bunk")
	var expected := {0: Vector2i(1, 2), 1: Vector2i(2, 1), 2: Vector2i(1, 2), 3: Vector2i(2, 1), 5: Vector2i(2, 1), -1: Vector2i(2, 1)}
	for rot: int in expected:
		var item: PlacedFurniture = _reg.add(bunk, 1, Vector2i(3, 4), rot)
		assert_vector(item.rect().size).is_equal(expected[rot])
		assert_vector(item.rect().position).is_equal(Vector2i(3, 4))
		assert_int(item.rotation).is_between(0, 3)
		assert_int(item.cells().size()).is_equal(2)


# --- registry ---

func test_registry_add_remove_queries_and_signals() -> void:
	var events: Array[String] = []
	_reg.furniture_added.connect(func(_i: PlacedFurniture) -> void: events.append("add"))
	_reg.furniture_removed.connect(func(_i: PlacedFurniture) -> void: events.append("rem"))
	_reg.furniture_built.connect(func(_i: PlacedFurniture) -> void: events.append("built"))
	var a: PlacedFurniture = _reg.add(_catalog.get_piece(&"bunk"), 1, Vector2i(0, 0), 0)
	var b: PlacedFurniture = _reg.add(_catalog.get_piece(&"chair"), 2, Vector2i(5, 5), 0)
	assert_int(_reg.by_room(1).size()).is_equal(1)
	assert_object(_reg.at_cell(Vector2i(0, 1))).is_same(a)
	assert_object(_reg.at_cell(Vector2i(1, 0))).is_null()
	assert_bool(_reg.room_has_piece(2, &"chair")).is_true()
	assert_bool(_reg.room_has_piece(1, &"chair")).is_false()
	assert_bool(_reg.mark_built(a.id)).is_true()
	assert_bool(_reg.mark_built(a.id)).is_false()
	assert_bool(_reg.mark_built(999)).is_false()
	assert_bool(_reg.remove(b.id)).is_true()
	assert_bool(_reg.remove(b.id)).is_false()
	assert_int(_reg.all().size()).is_equal(1)
	assert_array(events).is_equal(["add", "add", "built", "rem"])


# --- validator: every reason code ---

func _check(piece: StringName, room: PlacedRoom, origin: Vector2i, rot: int = 0) -> FurnitureResult:
	return FurnitureValidator.validate(piece, room, origin, rot, _catalog, _reg, _wallet)


func test_ok_placement() -> void:
	var room: PlacedRoom = _room(BUNKS, Rect2i(0, 0, 3, 3))
	var r: FurnitureResult = _check(&"bunk", room, Vector2i(0, 0))
	assert_bool(r.ok).is_true()
	assert_int(r.coin_cost).is_equal(20)
	assert_int(r.supplies_cost).is_equal(2)
	assert_str(r.text).is_equal("")


func test_unknown_piece() -> void:
	var r: FurnitureResult = _check(&"zzz", _room(BUNKS, Rect2i(0, 0, 3, 3)), Vector2i.ZERO)
	assert_str(String(r.reason)).is_equal("unknown_piece")
	assert_str(r.text).is_not_empty()


func test_not_in_zone_type_and_no_room() -> void:
	var room: PlacedRoom = _room(KITCHEN, Rect2i(0, 0, 3, 3))
	assert_str(String(_check(&"bunk", room, Vector2i.ZERO).reason)).is_equal("not_in_zone_type")
	assert_str(String(_check(&"bunk", null, Vector2i.ZERO).reason)).is_equal("not_in_zone_type")


func test_zone_not_built() -> void:
	var room: PlacedRoom = _room(BUNKS, Rect2i(0, 0, 3, 3), false)
	assert_str(String(_check(&"bunk", room, Vector2i.ZERO).reason)).is_equal("zone_not_built")
	room.build_all()
	assert_bool(_check(&"bunk", room, Vector2i.ZERO).ok).is_true()


func test_out_of_zone_including_rotation() -> void:
	var room: PlacedRoom = _room(BUNKS, Rect2i(2, 2, 2, 3))
	assert_bool(_check(&"bunk", room, Vector2i(2, 2)).ok).is_true()
	assert_bool(_check(&"bunk", room, Vector2i(2, 4)).ok).is_false() # 1x2 sticks out the bottom
	assert_str(String(_check(&"bunk", room, Vector2i(2, 4)).reason)).is_equal("out_of_zone")
	assert_str(String(_check(&"bunk", room, Vector2i(1, 2)).reason)).is_equal("out_of_zone")
	assert_bool(_check(&"bunk", room, Vector2i(2, 4), 1).ok).is_true() # rotated 2x1 fits row 4
	assert_str(String(_check(&"bunk", room, Vector2i(3, 4), 1).reason)).is_equal("out_of_zone")


func test_overlap() -> void:
	var room: PlacedRoom = _room(BUNKS, Rect2i(0, 0, 4, 4))
	assert_bool(_service.try_place(&"bunk", room.id, Vector2i(1, 1), 0).ok).is_true()
	assert_str(String(_check(&"bunk", room, Vector2i(1, 2)).reason)).is_equal("overlap")
	assert_str(String(_check(&"footlocker", room, Vector2i(1, 1)).reason)).is_equal("overlap")
	assert_bool(_check(&"bunk", room, Vector2i(2, 1)).ok).is_true()
	assert_str(String(_check(&"bunk", room, Vector2i(0, 1), 1).reason)).is_equal("overlap")


func test_needs_piece_built_or_not() -> void:
	var room: PlacedRoom = _room(KITCHEN, Rect2i(0, 0, 4, 4))
	var r: FurnitureResult = _check(&"bench", room, Vector2i(0, 3))
	assert_str(String(r.reason)).is_equal("needs_piece")
	assert_str(r.text).contains("Trestle Table")
	assert_bool(_service.try_place(&"trestle_table", room.id, Vector2i(0, 0), 0).ok).is_true() # unbuilt counts
	assert_bool(_check(&"bench", room, Vector2i(0, 3)).ok).is_true()
	var other: PlacedRoom = _room(KITCHEN, Rect2i(10, 0, 3, 3)) # a table elsewhere does not count
	assert_str(String(_check(&"bench", other, Vector2i(10, 0)).reason)).is_equal("needs_piece")


func test_needs_rules_for_pump_and_cage() -> void:
	var cistern: PlacedRoom = _room(CISTERN, Rect2i(0, 0, 4, 4))
	assert_str(String(_check(&"hand_pump", cistern, Vector2i(3, 3)).reason)).is_equal("needs_piece")
	var hoard: PlacedRoom = _room(HOARD, Rect2i(10, 10, 4, 4))
	assert_str(String(_check(&"appraisal_cage", hoard, Vector2i(10, 10)).reason)).is_equal("needs_piece")


func test_cannot_afford_then_supplies() -> void:
	var room: PlacedRoom = _room(BUNKS, Rect2i(0, 0, 3, 3))
	_wallet.funds = 19
	var r: FurnitureResult = _check(&"bunk", room, Vector2i.ZERO)
	assert_str(String(r.reason)).is_equal("cannot_afford")
	assert_str(r.text).contains("20")
	_wallet.funds = 20
	_wallet.supplies = 1
	r = _check(&"bunk", room, Vector2i.ZERO)
	assert_str(String(r.reason)).is_equal("cannot_afford_supplies")
	_wallet.funds = 0 # both short: Coin reported first
	assert_str(String(_check(&"bunk", room, Vector2i.ZERO).reason)).is_equal("cannot_afford")


func test_reason_order() -> void:
	var small: PlacedRoom = _room(KITCHEN, Rect2i(0, 0, 2, 2), false)
	_wallet.funds = 0
	_wallet.supplies = 0
	# wrong zone beats unbuilt, unbuilt beats out_of_zone, ...
	assert_str(String(_check(&"bunk", small, Vector2i(9, 9)).reason)).is_equal("not_in_zone_type")
	assert_str(String(_check(&"bench", small, Vector2i(9, 9)).reason)).is_equal("zone_not_built")
	small.build_all()
	assert_str(String(_check(&"bench", small, Vector2i(9, 9)).reason)).is_equal("out_of_zone")
	assert_str(String(_check(&"bench", small, Vector2i(0, 0)).reason)).is_equal("needs_piece")
	_reg.add(_catalog.get_piece(&"hearth"), small.id, Vector2i(0, 0), 0)
	assert_str(String(_check(&"bench", small, Vector2i(0, 0)).reason)).is_equal("overlap")
	assert_str(String(_check(&"bench", small, Vector2i(0, 1)).reason)).is_equal("needs_piece")
	_reg.add(_catalog.get_piece(&"trestle_table"), 99, Vector2i(50, 50), 0)
	assert_str(String(_check(&"hearth", small, Vector2i(0, 1)).reason)).is_equal("cannot_afford")


# --- service ---

func test_place_spends_up_front_and_adds_unbuilt() -> void:
	var room: PlacedRoom = _room(BUNKS, Rect2i(0, 0, 3, 3))
	var placed: Array[PlacedFurniture] = []
	_service.furniture_placed.connect(func(i: PlacedFurniture) -> void: placed.append(i))
	var r: FurnitureResult = _service.try_place(&"bunk", room.id, Vector2i(0, 0), 1)
	assert_bool(r.ok).is_true()
	assert_int(_wallet.funds).is_equal(980)
	assert_int(_wallet.supplies).is_equal(98)
	assert_bool(r.item.built).is_false()
	assert_int(r.item.coin_paid).is_equal(20)
	assert_int(placed.size()).is_equal(1)
	assert_vector(r.item.rect().size).is_equal(Vector2i(2, 1))


func test_failed_place_changes_nothing() -> void:
	var room: PlacedRoom = _room(BUNKS, Rect2i(0, 0, 3, 3))
	_wallet.supplies = 1
	var r: FurnitureResult = _service.try_place(&"bunk", room.id, Vector2i(0, 0), 0)
	assert_bool(r.ok).is_false()
	assert_int(_wallet.funds).is_equal(1000)
	assert_int(_wallet.supplies).is_equal(1)
	assert_int(_reg.all().size()).is_equal(0)
	assert_str(String(_service.try_place(&"bunk", 777, Vector2i.ZERO, 0).reason)).is_equal("not_in_zone_type")


func test_remove_refunds_unbuilt_full_built_half_floored() -> void:
	var room: PlacedRoom = _room(CISTERN, Rect2i(0, 0, 6, 6))
	var tank: PlacedFurniture = _service.try_place(&"oil_tank", room.id, Vector2i(0, 0), 0).item # 60 + 6
	var pump: PlacedFurniture = _service.try_place(&"hand_pump", room.id, Vector2i(4, 4), 0).item # 25 + 2
	var funds_before: int = _wallet.funds
	var sup_before: int = _wallet.supplies
	var r: Dictionary = _service.try_remove(pump.id) # unbuilt: 100%
	assert_bool(r["ok"]).is_true()
	assert_int(r["coin_refund"]).is_equal(25)
	assert_int(r["supplies_refund"]).is_equal(2)
	assert_int(_wallet.funds).is_equal(funds_before + 25)
	_reg.mark_built(tank.id)
	funds_before = _wallet.funds
	sup_before = _wallet.supplies
	r = _service.try_remove(tank.id) # built: 50%
	assert_int(r["coin_refund"]).is_equal(30)
	assert_int(r["supplies_refund"]).is_equal(3)
	assert_int(_wallet.funds).is_equal(funds_before + 30)
	assert_int(_wallet.supplies).is_equal(sup_before + 3)
	assert_int(_reg.all().size()).is_equal(0)


func test_built_refund_floors_odd_amounts() -> void:
	var room: PlacedRoom = _room(HOARD, Rect2i(0, 0, 3, 3))
	var chest: PlacedFurniture = _service.try_place(&"chest_closed", room.id, Vector2i(0, 0), 0).item # 15 + 1
	_reg.mark_built(chest.id)
	var r: Dictionary = _service.try_remove(chest.id)
	assert_int(r["coin_refund"]).is_equal(7)
	assert_int(r["supplies_refund"]).is_equal(0)


func test_removal_blocker_hook() -> void:
	var room: PlacedRoom = _room(BUNKS, Rect2i(0, 0, 3, 3))
	var bunk: PlacedFurniture = _service.try_place(&"bunk", room.id, Vector2i(0, 0), 0).item
	var in_use := [true]
	_service.removal_blocker = func(_i: PlacedFurniture) -> bool: return in_use[0]
	var funds: int = _wallet.funds
	var r: Dictionary = _service.try_remove(bunk.id)
	assert_bool(r["ok"]).is_false()
	assert_str(String(r["reason"])).is_equal("in_use")
	assert_str(r["text"]).is_not_empty()
	assert_int(_wallet.funds).is_equal(funds)
	assert_int(_reg.all().size()).is_equal(1)
	in_use[0] = false
	assert_bool(_service.try_remove(bunk.id)["ok"]).is_true()


func test_remove_unknown() -> void:
	var r: Dictionary = _service.try_remove(12345)
	assert_bool(r["ok"]).is_false()
	assert_str(String(r["reason"])).is_equal("not_found")


func test_service_uses_economy_json_rates() -> void:
	var eco: EconomyConfig = EconomyConfig.load_file()
	var svc := FurnitureService.new(_catalog, _reg, _rooms, _wallet, eco.refund_rate, eco.unfinished_refund_rate)
	var room: PlacedRoom = _room(BUNKS, Rect2i(0, 0, 3, 3))
	var item: PlacedFurniture = svc.try_place(&"footlocker", room.id, Vector2i(0, 0), 0).item
	assert_int(svc.try_remove(item.id)["coin_refund"]).is_equal(floori(5.0 * eco.unfinished_refund_rate))

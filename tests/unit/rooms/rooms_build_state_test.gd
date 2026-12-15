extends GdUnitTestSuite
## GT-03: rooms placed through ConstructionService start as foundations and do
## nothing until complete (design/gate-tuning.md D).

var _registry: RoomRegistry
var _config: EconomyConfig
var _kit: RoomsFixtures.FurnitureKit


func before_test() -> void:
	_registry = RoomsFixtures.registry_with_cc()
	_config = EconomyConfig.load_file()
	_kit = RoomsFixtures.FurnitureKit.new()


func _service(funds: int = 5000) -> ConstructionService:
	return ConstructionService.new(RoomsFixtures.map_of(RoomsFixtures.OPEN_MAP), RoomsFixtures.tiles(),
		RoomsFixtures.rooms(), _registry, Wallet.new(funds, 100000), 0.5, 1.0)


func _place(service: ConstructionService, type_id: StringName, rect: Rect2i) -> PlacedRoom:
	assert_bool(service.try_place(type_id, rect).ok).is_true()
	return _registry.room_at(rect.position)


func test_placed_room_is_a_foundation_and_completes_once() -> void:
	var service := _service()
	var room: PlacedRoom = _place(service, &"lamp_cistern", Rect2i(4, 0, 2, 2))
	assert_int(room.built_tiles).is_equal(0)
	assert_int(room.total_tiles()).is_equal(4)
	assert_bool(room.is_complete()).is_false()
	var done: Array[int] = []
	_registry.room_completed.connect(func(r: PlacedRoom) -> void: done.append(r.id))
	for _i: int in 3:
		room.build_tile()
	assert_array(done).is_empty()
	room.build_tile()
	room.build_tile() # extra tile is ignored
	assert_array(done).is_equal([room.id])
	assert_int(room.built_tiles).is_equal(4)


func test_foundation_adds_no_oil_capacity_and_completion_adds_it_once() -> void:
	var store := OilStore.new(_config, _registry, _kit.rooms)
	var room: PlacedRoom = _place(_service(), &"lamp_cistern", Rect2i(4, 0, 2, 2))
	_kit.place(room, &"oil_tank", Vector2i(4, 0)) # built tank, but the floor is a foundation
	assert_float(store.capacity()).is_equal(0.0)
	RoomsFixtures.complete(room)
	assert_float(store.capacity()).is_equal(200.0)
	room.build_all()
	assert_float(store.capacity()).is_equal(200.0)


func test_foundation_adds_no_supplies_cap() -> void:
	var wallet := Wallet.new(5000, 100000)
	var cap := SuppliesCap.new(_config, _registry, wallet, _kit.rooms)
	var service := ConstructionService.new(RoomsFixtures.map_of(RoomsFixtures.OPEN_MAP), RoomsFixtures.tiles(),
		_kit.rooms, _registry, wallet, 0.5, 1.0)
	var room: PlacedRoom = _place(service, &"fences_hoard", Rect2i(4, 0, 2, 2))
	_kit.place(room, &"chest_closed", Vector2i(4, 0)) # built chest, but the floor is a foundation
	assert_int(cap.compute()).is_equal(_config.supplies_cap_base)
	RoomsFixtures.complete(room)
	assert_int(cap.compute()).is_equal(_config.supplies_cap_base + 50)


func test_foundation_burns_no_oil_and_is_never_dark() -> void:
	var store := OilStore.new(_config, _registry, _kit.rooms)
	var catalog := RoomsFixtures.rooms()
	var wallet := Wallet.new(0)
	var lamp := LampOil.new(_config, _registry, catalog, store, wallet)
	var room: PlacedRoom = _place(_service(), &"bone_bunks", Rect2i(3, 0, 2, 3))
	RoomsFixtures.complete(_registry.room_at(Vector2i(0, 0))) # table already complete
	assert_float(lamp.demand(room)).is_greater(0.0)
	lamp.hourly_tick()
	assert_bool(lamp.is_dark(room.id)).is_false() # foundation ignored, not darkened
	assert_float(store.stock).is_equal(0.0)
	RoomsFixtures.complete(room)
	lamp.hourly_tick()
	assert_bool(lamp.is_dark(room.id)).is_true() # no oil: now it counts


func test_unfinished_removal_refunds_full_price_finished_keeps_half() -> void:
	var service := _service()
	var wallet: Wallet = service._wallet
	var room: PlacedRoom = _place(service, &"bone_bunks", Rect2i(3, 0, 2, 3)) 
	var price: int = RoomsFixtures.rooms().cost_per_tile(&"bone_bunks") * 6
	assert_int(wallet.funds).is_equal(5000 - price)
	var out: Dictionary = service.try_remove(room.id)
	assert_int(out["refund"]).is_equal(price)
	assert_int(wallet.funds).is_equal(5000)
	var second: PlacedRoom = _place(service, &"bone_bunks", Rect2i(3, 0, 2, 3))
	RoomsFixtures.complete(second)
	assert_int(service.try_remove(second.id)["refund"]).is_equal(price / 2)


func test_unfinished_refund_rate_comes_from_config() -> void:
	var service := ConstructionService.new(RoomsFixtures.map_of(RoomsFixtures.OPEN_MAP), RoomsFixtures.tiles(),
		RoomsFixtures.rooms(), _registry, Wallet.new(5000, 100000), 0.5, 0.8)
	var room: PlacedRoom = _place(service, &"bone_bunks", Rect2i(3, 0, 2, 3))
	var price: int = RoomsFixtures.rooms().cost_per_tile(&"bone_bunks") * 6
	assert_int(service.try_remove(room.id)["refund"]).is_equal(int(price * 0.8))
	assert_float(EconomyConfig.from_dict({}).unfinished_refund_rate).is_equal(1.0)
	assert_float(EconomyConfig.load_file().unfinished_refund_rate).is_equal(1.0)


func test_table_foundation_is_removable_but_finished_table_is_not() -> void:
	var registry := RoomRegistry.new()
	var service := ConstructionService.new(RoomsFixtures.map_of(RoomsFixtures.OPEN_MAP), RoomsFixtures.tiles(),
		RoomsFixtures.rooms(), registry, Wallet.new(5000, 100000), 0.5, 1.0)
	assert_bool(service.try_place(&"guildmasters_table", RoomsFixtures.CC_RECT).ok).is_true()
	var table: PlacedRoom = registry.room_at(Vector2i(0, 0))
	# A foundation Table already lets rooms be planned (no_table / links).
	assert_bool(service.validate(&"bone_bunks", Rect2i(3, 0, 2, 3)).ok).is_true()
	RoomsFixtures.complete(table)
	var out: Dictionary = service.try_remove(table.id)
	assert_bool(out["ok"]).is_false()
	assert_str(String(out["reason"])).is_equal("not_removable")
	var registry2 := RoomRegistry.new()
	var service2 := ConstructionService.new(RoomsFixtures.map_of(RoomsFixtures.OPEN_MAP), RoomsFixtures.tiles(),
		RoomsFixtures.rooms(), registry2, Wallet.new(5000, 100000), 0.5, 1.0)
	service2.try_place(&"guildmasters_table", RoomsFixtures.CC_RECT)
	var out2: Dictionary = service2.try_remove(registry2.room_at(Vector2i(0, 0)).id)
	assert_bool(out2["ok"]).is_true()
	assert_int(out2["refund"]).is_equal(RoomsFixtures.rooms().cost_per_tile(&"guildmasters_table") * 9)

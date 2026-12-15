extends GdUnitTestSuite
## ConstructionService: atomic place / remove with the wallet and registry.

const ROCK_MAP := "...ss.......\n...ss.......\n...ss.......\n............\n............\n............\n"
const BARRACKS_RECT := Rect2i(3, 0, 2, 3) # 6 tiles, touches CC_RECT


func _service(map_text: String, funds: int, registry: RoomRegistry = null) -> ConstructionService:
	var reg: RoomRegistry = registry if registry != null else RoomRegistry.new()
	return ConstructionService.new(RoomsFixtures.map_of(map_text), RoomsFixtures.tiles(), RoomsFixtures.rooms(), reg, Wallet.new(funds, 100000), 0.5)


func _table_cost() -> int:
	return RoomsFixtures.rooms().cost_per_tile(&"guildmasters_table") * RoomsFixtures.CC_RECT.get_area()


func _wallet(service: ConstructionService) -> Wallet:
	return service._wallet


func test_place_deducts_exact_cost_and_registers_room() -> void:
	var service := _service(RoomsFixtures.OPEN_MAP, 1000)
	var placed: Array[PlacedRoom] = []
	service.room_placed.connect(func(r: PlacedRoom) -> void: placed.append(r))
	var result: PlacementResult = service.try_place(&"guildmasters_table", RoomsFixtures.CC_RECT)
	assert_bool(result.ok).is_true()
	assert_int(_wallet(service).funds).is_equal(1000 - _table_cost())
	assert_int(service._registry.count_of_type(&"guildmasters_table")).is_equal(1)
	assert_int(placed.size()).is_equal(1)
	assert_int(placed[0].price_paid).is_equal(_table_cost())


func test_failed_placements_change_nothing() -> void:
	# Each case: map, funds, registry builder, type, rect, expected reason.
	var cases: Array = [
		[ROCK_MAP, 5000, true, &"bone_bunks", BARRACKS_RECT, &"not_dug"],
		[RoomsFixtures.OPEN_MAP, 5000, true, &"bone_bunks", Rect2i(2, 0, 2, 3), &"overlap"],
		[RoomsFixtures.OPEN_MAP, 1, true, &"bone_bunks", BARRACKS_RECT, &"cannot_afford"],
		[RoomsFixtures.SPLIT_MAP, 5000, true, &"bone_bunks", Rect2i(8, 0, 2, 3), &"not_connected"],
		[RoomsFixtures.OPEN_MAP, 5000, false, &"bone_bunks", BARRACKS_RECT, &"no_table"],
	]
	for c: Array in cases:
		var registry := RoomRegistry.new()
		if bool(c[2]):
			registry.add_room(&"guildmasters_table", RoomsFixtures.CC_RECT, _table_cost())
		var service := _service(c[0], int(c[1]), registry)
		var rooms_before: int = registry.rooms().size()
		var result: PlacementResult = service.try_place(c[3], c[4])
		assert_bool(result.ok).is_false()
		assert_str(String(result.reason)).is_equal(String(c[5]))
		assert_str(result.text).is_not_empty()
		assert_int(_wallet(service).funds).is_equal(int(c[1]))
		assert_int(registry.rooms().size()).is_equal(rooms_before)


func test_remove_refunds_half_rounded_down_and_frees_cells() -> void:
	var registry := RoomsFixtures.registry_with_cc()
	var service := _service(RoomsFixtures.OPEN_MAP, 1000, registry)
	service.try_place(&"bone_bunks", BARRACKS_RECT)
	var funds_after_place: int = _wallet(service).funds
	var bunk_price: int = RoomsFixtures.rooms().cost_per_tile(&"bone_bunks") * BARRACKS_RECT.get_area()
	assert_int(funds_after_place).is_equal(1000 - bunk_price)
	var room: PlacedRoom = RoomsFixtures.complete(registry.room_at(Vector2i(3, 0)))
	var refunds: Array[int] = []
	service.room_removed.connect(func(_r: PlacedRoom, refund: int) -> void: refunds.append(refund))
	var outcome: Dictionary = service.try_remove(room.id)
	assert_bool(outcome["ok"]).is_true()
	assert_int(outcome["refund"]).is_equal(bunk_price / 2)
	assert_array(refunds).is_equal([bunk_price / 2])
	assert_int(_wallet(service).funds).is_equal(funds_after_place + bunk_price / 2)
	assert_bool(registry.is_occupied(Vector2i(3, 0))).is_false()


func test_refund_rounds_down_odd_price() -> void:
	var registry := RoomRegistry.new()
	var room: PlacedRoom = registry.add_room(&"fences_hoard", Rect2i(0, 0, 2, 2), 41)
	var service := _service(RoomsFixtures.OPEN_MAP, 0, registry)
	assert_int(service.try_remove(room.id)["refund"]).is_equal(20)


func test_command_center_cannot_be_removed() -> void:
	var registry := RoomsFixtures.registry_with_cc()
	var service := _service(RoomsFixtures.OPEN_MAP, 100, registry)
	var cc: PlacedRoom = registry.room_at(Vector2i(0, 0))
	var outcome: Dictionary = service.try_remove(cc.id)
	assert_bool(outcome["ok"]).is_false()
	assert_str(String(outcome["reason"])).is_equal("not_removable")
	assert_str(String(outcome["text"])).is_equal("This room cannot be removed.")
	assert_int(_wallet(service).funds).is_equal(100)
	assert_int(registry.rooms().size()).is_equal(1)


func test_remove_unknown_room_changes_nothing() -> void:
	var service := _service(RoomsFixtures.OPEN_MAP, 100)
	var outcome: Dictionary = service.try_remove(99)
	assert_bool(outcome["ok"]).is_false()
	assert_str(String(outcome["reason"])).is_equal("unknown_room")
	assert_int(_wallet(service).funds).is_equal(100)


func test_place_remove_cycle_over_ten_rooms_funds_arithmetic() -> void:
	var registry := RoomsFixtures.registry_with_cc()
	var service := _service(RoomsFixtures.OPEN_MAP, 1000, registry)
	var wallet: Wallet = _wallet(service)
	var expected: int = 1000
	var price: int = RoomCatalog.load_file().cost_per_tile(&"bone_bunks") * BARRACKS_RECT.get_area() # from rooms.json
	var refund: int = price / 2
	for i: int in 10:
		var result: PlacementResult = service.try_place(&"bone_bunks", BARRACKS_RECT)
		assert_bool(result.ok).is_true()
		expected -= price
		assert_int(wallet.funds).is_equal(expected)
		var room: PlacedRoom = RoomsFixtures.complete(registry.room_at(Vector2i(3, 0)))
		assert_bool(service.try_remove(room.id)["ok"]).is_true()
		expected += refund
		assert_int(wallet.funds).is_equal(expected)
		assert_int(wallet.funds).is_greater_equal(0)
	assert_int(wallet.funds).is_equal(1000 - 10 * (price - refund))
	assert_int(registry.rooms().size()).is_equal(1)


func test_funds_never_negative_when_broke() -> void:
	var short: int = _table_cost() - 1
	var service := _service(RoomsFixtures.OPEN_MAP, short)
	var result: PlacementResult = service.try_place(&"guildmasters_table", RoomsFixtures.CC_RECT)
	assert_bool(result.ok).is_false()
	assert_int(_wallet(service).funds).is_equal(short)

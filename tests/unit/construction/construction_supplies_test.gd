extends GdUnitTestSuite
## Rooms cost Supplies as well as Coin (rooms.json supplies_per_tile): paid up
## front, refunded at the Coin rate (unfinished = unfinished_refund_rate,
## finished = refund_rate, floored), credits clamped to the Supplies cap.

const RECT := Rect2i(3, 0, 3, 3) # 9 tiles


## Shipped zones cost no Supplies; the Supplies-cost mechanism stays data
## driven, so these tests patch cellar_kitchen to 1 Supplies per tile.
func _catalog() -> RoomCatalog:
	var data: Dictionary = DataFile.load_dict(RoomCatalog.PATH)
	data["types"]["cellar_kitchen"]["supplies_per_tile"] = 1
	return RoomCatalog.from_json_text(JSON.stringify(data))


func _coin() -> int:
	return RoomsFixtures.rooms().cost_per_tile(&"cellar_kitchen") * 9


func _service(registry: RoomRegistry, wallet: Wallet, unfinished_rate: float = 1.0) -> ConstructionService:
	return ConstructionService.new(RoomsFixtures.map_of(RoomsFixtures.OPEN_MAP), RoomsFixtures.tiles(),
		_catalog(), registry, wallet, 0.5, unfinished_rate)


func test_catalog_supplies_per_tile_from_data() -> void:
	var shipped: RoomCatalog = RoomsFixtures.rooms()
	for id: StringName in shipped.type_ids():
		assert_int(shipped.supplies_per_tile(id)).is_equal(0) # shipped zones cost no Supplies
	assert_int(shipped.supplies_per_tile(&"nonsense")).is_equal(0)
	assert_int(RoomCost.supplies_of(shipped, &"lamp_cistern", Rect2i(0, 0, 2, 2))).is_equal(0)
	# A custom catalog JSON proves the value is read from data.
	var data: Dictionary = DataFile.load_dict(RoomCatalog.PATH)
	data["types"]["lamp_cistern"]["supplies_per_tile"] = 2
	var custom: RoomCatalog = RoomCatalog.from_json_text(JSON.stringify(data))
	assert_int(custom.supplies_per_tile(&"lamp_cistern")).is_equal(2)
	assert_int(custom.supplies_per_tile(&"guildmasters_table")).is_equal(0)
	assert_int(RoomCost.supplies_of(custom, &"lamp_cistern", Rect2i(0, 0, 2, 2))).is_equal(8)


func test_placing_fails_when_supplies_short_and_changes_nothing() -> void:
	var registry := RoomsFixtures.registry_with_cc()
	var wallet := Wallet.new(5000, 8)
	var result: PlacementResult = _service(registry, wallet).try_place(&"cellar_kitchen", RECT)
	assert_bool(result.ok).is_false()
	assert_str(String(result.reason)).is_equal("cannot_afford_supplies")
	assert_int(wallet.funds).is_equal(5000)
	assert_int(wallet.supplies).is_equal(8)
	assert_int(registry.count_of_type(&"cellar_kitchen")).is_equal(0)


func test_placing_pays_coin_and_supplies_up_front() -> void:
	var registry := RoomsFixtures.registry_with_cc()
	var wallet := Wallet.new(5000, 9)
	var result: PlacementResult = _service(registry, wallet).try_place(&"cellar_kitchen", RECT)
	assert_bool(result.ok).is_true()
	assert_int(wallet.funds).is_equal(5000 - _coin())
	assert_int(wallet.supplies).is_equal(0)
	assert_int(registry.room_at(Vector2i(3, 0)).supplies_paid).is_equal(9)


func test_unfinished_removal_refunds_both_at_unfinished_rate() -> void:
	var registry := RoomsFixtures.registry_with_cc()
	var wallet := Wallet.new(5000, 9)
	var service := _service(registry, wallet, 1.0)
	service.try_place(&"cellar_kitchen", RECT)
	var room: PlacedRoom = registry.room_at(Vector2i(3, 0))
	service.try_remove(room.id)
	assert_int(wallet.funds).is_equal(5000)
	assert_int(wallet.supplies).is_equal(9)


func test_finished_removal_refunds_half_floored() -> void:
	var registry := RoomsFixtures.registry_with_cc()
	var wallet := Wallet.new(5000, 9)
	var service := _service(registry, wallet)
	service.try_place(&"cellar_kitchen", RECT)
	RoomsFixtures.complete(registry.room_at(Vector2i(3, 0)))
	service.try_remove(registry.room_at(Vector2i(3, 0)).id)
	assert_int(wallet.funds).is_equal(5000 - _coin() + _coin() / 2)
	assert_int(wallet.supplies).is_equal(4) # floor(9 x 0.5)


func test_refund_is_clamped_to_the_supplies_cap() -> void:
	var registry := RoomsFixtures.registry_with_cc()
	var wallet := Wallet.new(5000, 9)
	var service := _service(registry, wallet)
	service.try_place(&"cellar_kitchen", RECT)
	wallet.credit_supplies(100) # stock grows after placing
	wallet.set_supplies_cap(10)
	assert_int(wallet.supplies).is_equal(10)
	service.try_remove(registry.room_at(Vector2i(3, 0)).id) # unfinished: 9 back, but the cap is 10
	assert_int(wallet.supplies).is_equal(10)

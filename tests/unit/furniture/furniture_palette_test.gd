extends GdUnitTestSuite
## FurniturePalette rows and disabled reasons.

var _cat: FurnitureCatalog
var _reg: FurnitureRegistry
var _rooms: RoomRegistry


func before_test() -> void:
	_cat = FurnitureCatalog.load_file()
	_reg = FurnitureRegistry.new()
	_rooms = RoomRegistry.new()


func _row(rows: Array[Dictionary], id: StringName) -> Dictionary:
	for r: Dictionary in rows:
		if r["id"] == id:
			return r
	return {}


func test_rows_carry_data() -> void:
	var pal := FurniturePalette.new(_cat, _reg, Wallet.new(1000, 100))
	var rows: Array[Dictionary] = pal.piece_palette_for(&"lamp_cistern")
	assert_int(rows.size()).is_equal(3)
	var tank: Dictionary = _row(rows, &"oil_tank")
	assert_str(tank["display_name"]).is_equal("Oil Tank")
	assert_int(tank["coin"]).is_equal(60)
	assert_int(tank["supplies"]).is_equal(6)
	assert_bool(tank["required"]).is_true()
	assert_bool(tank["disabled"]).is_false()


func test_needs_piece_disabled_until_placed() -> void:
	var room: PlacedRoom = _rooms.add_room(&"lamp_cistern", Rect2i(0, 0, 4, 4), 0, true)
	var pal := FurniturePalette.new(_cat, _reg, Wallet.new(1000, 100))
	var pump: Dictionary = _row(pal.piece_palette_for(&"lamp_cistern", room.id), &"hand_pump")
	assert_bool(pump["disabled"]).is_true()
	assert_str(pump["reason"]).is_equal("Needs a Oil Tank first.")
	_reg.add(_cat.get_piece(&"oil_tank"), room.id, Vector2i(0, 0), 0, true, 0, 0)
	pump = _row(pal.piece_palette_for(&"lamp_cistern", room.id), &"hand_pump")
	assert_bool(pump["disabled"]).is_false()


func test_cannot_afford_reasons() -> void:
	var poor := FurniturePalette.new(_cat, _reg, Wallet.new(10, 100))
	var tank: Dictionary = _row(poor.piece_palette_for(&"lamp_cistern"), &"oil_tank")
	assert_bool(tank["disabled"]).is_true()
	assert_str(tank["reason"]).is_equal("Not enough Coin (60).")
	var nosup := FurniturePalette.new(_cat, _reg, Wallet.new(1000, 0))
	tank = _row(nosup.piece_palette_for(&"lamp_cistern"), &"oil_tank")
	assert_str(tank["reason"]).is_equal("Not enough Supplies (6).")

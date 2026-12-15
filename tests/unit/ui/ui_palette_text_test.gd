extends GdUnitTestSuite
## Z7: pure text for furniture palette rows and the zone info panel lines.

var _hud_texts: Dictionary
var _kit: RoomsFixtures.FurnitureKit
var _rooms: RoomRegistry


func before_test() -> void:
	_hud_texts = DataFile.load_dict("res://assets/data/hud.json")["texts"]
	_kit = RoomsFixtures.FurnitureKit.new()
	_rooms = RoomRegistry.new()


func _economy() -> EconomyConfig:
	return EconomyConfig.from_dict(DataFile.load_dict(EconomyConfig.PATH))


func _panel(room: PlacedRoom, ctx: Dictionary = {}) -> Dictionary:
	return RoomInfoText.room_panel(room, _kit.rooms, _economy(), _hud_texts, ctx)


func _row(zone: StringName, id: StringName, coin: int = 1000, supplies: int = 100) -> Dictionary:
	var pal := FurniturePalette.new(_kit.pieces, _kit.furniture, Wallet.new(coin, supplies))
	for r: Dictionary in pal.piece_palette_for(zone):
		if r["id"] == id:
			return r
	return {}


func test_row_text_omits_supplies_when_zero() -> void:
	assert_str(PaletteText.row_text(_row(&"guildmasters_table", &"chair"), _hud_texts)).is_equal("Chair   5 Coin")


func test_row_text_has_supplies_and_required_marker() -> void:
	var text: String = PaletteText.row_text(_row(&"lamp_cistern", &"oil_tank"), _hud_texts)
	assert_str(text).contains("Oil Tank").contains("60 Coin + 6 Supplies").contains("[required]")


func test_disabled_row_text_carries_reason() -> void:
	var text: String = PaletteText.row_text(_row(&"lamp_cistern", &"oil_tank", 0, 0), _hud_texts)
	assert_str(text).contains("\n")
	assert_str(text.get_slice("\n", 1)).is_not_empty()


func test_zone_title_has_size_and_missing_piece_first() -> void:
	var room: PlacedRoom = _rooms.add_room(&"bone_bunks", Rect2i(0, 0, 5, 6), 0)
	var panel: Dictionary = _panel(room)
	assert_str(panel["title"]).is_equal("Bone Bunks 5x6")
	assert_str((panel["lines"] as PackedStringArray)[0]).is_equal("No bunk: place one")


func test_bunks_lines_beds_and_space() -> void:
	var room: PlacedRoom = _rooms.add_room(&"bone_bunks", Rect2i(0, 0, 5, 6), 0)
	_kit.place(room, &"bunk", Vector2i(0, 0))
	_kit.place(room, &"bunk", Vector2i(2, 0))
	var lines: PackedStringArray = _panel(room, {"occupied": 2, "slots": 2})["lines"]
	assert_array(lines).contains(["Beds: 2 of 2 in use (2 bunks)"])
	var space: String = ""
	for l: String in lines:
		if l.begins_with("Space:"):
			space = l
	assert_str(space).is_equal("Space: %d of 30 tiles used" % _kit.furniture.by_room(room.id).reduce(
		func(a: int, f: PlacedFurniture) -> int: return a + f.rect().get_area(), 0))
	assert_array(lines).not_contains(["No bunk: place one"])


func test_cistern_oil_and_stations_lines() -> void:
	var room: PlacedRoom = _rooms.add_room(&"lamp_cistern", Rect2i(0, 0, 4, 4), 0)
	_kit.place(room, &"oil_tank", Vector2i(0, 0))
	var lines: PackedStringArray = _panel(room, {"oil_stock": 40.0, "oil_capacity": 200.0})["lines"]
	assert_array(lines).contains(["Oil: 40 / 200 (1 tanks)", "Stations: 1"])


func test_hoard_supplies_cap_line() -> void:
	var room: PlacedRoom = _rooms.add_room(&"fences_hoard", Rect2i(0, 0, 4, 4), 0)
	_kit.place(room, &"chest_closed", Vector2i(0, 0))
	assert_array(_panel(room, {"supplies": 3, "supplies_cap": 100})["lines"]).contains(["Supplies cap: +50"])


func test_zone_without_supplies_cost_shows_coin_only() -> void:
	var room: PlacedRoom = _rooms.add_room(&"bone_bunks", Rect2i(0, 0, 2, 2), 0)
	for l: String in _panel(room)["lines"]:
		assert_str(l).not_contains("Supplies per tile")

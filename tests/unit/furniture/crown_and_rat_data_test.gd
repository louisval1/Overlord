extends GdUnitTestSuite
## GT-12 (design/recreation.md sections 3, 4): The Crown and Rat zone and its 9 pieces (data only).

const ZONE := &"crown_and_rat"
const IDS: Array[StringName] = [&"dice_table", &"rat_pit", &"dart_lane", &"ale_barrel", &"puppet_booth",
	&"candle_stools", &"mending_bench", &"lamp_niche", &"string_lanterns"]


func test_catalog_loads_all_nine_with_unique_ids() -> void:
	var catalog := FurnitureCatalog.load_file()
	var pieces: Array[FurniturePiece] = catalog.pieces_for_zone(ZONE)
	assert_int(pieces.size()).is_equal(9)
	for id: StringName in IDS:
		assert_bool(catalog.has_piece(id)).is_true()
		assert_str(String(catalog.get_piece(id).zone_type)).is_equal(String(ZONE))


func test_dice_table_is_the_only_required_piece() -> void:
	var catalog := FurnitureCatalog.load_file()
	var required: Array[FurniturePiece] = catalog.required_for_zone(ZONE)
	assert_int(required.size()).is_equal(1)
	assert_str(String(required[0].id)).is_equal("dice_table")
	assert_str(required[0].missing_text).is_not_empty()


func test_piece_values_and_glb_files_exist() -> void:
	var catalog := FurnitureCatalog.load_file()
	var pit: FurniturePiece = catalog.get_piece(&"rat_pit")
	assert_vector(pit.size).is_equal(Vector2i(4, 4))
	assert_int(pit.coin).is_equal(45)
	assert_int(int(pit.adds["recreation_slots"])).is_equal(8)
	assert_str(String(pit.data["training_for"])).is_equal("lookout")
	assert_int(int((pit.data["slot_kinds"] as Dictionary)["fighter"])).is_equal(2)
	assert_int(int(catalog.get_piece(&"ale_barrel").data["drink_supplies"])).is_equal(1)
	assert_int(int(catalog.get_piece(&"string_lanterns").adds["lamps"])).is_equal(1)
	for p: FurniturePiece in catalog.pieces_for_zone(ZONE):
		assert_bool(ResourceLoader.exists(p.glb)).is_true()


func test_zone_is_locked_and_not_buildable() -> void:
	var catalog := RoomCatalog.load_file()
	assert_bool(catalog.has_type(ZONE)).is_true()
	assert_bool(catalog.is_unlocked(ZONE)).is_false()
	assert_bool(catalog.unlocked_ids().has(ZONE)).is_false()
	assert_int(catalog.cost_per_tile(ZONE)).is_equal(5)
	assert_vector(catalog.min_size(ZONE)).is_equal(Vector2i(3, 3))
	assert_str(String(catalog.slot_key(ZONE))).is_equal("recreation_slots")

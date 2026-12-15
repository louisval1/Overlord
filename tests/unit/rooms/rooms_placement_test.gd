extends GdUnitTestSuite
## PlacementValidator rules and their order.

const RECT := Rect2i(4, 0, 3, 3)


func _open() -> MapData:
	return RoomsFixtures.map_of(RoomsFixtures.OPEN_MAP)


func _reason(result: PlacementResult) -> String:
	return String(result.reason)


func test_valid_room_is_ok_with_cost() -> void:
	var result := RoomsFixtures.validate(&"cellar_kitchen", RECT, _open(), RoomsFixtures.registry_with_cc())
	assert_bool(result.ok).is_true()
	assert_int(result.cost).is_equal(RoomsFixtures.rooms().cost_per_tile(&"cellar_kitchen") * RECT.get_area())
	assert_str(result.text).is_equal("")


func test_unknown_type() -> void:
	var result := RoomsFixtures.validate(&"nope", RECT, _open(), RoomsFixtures.registry_with_cc())
	assert_str(_reason(result)).is_equal("unknown_type")


func test_locked_type() -> void:
	var result := RoomsFixtures.validate(&"cartographers_crypt", RECT, _open(), RoomsFixtures.registry_with_cc())
	assert_str(_reason(result)).is_equal("locked")


func test_out_of_bounds() -> void:
	var result := RoomsFixtures.validate(&"fences_hoard", Rect2i(10, 0, 3, 2), _open(), RoomsFixtures.registry_with_cc())
	assert_str(_reason(result)).is_equal("out_of_bounds")
	assert_array(result.bad_cells).contains_exactly([Vector2i(12, 0), Vector2i(12, 1)])


func test_not_dug_reports_undug_cells() -> void:
	var map := RoomsFixtures.map_of(RoomsFixtures.SPLIT_MAP)
	var result := RoomsFixtures.validate(&"fences_hoard", Rect2i(5, 0, 2, 2), map, RoomsFixtures.registry_with_cc())
	assert_str(_reason(result)).is_equal("not_dug")
	assert_array(result.bad_cells).contains_exactly([Vector2i(6, 0), Vector2i(6, 1)])
	assert_str(result.text).is_equal("All tiles must be dug floor.")


func test_overlap_reports_occupied_cells() -> void:
	var result := RoomsFixtures.validate(&"fences_hoard", Rect2i(2, 2, 2, 2), _open(), RoomsFixtures.registry_with_cc())
	assert_str(_reason(result)).is_equal("overlap")
	assert_array(result.bad_cells).contains_exactly([Vector2i(2, 2)])


func test_too_small() -> void:
	var result := RoomsFixtures.validate(&"cellar_kitchen", Rect2i(4, 0, 2, 3), _open(), RoomsFixtures.registry_with_cc())
	assert_str(_reason(result)).is_equal("too_small")
	assert_str(result.text).is_equal("Too small: needs at least 3 x 3.")


func test_min_size_accepts_both_orientations() -> void:
	# No shipped unlocked zone has a non-square minimum, so inject a 2x3 one.
	var data: Dictionary = DataFile.load_dict(RoomCatalog.PATH)
	data["types"]["bone_bunks"]["min_size"] = [2, 3]
	var catalog: RoomCatalog = RoomCatalog.from_json_text(JSON.stringify(data))
	var registry := RoomsFixtures.registry_with_cc()
	var wallet := Wallet.new(100000, 100000)
	var tiles: TileCatalog = RoomsFixtures.tiles()
	assert_bool(PlacementValidator.validate(&"bone_bunks", Rect2i(4, 0, 2, 3), _open(), tiles, catalog, registry, wallet).ok).is_true()
	assert_bool(PlacementValidator.validate(&"bone_bunks", Rect2i(4, 0, 3, 2), _open(), tiles, catalog, registry, wallet).ok).is_true()
	assert_str(_reason(PlacementValidator.validate(&"bone_bunks", Rect2i(4, 0, 2, 2), _open(), tiles, catalog, registry, wallet))).is_equal("too_small")


func test_command_center_is_unique() -> void:
	var result := RoomsFixtures.validate(&"guildmasters_table", Rect2i(6, 0, 3, 3), _open(), RoomsFixtures.registry_with_cc())
	assert_str(_reason(result)).is_equal("table_exists")


func test_command_center_allowed_first_anywhere_dug() -> void:
	var result := RoomsFixtures.validate(&"guildmasters_table", RoomsFixtures.CC_RECT, _open(), RoomRegistry.new())
	assert_bool(result.ok).is_true()
	assert_int(result.cost).is_equal(RoomsFixtures.rooms().cost_per_tile(&"guildmasters_table") * RoomsFixtures.CC_RECT.get_area())


func test_no_table_blocks_other_rooms() -> void:
	var result := RoomsFixtures.validate(&"fences_hoard", Rect2i(4, 0, 2, 2), _open(), RoomRegistry.new())
	assert_str(_reason(result)).is_equal("no_table")


func test_not_connected() -> void:
	var map := RoomsFixtures.map_of(RoomsFixtures.SPLIT_MAP)
	var result := RoomsFixtures.validate(&"fences_hoard", Rect2i(8, 0, 2, 2), map, RoomsFixtures.registry_with_cc())
	assert_str(_reason(result)).is_equal("not_connected")


func test_connected_through_another_room() -> void:
	var registry := RoomsFixtures.registry_with_cc()
	registry.add_room(&"fences_hoard", Rect2i(3, 0, 2, 2), 40)
	var result := RoomsFixtures.validate(&"fences_hoard", Rect2i(5, 0, 2, 2), _open(), registry)
	assert_bool(result.ok).is_true()


func test_cannot_afford() -> void:
	var cost: int = RoomCatalog.load_file().cost_per_tile(&"cellar_kitchen") * RECT.get_area() # from rooms.json
	var result := RoomsFixtures.validate(&"cellar_kitchen", RECT, _open(), RoomsFixtures.registry_with_cc(), cost - 1)
	assert_str(_reason(result)).is_equal("cannot_afford")
	assert_str(result.text).is_equal("Not enough coin: costs %d." % cost)
	assert_bool(RoomsFixtures.validate(&"cellar_kitchen", RECT, _open(), RoomsFixtures.registry_with_cc(), cost).ok).is_true()


## Shipped data charges no Supplies for zones (Z6), so the Supplies cost logic is
## exercised with a catalog that gives the kitchen 1 Supplies per tile.
func _supplies_catalog() -> RoomCatalog:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RoomCatalog.PATH))
	data["types"]["cellar_kitchen"]["supplies_per_tile"] = 1
	return RoomCatalog.from_json_text(JSON.stringify(data))


func test_cannot_afford_supplies() -> void:
	# cellar_kitchen 3x3 = 9 tiles x 1 Supplies/tile (injected catalog).
	var registry := RoomsFixtures.registry_with_cc()
	var catalog := _supplies_catalog()
	var short := PlacementValidator.validate(&"cellar_kitchen", RECT, _open(), RoomsFixtures.tiles(), catalog, registry, Wallet.new(100000, 8))
	assert_str(_reason(short)).is_equal("cannot_afford_supplies")
	assert_str(short.text).is_equal("Not enough Supplies: needs 9.")
	assert_int(short.supplies_cost).is_equal(9)
	var enough := PlacementValidator.validate(&"cellar_kitchen", RECT, _open(), RoomsFixtures.tiles(), catalog, registry, Wallet.new(100000, 9))
	assert_bool(enough.ok).is_true()


func test_order_cannot_afford_coin_beats_supplies() -> void:
	var result := RoomsFixtures.validate(&"cellar_kitchen", RECT, _open(), RoomsFixtures.registry_with_cc(), 0, 0)
	assert_str(_reason(result)).is_equal("cannot_afford")


func test_order_overlap_beats_cannot_afford_supplies() -> void:
	var result := RoomsFixtures.validate(&"fences_hoard", Rect2i(2, 2, 2, 2), _open(), RoomsFixtures.registry_with_cc(), 100000, 0)
	assert_str(_reason(result)).is_equal("overlap")


func test_order_not_dug_beats_too_small() -> void:
	var map := RoomsFixtures.map_of(RoomsFixtures.SPLIT_MAP)
	var result := RoomsFixtures.validate(&"cellar_kitchen", Rect2i(5, 0, 2, 1), map, RoomsFixtures.registry_with_cc())
	assert_str(_reason(result)).is_equal("not_dug")


func test_order_overlap_beats_cannot_afford() -> void:
	var result := RoomsFixtures.validate(&"fences_hoard", Rect2i(2, 2, 2, 2), _open(), RoomsFixtures.registry_with_cc(), 0)
	assert_str(_reason(result)).is_equal("overlap")


func test_same_rect_valid_for_every_drag_direction() -> void:
	var map := _open()
	var registry := RoomsFixtures.registry_with_cc()
	var corners: Array[Array] = [
		[Vector2i(4, 0), Vector2i(6, 2)], [Vector2i(6, 2), Vector2i(4, 0)],
		[Vector2i(6, 0), Vector2i(4, 2)], [Vector2i(4, 2), Vector2i(6, 0)]]
	for pair: Array in corners:
		var rect: Rect2i = CellRect.from_cells(pair[0], pair[1], map.size())
		var result := RoomsFixtures.validate(&"cellar_kitchen", rect, map, registry)
		assert_bool(result.ok).is_true()
		assert_int(result.cost).is_equal(RoomCatalog.load_file().cost_per_tile(&"cellar_kitchen") * rect.get_area())


func test_no_zone_type_has_a_max_size() -> void:
	var catalog: RoomCatalog = RoomCatalog.load_file()
	for id: StringName in catalog.type_ids():
		assert_vector(catalog.max_size(id)).is_equal(Vector2i.ZERO)


func test_table_zone_accepts_any_size_from_3x3_and_zone_costs_come_from_data() -> void:
	var catalog: RoomCatalog = RoomCatalog.load_file()
	assert_vector(catalog.min_size(&"guildmasters_table")).is_equal(Vector2i(3, 3))
	assert_vector(catalog.min_size(&"cellar_kitchen")).is_equal(Vector2i(3, 3))
	assert_int(catalog.cost_per_tile(&"guildmasters_table")).is_equal(10)
	for id: StringName in [&"bone_bunks", &"lamp_cistern", &"fences_hoard", &"cellar_kitchen"]:
		assert_int(catalog.cost_per_tile(id)).is_equal(5)
	for id: StringName in [&"bone_bunks", &"lamp_cistern", &"fences_hoard"]:
		assert_vector(catalog.min_size(id)).is_equal(Vector2i(2, 2))
	for id: StringName in catalog.type_ids():
		assert_int(catalog.supplies_per_tile(id)).is_equal(0)

extends GdUnitTestSuite
## Built solid furniture (tables) blocks walking; beds and unbuilt pieces do not.


func _rule(registry: FurnitureRegistry, catalog: FurnitureCatalog) -> Walkability:
	var rule := Walkability.new(RoomsFixtures.map_of(RoomsFixtures.OPEN_MAP), RoomsFixtures.tiles(), RoomRegistry.new(), RoomsFixtures.rooms())
	rule.bind_furniture(registry, catalog)
	return rule


func test_built_table_blocks_but_unbuilt_table_and_built_bunk_do_not() -> void:
	var catalog := FurnitureCatalog.load_file()
	var registry := FurnitureRegistry.new()
	var rule: Walkability = _rule(registry, catalog)
	var table: PlacedFurniture = registry.add(catalog.get_piece(&"map_table"), 1, Vector2i(1, 1), 0, false)
	assert_bool(rule.is_walkable(Vector2i(1, 1))).is_true() # a foundation can be stood on and built
	registry.mark_built(table.id)
	assert_bool(rule.is_walkable(Vector2i(1, 1))).is_false()
	registry.add(catalog.get_piece(&"bunk"), 1, Vector2i(5, 3), 0, true)
	assert_bool(rule.is_walkable(Vector2i(5, 3))).is_true() # usable piece: units climb in


func test_station_work_cells_are_walkable_even_when_the_piece_is_solid() -> void:
	# A chest or survey desk is solid: its work cell must be a free tile beside it, or nobody can work it.
	var catalog := FurnitureCatalog.load_file()
	var registry := FurnitureRegistry.new()
	var rooms := RoomRegistry.new()
	var room_catalog := RoomCatalog.load_file()
	room_catalog.bind_furniture(registry, catalog)
	var rule := Walkability.new(RoomsFixtures.map_of(RoomsFixtures.OPEN_MAP), RoomsFixtures.tiles(), rooms, room_catalog)
	rule.bind_furniture(registry, catalog)
	for spec: Array in [[&"fences_hoard", &"chest_closed", Rect2i(1, 1, 3, 3)], [&"cartographers_crypt", &"survey_desk", Rect2i(6, 1, 3, 3)]]:
		var room: PlacedRoom = rooms.add_room(spec[0], spec[2], 0)
		registry.add(catalog.get_piece(spec[1]), room.id, (spec[2] as Rect2i).position, 0, true)
		var cells: Array[Vector2i] = room_catalog.station_cells(room)
		assert_int(cells.size()).override_failure_message("%s has a station" % spec[0]).is_equal(1)
		assert_bool(rule.is_walkable(cells[0])).override_failure_message("%s station cell %s is walkable" % [spec[0], cells[0]]).is_true()

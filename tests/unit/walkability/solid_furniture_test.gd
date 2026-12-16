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

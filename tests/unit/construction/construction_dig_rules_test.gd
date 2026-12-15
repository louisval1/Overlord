extends GdUnitTestSuite
## DigRules and CellRect: which cells dig, rectangle handling, cell_changed.

const FULL_TILES := "res://assets/data/tiles.json"
const DUG: StringName = &"floor"


func _catalog() -> TileCatalog:
	return TileCatalog.load_file(FULL_TILES)


## 5x1 map: soft, hard, ore, bedrock, floor.
func _row_map() -> MapData:
	return MapLoader.parse("shob.\n", _catalog())["map"]


func test_soft_hard_and_ore_can_be_dug() -> void:
	var map := _row_map()
	var catalog := _catalog()
	assert_bool(DigRules.can_dig(map, catalog, Vector2i(0, 0))).is_true()
	assert_bool(DigRules.can_dig(map, catalog, Vector2i(1, 0))).is_true()
	assert_bool(DigRules.can_dig(map, catalog, Vector2i(2, 0))).is_true()


func test_bedrock_floor_and_out_of_map_cannot_be_dug() -> void:
	var map := _row_map()
	var catalog := _catalog()
	assert_bool(DigRules.can_dig(map, catalog, Vector2i(3, 0))).is_false()
	assert_bool(DigRules.can_dig(map, catalog, Vector2i(4, 0))).is_false()
	assert_bool(DigRules.can_dig(map, catalog, Vector2i(-1, 0))).is_false()
	assert_bool(DigRules.can_dig(map, catalog, Vector2i(5, 0))).is_false()


func test_dug_cell_becomes_floor() -> void:
	var map := _row_map()
	var dug: Array[Vector2i] = DigRules.dig_rect(map, _catalog(), Rect2i(2, 0, 1, 1), DUG)
	assert_array(dug).is_equal([Vector2i(2, 0)])
	assert_str(String(map.get_kind(Vector2i(2, 0)))).is_equal("floor")


func test_mixed_rect_digs_only_valid_cells_and_returns_them() -> void:
	var map := _row_map()
	var dug: Array[Vector2i] = DigRules.dig_rect(map, _catalog(), Rect2i(0, 0, 5, 1), DUG)
	assert_array(dug).is_equal([Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)])
	assert_str(String(map.get_kind(Vector2i(3, 0)))).is_equal("bedrock")
	assert_int(map.count_kind(DUG)).is_equal(4)


func test_rect_partly_outside_map_skips_outside_cells() -> void:
	var map := _row_map()
	var dug: Array[Vector2i] = DigRules.dig_rect(map, _catalog(), Rect2i(-2, -1, 5, 3), DUG)
	assert_int(dug.size()).is_equal(3)


func test_rect_of_only_invalid_cells_digs_nothing() -> void:
	var map := _row_map()
	var dug: Array[Vector2i] = DigRules.dig_rect(map, _catalog(), Rect2i(3, 0, 2, 1), DUG)
	assert_array(dug).is_empty()


func test_unknown_or_empty_dug_kind_digs_nothing() -> void:
	var map := _row_map()
	assert_array(DigRules.dig_rect(map, _catalog(), Rect2i(0, 0, 3, 1), &"")).is_empty()
	assert_array(DigRules.dig_rect(map, _catalog(), Rect2i(0, 0, 3, 1), &"lava")).is_empty()
	assert_int(map.count_kind(&"soft_rock")).is_equal(1)


func test_count_diggable_matches_dig() -> void:
	var map := _row_map()
	assert_int(DigRules.count_diggable(map, _catalog(), Rect2i(0, 0, 5, 1))).is_equal(3)


func test_cell_changed_fires_once_per_dug_cell() -> void:
	var map := _row_map()
	var changes: Array[Vector2i] = []
	map.cell_changed.connect(func(c: Vector2i, _o: StringName, _n: StringName) -> void: changes.append(c))
	DigRules.dig_rect(map, _catalog(), Rect2i(0, 0, 5, 1), DUG)
	assert_array(changes).is_equal([Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)])


func test_cell_rect_same_for_all_four_drag_directions() -> void:
	var size := Vector2i(10, 10)
	var expected := Rect2i(2, 3, 4, 3)
	assert_that(CellRect.from_cells(Vector2i(2, 3), Vector2i(5, 5), size)).is_equal(expected)
	assert_that(CellRect.from_cells(Vector2i(5, 5), Vector2i(2, 3), size)).is_equal(expected)
	assert_that(CellRect.from_cells(Vector2i(5, 3), Vector2i(2, 5), size)).is_equal(expected)
	assert_that(CellRect.from_cells(Vector2i(2, 5), Vector2i(5, 3), size)).is_equal(expected)


func test_cell_rect_single_cell_is_one_by_one() -> void:
	assert_that(CellRect.from_cells(Vector2i(4, 4), Vector2i(4, 4), Vector2i(10, 10))).is_equal(Rect2i(4, 4, 1, 1))


func test_cell_rect_clamps_to_map_edges() -> void:
	var size := Vector2i(10, 8)
	assert_that(CellRect.from_cells(Vector2i(-3, -2), Vector2i(2, 1), size)).is_equal(Rect2i(0, 0, 3, 2))
	assert_that(CellRect.from_cells(Vector2i(8, 6), Vector2i(14, 12), size)).is_equal(Rect2i(8, 6, 2, 2))


func test_cell_rect_entirely_outside_is_empty() -> void:
	var rect: Rect2i = CellRect.from_cells(Vector2i(20, 20), Vector2i(22, 22), Vector2i(10, 10))
	assert_bool(rect.has_area()).is_false()


func test_construction_config_loads_data_file() -> void:
	var config := ConstructionConfig.load_file()
	assert_str(String(config.dug_kind)).is_equal("floor")
	assert_bool(_catalog().has_kind(config.dug_kind)).is_true()
	assert_float(config.status_seconds).is_greater(0.0)

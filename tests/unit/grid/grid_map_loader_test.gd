extends GdUnitTestSuite


func test_parse_valid_map_builds_cells() -> void:
	var result := MapLoader.parse(GridFixtures.SMALL_MAP, GridFixtures.catalog())
	assert_str(result["error"]).is_empty()
	var map: MapData = result["map"]
	assert_that(map.size()).is_equal(Vector2i(4, 3))
	assert_str(String(map.get_kind(Vector2i(1, 1)))).is_equal("floor")
	assert_str(String(map.get_kind(Vector2i(0, 2)))).is_equal("soft_rock")
	assert_int(map.count_kind(&"floor")).is_equal(3)


func test_parse_windows_line_endings_ok() -> void:
	var result := MapLoader.parse("bb\r\n..\r\n", GridFixtures.catalog())
	assert_str(result["error"]).is_empty()
	assert_that((result["map"] as MapData).size()).is_equal(Vector2i(2, 2))


func test_parse_ragged_row_reports_error() -> void:
	var result := MapLoader.parse("bbb\nbb\n", GridFixtures.catalog())
	assert_that(result["map"]).is_null()
	assert_str(result["error"]).contains("row 1")


func test_parse_unknown_symbol_reports_error() -> void:
	var result := MapLoader.parse("b?\n", GridFixtures.catalog())
	assert_that(result["map"]).is_null()
	assert_str(result["error"]).contains("unknown symbol")


func test_parse_empty_reports_error() -> void:
	assert_str(MapLoader.parse("", GridFixtures.catalog())["error"]).is_equal("map is empty")

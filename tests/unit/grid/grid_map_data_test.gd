extends GdUnitTestSuite


func test_new_map_is_filled_with_given_kind() -> void:
	var map := MapData.new(3, 2, &"floor")
	assert_int(map.count_kind(&"floor")).is_equal(6)
	assert_that(map.size()).is_equal(Vector2i(3, 2))


func test_set_then_get_returns_kind() -> void:
	var map := MapData.new(3, 2, &"floor")
	assert_bool(map.set_kind(Vector2i(2, 1), &"soft_rock")).is_true()
	assert_str(String(map.get_kind(Vector2i(2, 1)))).is_equal("soft_rock")


func test_outside_cells_read_as_bedrock_and_ignore_writes() -> void:
	var map := MapData.new(3, 2, &"floor")
	assert_str(String(map.get_kind(Vector2i(-1, 0)))).is_equal("bedrock")
	assert_str(String(map.get_kind(Vector2i(3, 0)))).is_equal("bedrock")
	assert_bool(map.set_kind(Vector2i(0, 2), &"soft_rock")).is_false()
	assert_int(map.count_kind(&"floor")).is_equal(6)


func test_in_bounds_edges() -> void:
	var map := MapData.new(3, 2)
	assert_bool(map.in_bounds(Vector2i(0, 0))).is_true()
	assert_bool(map.in_bounds(Vector2i(2, 1))).is_true()
	assert_bool(map.in_bounds(Vector2i(2, 2))).is_false()

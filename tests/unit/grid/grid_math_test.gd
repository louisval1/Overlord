extends GdUnitTestSuite


func test_cell_to_world_is_cell_centre() -> void:
	assert_vector(GridMath.cell_to_world(Vector2i(3, 5), 1.5)).is_equal(Vector3(3.5, 1.5, 5.5))


func test_world_to_cell_round_trip() -> void:
	for cell: Vector2i in [Vector2i(0, 0), Vector2i(7, 2), Vector2i(63, 63)]:
		assert_that(GridMath.world_to_cell(GridMath.cell_to_world(cell))).is_equal(cell)


func test_world_to_cell_negative_floors_down() -> void:
	assert_that(GridMath.world_to_cell(Vector3(-0.2, 0.0, 0.3))).is_equal(Vector2i(-1, 0))


func test_map_center() -> void:
	assert_vector(GridMath.map_center(Vector2i(64, 32))).is_equal(Vector3(32.0, 0.0, 16.0))

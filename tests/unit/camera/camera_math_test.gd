extends GdUnitTestSuite


func test_zoom_in_shrinks_and_clamps() -> void:
	assert_float(CameraMath.step_zoom(20.0, 1, 2.0, 8.0, 60.0)).is_equal_approx(10.0, 0.0001)
	assert_float(CameraMath.step_zoom(10.0, 1, 2.0, 8.0, 60.0)).is_equal_approx(8.0, 0.0001)


func test_zoom_out_grows_and_clamps() -> void:
	assert_float(CameraMath.step_zoom(20.0, -1, 2.0, 8.0, 60.0)).is_equal_approx(40.0, 0.0001)
	assert_float(CameraMath.step_zoom(40.0, -1, 2.0, 8.0, 60.0)).is_equal_approx(60.0, 0.0001)


func test_yaw_for_index_wraps() -> void:
	assert_float(CameraMath.yaw_for_index(45.0, 90.0, 1)).is_equal_approx(135.0, 0.0001)
	assert_float(CameraMath.yaw_for_index(45.0, 90.0, 4)).is_equal_approx(45.0, 0.0001)
	assert_float(CameraMath.yaw_for_index(45.0, 90.0, -1)).is_equal_approx(315.0, 0.0001)


func test_pan_up_at_yaw_zero_moves_toward_negative_z() -> void:
	var move := CameraMath.pan_direction(Vector2(0.0, 1.0), 0.0)
	assert_vector(move).is_equal_approx(Vector3(0.0, 0.0, -1.0), Vector3.ONE * 0.0001)


func test_pan_right_at_yaw_90_moves_toward_negative_z() -> void:
	var move := CameraMath.pan_direction(Vector2(1.0, 0.0), 90.0)
	assert_vector(move).is_equal_approx(Vector3(0.0, 0.0, -1.0), Vector3.ONE * 0.0001)


func test_pan_no_input_is_zero() -> void:
	assert_vector(CameraMath.pan_direction(Vector2.ZERO, 45.0)).is_equal(Vector3.ZERO)


func test_clamp_focus_stays_in_map() -> void:
	assert_vector(CameraMath.clamp_focus(Vector3(-5.0, 3.0, 70.0), Vector2i(64, 64))).is_equal(Vector3(0.0, 0.0, 64.0))


func test_edge_pan_corners_and_centre() -> void:
	var size := Vector2(1280.0, 720.0)
	assert_that(CameraMath.edge_pan_input(Vector2(5.0, 5.0), size, 12.0)).is_equal(Vector2(-1.0, 1.0))
	assert_that(CameraMath.edge_pan_input(Vector2(1275.0, 715.0), size, 12.0)).is_equal(Vector2(1.0, -1.0))
	assert_that(CameraMath.edge_pan_input(Vector2(640.0, 360.0), size, 12.0)).is_equal(Vector2.ZERO)
	assert_that(CameraMath.edge_pan_input(Vector2(-10.0, 360.0), size, 12.0)).is_equal(Vector2.ZERO)

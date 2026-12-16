extends GdUnitTestSuite
## CameraRig top-down view toggle (key V): pitch goes to straight down and back, data driven.

const CONFIG := {"pitch_degrees": -35.264, "top_down_pitch_degrees": -90.0, "camera_distance": 80.0, "zoom_start": 22.0, "start_yaw_degrees": 45.0, "top_down_yaw_offset": -45.0}


func _rig() -> CameraRig:
	var rig := CameraRig.new()
	add_child(rig)
	auto_free(rig)
	rig.configure(CONFIG, Vector2i(64, 64), Vector3(32.0, 0.0, 32.0))
	return rig


func _pitch_of(rig: CameraRig) -> float:
	return (rig.get_node("Pitch") as Node3D).rotation_degrees.x


func test_starts_isometric() -> void:
	var rig: CameraRig = _rig()
	assert_bool(rig.is_top_down()).is_false()
	assert_float(_pitch_of(rig)).is_equal_approx(-35.264, 0.001)


func test_top_down_is_straight_down_and_toggles_back() -> void:
	var rig: CameraRig = _rig()
	rig.set_top_down(true, false)
	assert_bool(rig.is_top_down()).is_true()
	assert_float(_pitch_of(rig)).is_equal_approx(-90.0, 0.001)
	rig.toggle_top_down()
	assert_bool(rig.is_top_down()).is_false()


func test_view_changed_signal_and_same_state_is_a_no_op() -> void:
	var rig: CameraRig = _rig()
	var seen: Array = []
	rig.view_changed.connect(func(on: bool) -> void: seen.append(on))
	rig.set_top_down(false, false)
	rig.set_top_down(true, false)
	assert_array(seen).is_equal([true])


func test_rotation_and_zoom_still_work_in_top_down() -> void:
	var rig: CameraRig = _rig()
	rig.set_top_down(true, false)
	rig.rotate_step(1)
	assert_int(rig.rotation_index()).is_equal(1)
	assert_float(rig.camera.size).is_equal_approx(22.0, 0.001)


func test_top_down_squares_the_grid_and_returns_to_the_iso_yaw() -> void:
	var rig: CameraRig = _rig()
	rig.set_top_down(true, false)
	assert_float(rig.rotation_degrees.y).is_equal_approx(0.0, 0.001)
	rig.set_top_down(false, false)
	assert_float(rig.rotation_degrees.y).is_equal_approx(45.0, 0.001)

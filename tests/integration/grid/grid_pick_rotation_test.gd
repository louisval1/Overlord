extends GdUnitTestSuite
## Integration: picking through the real CameraRig camera. The screen centre
## ray passes through the rig's focus point, so on a flat floor it must pick
## the focus cell at every one of the four rotations.

const WINDOW_SIZE := Vector2i(1280, 720)
const MAP_SIZE: int = 21
const FOCUS_CELL := Vector2i(10, 10)

var _original_window_size := Vector2i.ZERO


func before_test() -> void:
	_original_window_size = get_tree().root.size
	get_tree().root.size = WINDOW_SIZE


func after_test() -> void:
	get_tree().root.size = _original_window_size


func _rig(map: MapData) -> CameraRig:
	var rig: CameraRig = auto_free(CameraRig.new())
	add_child(rig)
	rig.configure(DataFile.load_dict("res://assets/data/camera.json"), map.size(), GridMath.cell_to_world(FOCUS_CELL))
	rig.camera.make_current()
	return rig


func test_screen_centre_picks_focus_cell_at_all_four_rotations() -> void:
	var catalog := GridFixtures.catalog()
	var map := MapData.new(MAP_SIZE, MAP_SIZE, &"floor")
	var rig := _rig(map)
	var yaw: float = rig.rotation_degrees.y
	var centre: Vector2 = Vector2(WINDOW_SIZE) * 0.5
	for i: int in 4:
		rig.rotation_degrees.y = yaw + 90.0 * i
		var cam: Camera3D = rig.camera
		var picked: Vector2i = CellPicker.pick(cam.project_ray_origin(centre), cam.project_ray_normal(centre), map, catalog)
		assert_that(picked).override_failure_message("rotation %d" % i).is_equal(FOCUS_CELL)


func test_pick_hits_tall_rock_cell_nearer_the_camera_at_every_rotation() -> void:
	# A rock block on the focus cell is hit on its top face from any side.
	var catalog := GridFixtures.catalog()
	var map := MapData.new(MAP_SIZE, MAP_SIZE, &"floor")
	map.set_kind(FOCUS_CELL, &"soft_rock")
	var rig := _rig(map)
	var yaw: float = rig.rotation_degrees.y
	var centre: Vector2 = Vector2(WINDOW_SIZE) * 0.5
	for i: int in 4:
		rig.rotation_degrees.y = yaw + 90.0 * i
		var cam: Camera3D = rig.camera
		var picked: Vector2i = CellPicker.pick(cam.project_ray_origin(centre), cam.project_ray_normal(centre), map, catalog)
		# The ray reaches the 1.5 m top ~1.06 m before the focus along the view direction.
		assert_int(absi(picked.x - FOCUS_CELL.x)).is_less_equal(1)
		assert_int(absi(picked.y - FOCUS_CELL.y)).is_less_equal(1)

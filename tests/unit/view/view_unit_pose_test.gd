extends GdUnitTestSuite
## Unit pose picking for crew models (pure logic).


func test_sleeping_beats_moving_and_working() -> void:
	assert_str(String(UnitPose.key(StaffMember.WORKING, true, true))).is_equal("sleep")


func test_moving_worker_walks_even_when_state_is_working() -> void:
	assert_str(String(UnitPose.key(StaffMember.WORKING, true, false))).is_equal("walk")


func test_standing_working_worker_uses_work_pose() -> void:
	assert_str(String(UnitPose.key(StaffMember.WORKING, false, false))).is_equal("work")


func test_standing_idle_worker_uses_idle_pose() -> void:
	assert_str(String(UnitPose.key(StaffMember.IDLE, false, false))).is_equal("idle")


func test_walk_alternates_between_a_and_b_each_swap_period() -> void:
	assert_str(String(UnitPose.pose_file_key(UnitPose.WALK, 0.0, 0.25))).is_equal("walk_a")
	assert_str(String(UnitPose.pose_file_key(UnitPose.WALK, 0.26, 0.25))).is_equal("walk_b")
	assert_str(String(UnitPose.pose_file_key(UnitPose.WALK, 0.51, 0.25))).is_equal("walk_a")


func test_non_walk_pose_maps_to_itself() -> void:
	assert_str(String(UnitPose.pose_file_key(UnitPose.WORK, 3.0, 0.25))).is_equal("work")


func test_zero_swap_period_stays_on_walk_a() -> void:
	assert_str(String(UnitPose.pose_file_key(UnitPose.WALK, 5.0, 0.0))).is_equal("walk_a")


func test_resolve_falls_back_to_idle_then_empty() -> void:
	assert_str(String(UnitPose.resolve(&"sleep", [&"idle", &"walk_a"]))).is_equal("idle")
	assert_str(String(UnitPose.resolve(&"sleep", [&"walk_a"]))).is_equal("")


func test_config_file_has_runner_and_lookout_roles_with_existing_models() -> void:
	var cfg: Dictionary = UnitPose.load_file()
	assert_float(float(cfg.get("target_height", 0.0))).is_greater(0.0)
	for role: String in ["runner", "lookout"]:
		var def: Dictionary = (cfg["roles"] as Dictionary)[role]
		for path: String in (def["poses"] as Dictionary).values():
			assert_bool(ResourceLoader.exists(path)).is_true()

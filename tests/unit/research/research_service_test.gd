extends GdUnitTestSuite
## Research projects: prerequisites, one at a time, completion, effects, save round trip.

var _rooms: RoomCatalog
var _research: ResearchService


func before_test() -> void:
	_rooms = RoomCatalog.load_file()
	_research = ResearchService.load_file(_rooms)
	ResearchService.shared = null


func after_test() -> void:
	ResearchService.shared = null


func test_shipped_tree_has_three_branches_of_six() -> void:
	assert_int(_research.project_ids().size()).is_equal(18)
	assert_int(_research.branch_ids().size()).is_equal(3)
	for b: Variant in _research.branch_ids():
		var n: int = 0
		for id: StringName in _research.project_ids():
			if _research.branch_of(id) == StringName(String(b)):
				n += 1
		assert_int(n).is_equal(6)


func test_every_prerequisite_exists() -> void:
	for id: StringName in _research.project_ids():
		for r: StringName in _research.requires_of(id):
			assert_bool(_research.project_ids().has(r)).override_failure_message("%s needs %s" % [id, r]).is_true()


func test_locked_until_prerequisite_done_and_one_at_a_time() -> void:
	assert_str(String(_research.start(&"warding_chalk")["reason"])).is_equal("locked")
	assert_bool(_research.start(&"better_picks")["ok"]).is_true()
	assert_str(String(_research.start(&"lamp_oil_blends")["reason"])).is_equal("busy")


func test_points_complete_a_project_and_unlock_the_next() -> void:
	_research.start(&"better_picks")
	_research.add_points(29.0)
	assert_bool(_research.is_done(&"better_picks")).is_false()
	_research.add_points(1.0)
	assert_bool(_research.is_done(&"better_picks")).is_true()
	assert_bool(_research.has_active()).is_false()
	assert_bool(_research.is_available(&"shoring_frames")).is_true()


func test_points_without_a_project_are_ignored() -> void:
	_research.add_points(50.0)
	assert_float(_research.total_made()).is_equal(0.0)


func test_modifier_effect_adds_up() -> void:
	assert_float(_research.modifier(&"dig_speed")).is_equal(0.0)
	_research.start(&"better_picks")
	_research.add_points(30.0)
	_research.start(&"shoring_frames")
	_research.add_points(50.0)
	assert_float(_research.modifier(&"dig_speed")).is_equal_approx(0.20, 0.0001)


func test_unlock_room_effect_makes_the_zone_buildable() -> void:
	assert_bool(_rooms.is_unlocked(&"watchers_nook")).is_false()
	for id: StringName in [&"reading_the_bones", &"warding_chalk", &"echo_listening"]:
		assert_bool(_research.start(id)["ok"]).is_true()
		_research.add_points(float(_research.cost_of(id)))
	assert_bool(_rooms.is_unlocked(&"watchers_nook")).is_true()


func test_cancel_loses_the_points() -> void:
	_research.start(&"better_picks")
	_research.add_points(10.0)
	_research.cancel()
	assert_bool(_research.has_active()).is_false()
	assert_float(_research.progress()).is_equal(0.0)


func test_capture_and_restore_round_trip() -> void:
	_research.start(&"lamp_oil_blends")
	_research.add_points(30.0)
	_research.start(&"better_picks")
	_research.add_points(12.0)
	var saved: Dictionary = _research.capture()
	var fresh := ResearchService.load_file(RoomCatalog.load_file())
	fresh.restore(JSON.parse_string(JSON.stringify(saved)))
	assert_bool(fresh.is_done(&"lamp_oil_blends")).is_true()
	assert_str(String(fresh.active())).is_equal("better_picks")
	assert_float(fresh.progress()).is_equal_approx(12.0, 0.001)
	assert_float(fresh.modifier(&"lamp_bonus")).is_equal_approx(0.25, 0.0001)


func test_shared_bonus_reads_the_running_game() -> void:
	assert_float(ResearchService.bonus(&"dig_speed")).is_equal(0.0)
	ResearchService.shared = _research
	_research.start(&"better_picks")
	_research.add_points(30.0)
	assert_float(ResearchService.bonus(&"dig_speed")).is_equal_approx(0.10, 0.0001)


func _finish(id: StringName) -> void:
	for r: StringName in _research.requires_of(id):
		if not _research.is_done(r):
			_finish(r)
	_research.start(id)
	_research.add_points(1000.0)


func test_defence_projects_have_live_modifiers() -> void:
	ResearchService.shared = _research
	assert_float(ResearchService.bonus(&"heal_speed")).is_equal(0.0)
	_finish(&"salves_and_poultices")
	_finish(&"trap_engineering")
	_finish(&"master_locks")
	assert_float(ResearchService.bonus(&"heal_speed")).is_equal_approx(0.5, 0.001)
	assert_float(ResearchService.bonus(&"trap_reset_cut")).is_equal_approx(0.5, 0.001)
	assert_float(ResearchService.bonus(&"lock_bonus")).is_equal_approx(0.25, 0.001)

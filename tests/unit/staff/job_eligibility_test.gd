extends GdUnitTestSuite
## Job eligibility by role (staff.json roles.<id>.jobs): a Lookout (guard) never takes
## Runner jobs; unlisted roles use the runner's list; JobSelector honours the filter.

var _config: StaffConfig
var _eligibility: JobEligibility


func before_test() -> void:
	_config = StaffConfig.load_file()
	_eligibility = JobEligibility.new(_config)


func test_runner_may_take_every_job_type() -> void:
	for type_id: StringName in JobsConfig.load_file().type_ids():
		if type_id == &"research":
			continue # Tinkers only
		assert_bool(_eligibility.allows(&"runner", type_id)).override_failure_message("runner/%s" % type_id).is_true()
	assert_bool(_eligibility.allows(&"tinker", &"research")).is_true()
	assert_bool(_eligibility.allows(&"runner", &"research")).is_false()


func test_lookout_takes_no_runner_job() -> void:
	for type_id: StringName in JobsConfig.load_file().type_ids():
		assert_bool(_eligibility.allows(&"lookout", type_id)).override_failure_message("lookout/%s" % type_id).is_false()
	assert_bool(_eligibility.takes_any(&"lookout")).is_false()
	assert_bool(_eligibility.takes_any(&"runner")).is_true()


func test_other_roles_and_unknown_roles_use_the_runner_list() -> void:
	for role: StringName in [&"tinker", &"cutpurse", &"fixer", &"nonsense", &""]:
		assert_bool(_eligibility.allows(role, &"dig")).override_failure_message(String(role)).is_true()
		assert_bool(_eligibility.allows(role, &"sort_hoard")).is_true()


func test_selector_skips_job_types_the_worker_may_not_take() -> void:
	var w := CommandWorld.new()
	w.designate_rect(Rect2i(8, 4, 5, 1))
	var cell: Vector2i = Vector2i(8, 3)
	var none: int = JobSelector.choose(cell, w.board, w.priorities, w.nav, {}, func(_t: StringName) -> bool: return false)
	var any: int = JobSelector.choose(cell, w.board, w.priorities, w.nav, {}, func(_t: StringName) -> bool: return true)
	var unfiltered: int = JobSelector.choose(cell, w.board, w.priorities, w.nav)
	assert_int(none).is_equal(-1)
	assert_int(any).is_not_equal(-1)
	assert_int(unfiltered).is_equal(any)

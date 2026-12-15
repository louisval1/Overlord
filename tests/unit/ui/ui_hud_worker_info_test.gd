extends GdUnitTestSuite
## M3-S08: the info panel shows a worker, or the tile when no worker is there.

const TEXTS := {"texts": {"worker_skill": "Skill: %.2f", "worker_state": "State: %s", "worker_job": "Job: %s",
	"job_at": "%s at %d, %d", "job_none": "none", "state_idle": "Idle", "state_walking": "Walking",
	"state_working": "Working", "controls_hint": "hint",
	"worker_food": "Food: %d", "worker_rest": "Rest: %d", "worker_loyalty": "Loyalty: %d", "worker_debug": "[debug] informer: %s",
	"debug_yes": "yes", "debug_no": "no"}}


func _hud() -> Hud:
	var hud: Hud = auto_free(Hud.new())
	add_child(hud)
	hud.setup(TEXTS)
	return hud


func test_cell_with_worker_shows_name_skill_state_and_job() -> void:
	var world := StaffWorld.new("bbbbbbbb\nb.sssbbb\nbbbbbbbb\n", Vector2i(1, 1))
	world.hire(1)
	JobDesignation.designate(world.board, world.map, world.tiles, world.jobs_config, [Vector2i(2, 1)] as Array[Vector2i])
	world.controller.tick(1)
	var hud := _hud()
	var info := CellInfo.from_map(Vector2i(1, 1), world.map, world.tiles)
	info.worker = world.controller.worker_info(1)
	hud.show_cell(info)
	assert_str(hud.info_title_text()).is_equal(world.roster.members()[0].name)
	assert_str(hud.info_body_text()).contains("Skill: 1.00")
	assert_str(hud.info_body_text()).contains("State: Working")
	assert_str(hud.info_body_text()).contains("Job: Dig at 2, 1")


func test_cell_without_worker_shows_tile_info() -> void:
	var world := StaffWorld.new("bbbbbbbb\nb.sssbbb\nbbbbbbbb\n", Vector2i(1, 1))
	var hud := _hud()
	hud.show_cell(CellInfo.from_map(Vector2i(2, 1), world.map, world.tiles))
	assert_str(hud.info_title_text()).is_equal("Soft rock")
	assert_str(hud.info_body_text()).contains("Diggable: yes")
	assert_str(hud.info_body_text()).not_contains("Skill")


func test_idle_worker_shows_no_job() -> void:
	var world := StaffWorld.new("bbbbbbbb\nb.sssbbb\nbbbbbbbb\n", Vector2i(1, 1))
	world.hire(1)
	var hud := _hud()
	var info := CellInfo.from_map(Vector2i(1, 1), world.map, world.tiles)
	info.worker = world.controller.worker_info(1)
	hud.show_cell(info)
	assert_str(hud.info_body_text()).contains("State: Idle")
	assert_str(hud.info_body_text()).contains("Job: none")


func test_controls_hint_comes_from_data_and_stays_left_of_info_panel() -> void:
	var hud := _hud()
	assert_str(hud.hint_text()).is_equal("hint")
	var hint: Control = hud.get_node("Root/ControlsHint")
	assert_float(hint.offset_right).is_less_equal(-270.0)


func test_loyalty_line_only_below_threshold_and_informer_only_in_debug_line() -> void:
	var world := StaffWorld.new("bbbbbbbb\nb.sssbbb\nbbbbbbbb\n", Vector2i(1, 1))
	var member: StaffMember = world.hire(1)[0]
	var hud := _hud()
	hud.bind_loyalty_warn(40)
	member.food = 37.0
	member.rest = 80.0
	member.loyalty = 40
	var info := CellInfo.from_map(Vector2i(1, 1), world.map, world.tiles)
	info.worker = world.controller.worker_info(member.id)
	hud.show_cell(info)
	assert_str(hud.info_body_text()).contains("Food: 37")
	assert_str(hud.info_body_text()).contains("Rest: 80")
	assert_str(hud.info_body_text()).not_contains("Loyalty")
	assert_str(hud.info_body_text()).contains("informer: no")
	member.loyalty = 39
	member.informer = true
	info.worker = world.controller.worker_info(member.id)
	hud.show_cell(info)
	assert_str(hud.info_body_text()).contains("Loyalty: 39")
	assert_str(hud.info_body_text()).contains("informer: yes")

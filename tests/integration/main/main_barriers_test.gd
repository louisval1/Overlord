extends GdUnitTestSuite
## M4.5 batch 2: walls and a door placed through main's tool controller are
## built by a Runner, and the Runner's route then goes through the door.

const MAIN_SCENE := "res://src/main.tscn"
const X := 33 # wall edges between columns 33 and 34, rows 4-10 (the start cavern)


func test_wall_line_and_door_are_built_and_crossed() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	MainTableHelper.place_table_and_map_table(main)
	var service: RosterService = main.debug_roster_service()
	assert_bool(service.roster.hire(service.pool.candidates()[0])["ok"]).is_true()
	main.debug_wallet().credit(1000)
	main.debug_wallet().credit_supplies(100)
	var tools: ToolController = main.debug_tools()
	var barriers: BarrierRegistry = main.debug_barriers()
	tools.set_tool(ToolController.Tool.WALL)
	assert_bool(tools.set_tier_index(1)).is_true()
	tools.press_edge(Vector3i(X, 4, 0))
	tools.release_edge(Vector3i(X, 6, 0))
	tools.press_edge(Vector3i(X, 8, 0))
	tools.release_edge(Vector3i(X, 10, 0))
	assert_int(barriers.count()).is_equal(6)
	tools.set_tool(ToolController.Tool.DOOR)
	tools.click_edge(Vector3i(X, 7, 0))
	assert_int(barriers.count()).is_equal(7)
	var door: BarrierRecord = barriers.at_edge(Vector2i(X, 7), Vector2i(X + 1, 7))
	assert_str(door.state).is_equal(BarrierRecord.STATE_FOUNDATION)
	var steps: int = 0
	while steps < 3000 and barriers.all().any(func(r: BarrierRecord) -> bool: return not r.built):
		main._clock.advance(1.0)
		steps += 1
	for rec: BarrierRecord in barriers.all():
		assert_bool(rec.built).is_true()
	var nav: NavGrid = main.debug_nav()
	var route: Array[Vector2i] = nav.path(Vector2i(X - 1, 5), Vector2i(X + 2, 5))
	assert_bool(route.has(Vector2i(X, 7)) and route.has(Vector2i(X + 1, 7))).is_true()
	# A crossing opens the Auto door and it closes again after the delay.
	main.debug_door_control().notify_passage(door.id, &"runner")
	assert_str(door.state).is_equal(BarrierRecord.STATE_OPEN)
	for _i: int in 5:
		main._clock.advance(1.0)
	assert_str(door.state).is_equal(BarrierRecord.STATE_CLOSED)


func test_door_panel_opens_for_a_door_and_sets_the_mode() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	var door: BarrierRecord = main.debug_barriers().add(Vector2i(X, 7), Vector2i(X + 1, 7), &"door", &"normal", true)
	var panel: DoorPanel = main.debug_door_panel()
	assert_bool(panel.visible).is_false()
	panel.show_door(door.id)
	assert_bool(panel.visible).is_true()
	(panel.part("Mode_locked") as Button).pressed.emit()
	assert_str(door.mode).is_equal(BarrierRecord.MODE_LOCKED)
	assert_bool(main.debug_barrier_view().piece_node(door.id).has_node("Badge")).is_true()
	runner.simulate_key_pressed(KEY_U)
	await runner.await_input_processed()
	assert_str(door.mode).is_equal(BarrierRecord.MODE_AUTO)
	(panel.part("Remove") as Button).pressed.emit()
	assert_int(main.debug_barriers().count()).is_equal(0)
	assert_bool(panel.visible).is_false()


func test_door_panel_presets_copy_paste_and_upgrade_buttons() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	main._wallet.credit(500)
	main._wallet.credit_supplies(50)
	var source: BarrierRecord = main.debug_barriers().add(Vector2i(X, 7), Vector2i(X + 1, 7), &"door", &"normal", true)
	var target: BarrierRecord = main.debug_barriers().add(Vector2i(X, 9), Vector2i(X + 1, 9), &"door", &"normal", true)
	var panel: DoorPanel = main.debug_door_panel()
	panel.show_door(source.id)
	(panel.part("Mode_locked") as Button).pressed.emit()
	(panel.part("RoleDefenders") as Button).pressed.emit()
	assert_array(source.roles).is_equal([&"lookout"])
	(panel.part("Copy") as Button).pressed.emit()
	panel.show_door(target.id)
	(panel.part("Paste") as Button).pressed.emit()
	assert_str(target.mode).is_equal(BarrierRecord.MODE_LOCKED)
	assert_array(target.roles).is_equal([&"lookout"])
	(panel.part("Upgrade") as Button).pressed.emit()
	assert_str(target.tier).is_not_equal("normal")


func test_barrier_palette_lists_tiers_and_choosing_one_changes_the_placed_tier() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	var palette: BarrierPalette = main.debug_barrier_palette()
	var tools: ToolController = main.debug_tools()
	assert_bool(palette.visible).is_false()
	tools.set_tool(ToolController.Tool.WALL)
	assert_bool(palette.visible).is_true()
	var rows: Node = palette.find_child("Rows", true, false)
	assert_int(rows.get_child_count()).is_equal(tools.barrier_tier_ids().size())
	var second: Button = rows.get_child(1)
	second.pressed.emit()
	await runner.simulate_frames(2)
	assert_str(String(tools.tier())).is_equal(String(tools.barrier_tier_ids()[1]))
	tools.set_tool(ToolController.Tool.DOOR)
	assert_str((palette.find_child("Detail", true, false) as Label).text).contains("Cost:")
	tools.set_tool(ToolController.Tool.SELECT)
	assert_bool(palette.visible).is_false()

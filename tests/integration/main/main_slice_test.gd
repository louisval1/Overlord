extends GdUnitTestSuite
## Integration: the whole M4.5 first playable slice through the real main scene
## (M45-S15a): Table, two Lookouts, Hoard with chest, Holding Cells with door
## and cot, a wall line with a normal door, a burglar (the F5 path), breach,
## box-select and smart order, Down, bind, carry, cell, Ransom pays Coin.

const MAIN_SCENE := "res://src/main.tscn"
const WINDOW_SIZE := Vector2i(1280, 720)
const HOARD_RECT := Rect2i(27, 8, 3, 3)
const CELLS_RECT := Rect2i(34, 6, 4, 4)
const DOOR_A := Vector2i(31, 3)
const DOOR_B := Vector2i(31, 4)
const WALL_A := Vector2i(32, 3)
const WALL_B := Vector2i(32, 4)
const MAX_STEPS := 4000

var _original_window_size := Vector2i.ZERO


func before_test() -> void:
	_original_window_size = get_tree().root.size
	get_tree().root.size = WINDOW_SIZE


func after_test() -> void:
	get_tree().root.size = _original_window_size


func test_full_raid_slice_from_table_to_ransom() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	main._wallet.credit(5000)
	main._wallet.credit_supplies(500)

	# 1. Table zone complete.
	var table: PlacedRoom = MainTableHelper.place_table_and_map_table(main)
	assert_object(table).is_not_null()

	# 2. Two Lookouts hired through the roster service.
	var service: RosterService = main.debug_roster_service()
	for _i: int in 2:
		var hired: Dictionary = service.roster.hire(service.pool.candidates()[0], &"lookout")
		assert_bool(hired["ok"]).is_true()
	var lookouts: Array[int] = []
	for m: StaffMember in service.roster.members():
		assert_str(String(m.role)).is_equal("lookout")
		lookouts.append(m.id)
	assert_int(lookouts.size()).is_equal(2)
	# Lookouts now patrol by default; this slice (and its seeded fight) assumes they wait at the
	# spawn cell, so each gets a Guard order there (a guard spot is the same as standing still).
	for id: int in lookouts:
		assert_bool(main.debug_staff().give_order(id, Order.guard(main._construction.spawn_cell))).is_true()
	# This test walks the MANUAL order path (box-select, right-click capture), so the Lookouts
	# only notice a burglar within the old 4 cells. Autonomous catches at the shipped range
	# are covered by main_patrol_catch_test.gd.
	main.debug_engagement()._command.engage_radius = 4

	# 3. Fence's Hoard with a built chest.
	var hoard_placed: PlacementResult = main._service.try_place(&"fences_hoard", HOARD_RECT)
	assert_bool(hoard_placed.ok).is_true()
	var hoard: PlacedRoom = main._registry.room_at(HOARD_RECT.position)
	hoard.build_all()
	var chest: FurnitureResult = main.furniture_service().try_place(&"chest_closed", hoard.id, HOARD_RECT.position, 0)
	assert_bool(chest.ok).is_true()
	main.furniture_registry().mark_built(chest.item.id)

	# 4. Holding Cells with a cell door and a cot, both built.
	assert_bool(main._service.try_place(&"holding_cells", CELLS_RECT).ok).is_true()
	var cells: PlacedRoom = main._registry.room_at(CELLS_RECT.position)
	cells.build_all()
	var door_piece: FurnitureResult = main.furniture_service().try_place(&"cell_door", cells.id, CELLS_RECT.position, 0)
	assert_bool(door_piece.ok).is_true()
	main.furniture_registry().mark_built(door_piece.item.id)
	var cot_cell := Vector2i(35, 7)
	var cot: FurnitureResult = main.furniture_service().try_place(&"cot", cells.id, cot_cell, 0)
	assert_bool(cot.ok).is_true()
	main.furniture_registry().mark_built(cot.item.id)
	var holding: HoldingService = main._holding
	assert_int(holding.total_slots()).is_equal(1)

	# 5. Wall line across the corridor with a normal Auto door.
	var barriers: BarrierRegistry = main.debug_barriers()
	var door: BarrierRecord = barriers.add(DOOR_A, DOOR_B, &"door", &"normal", true)
	assert_object(door).is_not_null()
	assert_object(barriers.add(WALL_A, WALL_B, &"wall", &"brick_wall", true)).is_not_null()
	main.debug_door_control().set_mode(door.id, &"auto")
	# Clear any build jobs the placements queued so only the raid runs.
	var board: JobBoard = main.debug_board()
	for job: Job in board.with_status(Job.OPEN) + board.with_status(Job.CLAIMED):
		board.cancel(job.id)

	# 6. Spawn a burglar (the F5 path) and run until it breaches or enters.
	var intruders: IntruderController = main.debug_intruders()
	runner.simulate_key_pressed(KEY_F5)
	await runner.await_input_processed()
	assert_int(intruders.roster.all().size()).is_equal(1)
	var burglar: Intruder = intruders.roster.all()[0]
	assert_str(String(burglar.type_id)).is_equal("burglar")
	var seen: Dictionary = {}
	var steps: int = 0
	while steps < MAX_STEPS and not (seen.has(&"breaching") or burglar.cell.y >= 4):
		main._clock.advance(1.0)
		seen[intruders.mode_of(burglar.id)] = true
		steps += 1
	assert_bool(seen.has(&"breaching") or burglar.cell.y >= 4).is_true()
	assert_bool(intruders.mode_of(burglar.id) in [&"breaching", &"exploring", &"at_goal", &"entering"]).is_true()

	# 7. Box-select the Lookouts with the real release path and right-click order.
	main._tools.set_tool(ToolController.Tool.SELECT)
	main._press_screen = Vector2(-5000.0, -5000.0)
	main._command_box_release(Vector2(5000.0, 5000.0))
	assert_array(main.debug_command().selection.ids()).is_equal(lookouts)
	var order: Order = main.debug_command().smart.resolve(burglar.cell, null)
	assert_object(order).is_not_null()
	assert_int(order.type).is_equal(Order.Type.CAPTURE)
	# The real right-click on the burglar's cell orders both Lookouts.
	var at: Vector2 = main._camera_rig.camera.unproject_position(Vector3(burglar.cell.x + 0.5, main._floor_top + 0.4, burglar.cell.y + 0.5))
	assert_object(main._cell_under_mouse(at)).is_equal(burglar.cell)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	click.position = at
	click.global_position = at
	main.get_viewport().push_input(click)
	await runner.simulate_frames(2)
	for id: int in lookouts:
		assert_bool(main.debug_staff().orders().is_ordered(id)).is_true()

	# 8. Down, bind, carry, cell.
	var modes: Dictionary = {}
	intruders.mode_changed.connect(func(id: int, _old: StringName, new_mode: StringName) -> void:
		if id == burglar.id:
			modes[new_mode] = true)
	steps = 0
	while steps < MAX_STEPS and holding.captives().is_empty():
		main._clock.advance(1.0)
		steps += 1
	assert_bool(modes.has(&"downed")).is_true()
	assert_bool(modes.has(&"bound")).is_true()
	assert_bool(modes.has(&"carried")).is_true()
	assert_int(holding.captives().size()).is_equal(1)
	assert_str(String(intruders.mode_of(burglar.id))).is_equal("captive")
	var captive: Captive = holding.captives()[0]
	assert_int(captive.intruder_id).is_equal(burglar.id)
	assert_object(Vector2i(int(intruders.position_of(burglar.id).x), int(intruders.position_of(burglar.id).y))).is_equal(cot_cell)

	# 9. Lookouts back on normal jobs, orders finished.
	for _i: int in 200:
		main._clock.advance(1.0)
	for id: int in lookouts:
		assert_bool(main.debug_staff().orders().is_ordered(id)).is_false()

	# 10. Ransom pays Coin.
	var before: int = main._wallet.funds
	main.debug_hud().open_prisoner_screen()
	await runner.simulate_frames(2)
	assert_int(main.debug_hud().prisoner_screen().row_count()).is_equal(1)
	var button: Button = main.debug_hud().prisoner_screen().decision_button(captive.intruder_id, &"ransom")
	assert_bool(button.disabled).is_false()
	button.pressed.emit()
	assert_int(main._wallet.funds).is_equal(before + 60)
	assert_int(holding.captives().size()).is_equal(0)


func test_burglar_gives_up_at_a_vault_door_and_leaves() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	main._wallet.credit(5000)
	main._wallet.credit_supplies(500)
	MainTableHelper.place_table_and_map_table(main)
	assert_bool(main._service.try_place(&"fences_hoard", HOARD_RECT).ok).is_true()
	var hoard: PlacedRoom = main._registry.room_at(HOARD_RECT.position)
	hoard.build_all()
	var chest: FurnitureResult = main.furniture_service().try_place(&"chest_closed", hoard.id, HOARD_RECT.position, 0)
	assert_bool(chest.ok).is_true()
	main.furniture_registry().mark_built(chest.item.id)
	var barriers: BarrierRegistry = main.debug_barriers()
	var door: BarrierRecord = barriers.add(DOOR_A, DOOR_B, &"door", &"vault", true)
	assert_object(door).is_not_null()
	assert_object(barriers.add(WALL_A, WALL_B, &"wall", &"vault_wall", true)).is_not_null()
	main.debug_door_control().set_mode(door.id, &"locked")
	var board: JobBoard = main.debug_board()
	for job: Job in board.with_status(Job.OPEN) + board.with_status(Job.CLAIMED):
		board.cancel(job.id)
	var intruders: IntruderController = main.debug_intruders()
	var gave_up: Array[int] = []
	intruders.gave_up.connect(func(id: int) -> void: gave_up.append(id))
	var burglar: Intruder = intruders.spawn(&"burglar")
	var steps: int = 0
	while steps < MAX_STEPS and not intruders.roster.all().is_empty() and gave_up.is_empty():
		main._clock.advance(1.0)
		steps += 1
	assert_array(gave_up).is_equal([burglar.id])
	assert_bool(barriers.at_edge(DOOR_A, DOOR_B).hp > 0).is_true()

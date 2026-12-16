extends GdUnitTestSuite
## Integration: Lookouts on default patrol, with NO orders, catch a burglar by themselves
## (Louis's retest 5 failure). Same layout as the full slice: the whole M4.5 first playable slice through the real main scene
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


func test_patrolling_lookouts_catch_a_burglar_without_orders() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	main._wallet.credit(5000)
	main._wallet.credit_supplies(500)
	MainTableHelper.place_table_and_map_table(main)
	var service: RosterService = main.debug_roster_service()
	for _i: int in 2:
		assert_bool(service.roster.hire(service.pool.candidates()[0], &"lookout")["ok"]).is_true()
	assert_bool(main._service.try_place(&"fences_hoard", HOARD_RECT).ok).is_true()
	var hoard: PlacedRoom = main._registry.room_at(HOARD_RECT.position)
	hoard.build_all()
	var chest: FurnitureResult = main.furniture_service().try_place(&"chest_closed", hoard.id, HOARD_RECT.position, 0)
	main.furniture_registry().mark_built(chest.item.id)
	assert_bool(main._service.try_place(&"holding_cells", CELLS_RECT).ok).is_true()
	var cells: PlacedRoom = main._registry.room_at(CELLS_RECT.position)
	cells.build_all()
	var door_piece: FurnitureResult = main.furniture_service().try_place(&"cell_door", cells.id, CELLS_RECT.position, 0)
	main.furniture_registry().mark_built(door_piece.item.id)
	var cot: FurnitureResult = main.furniture_service().try_place(&"cot", cells.id, Vector2i(35, 7), 0)
	main.furniture_registry().mark_built(cot.item.id)
	var board: JobBoard = main.debug_board()
	for job: Job in board.with_status(Job.OPEN) + board.with_status(Job.CLAIMED):
		board.cancel(job.id)
	var intruders: IntruderController = main.debug_intruders()
	var burglar: Intruder = intruders.spawn(&"burglar")
	var holding: HoldingService = main._holding
	var modes: Dictionary = {}
	intruders.mode_changed.connect(func(id: int, _old: StringName, new_mode: StringName) -> void:
		if id == burglar.id:
			modes[new_mode] = true)
	var steps: int = 0
	while steps < MAX_STEPS and holding.captives().is_empty() and not intruders.roster.all().is_empty():
		main._clock.advance(1.0)
		steps += 1
	assert_dict(modes).contains_keys([&"downed"])
	assert_int(holding.captives().size()).is_equal(1)

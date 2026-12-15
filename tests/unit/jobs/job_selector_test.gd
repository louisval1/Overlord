extends GdUnitTestSuite
## M3-S05: JobSelector.choose over small maps (spec 4.5, 4.6).

const FLAT := "bbbbbbbb\nb......b\nbsbbbbob\nbbbbbbbb\n"
## Job A (3,1) is only reachable by a long detour; job B (5,2) is farther by Manhattan but close by path.
const DETOUR := "bbbbbbbbbb\nb.bs.....b\nb.bbbsbb.b\nb........b\nbbbbbbbbbb\n"
const TIE := "bsbsb\nb...b\nbbbbb\n"
const POCKET := "bbbbbb\nb.b.sb\nbsbbbb\nbbbbbb\n"


func _nav(map: MapData) -> NavGrid:
	return NavGrid.new(map, Walkability.new(map, JobsFixtures.tiles(), RoomRegistry.new(), RoomCatalog.from_json_text("{}")))


func _map(text: String) -> MapData:
	return MapLoader.parse(text, JobsFixtures.tiles())["map"]


func _add(board: JobBoard, cell: Vector2i, kind: StringName = &"soft_rock") -> Job:
	var type_id: StringName = JobsFixtures.config().type_for_kind(kind)
	return board.add(type_id, cell, kind, 4.0)


func test_higher_level_beats_nearer_job() -> void:
	var map := _map(FLAT)
	var board := JobBoard.new()
	var near: Job = _add(board, Vector2i(1, 2))
	var far: Job = _add(board, Vector2i(6, 2), &"ore_vein")
	var priorities := JobPriorities.new(JobsFixtures.config())
	var nav := _nav(map)
	assert_int(JobSelector.choose(Vector2i(1, 1), board, priorities, nav)).is_equal(near.id)
	priorities.set_level(&"mine", &"High")
	assert_int(JobSelector.choose(Vector2i(1, 1), board, priorities, nav)).is_equal(far.id)
	priorities.set_level(&"dig", &"High")
	assert_int(JobSelector.choose(Vector2i(1, 1), board, priorities, nav)).is_equal(near.id)


func test_equal_level_picks_shorter_path_not_shorter_manhattan() -> void:
	var map := _map(DETOUR)
	var board := JobBoard.new()
	var a: Job = _add(board, Vector2i(3, 1)) # Manhattan 2, long detour
	var b: Job = _add(board, Vector2i(5, 2)) # Manhattan 5, short path
	var nav := _nav(map)
	var worker := Vector2i(1, 1)
	assert_int(absi(worker.x - a.cell.x) + absi(worker.y - a.cell.y)).is_less(absi(worker.x - b.cell.x) + absi(worker.y - b.cell.y))
	assert_int(nav.path(worker, nav.approach_cell(a.cell, worker)).size()).is_greater(nav.path(worker, nav.approach_cell(b.cell, worker)).size())
	assert_int(JobSelector.choose(worker, board, JobPriorities.new(JobsFixtures.config()), nav)).is_equal(b.id)


func test_tie_picks_lowest_id() -> void:
	var board := JobBoard.new()
	var first: Job = _add(board, Vector2i(3, 0))
	_add(board, Vector2i(1, 0))
	assert_int(JobSelector.choose(Vector2i(2, 1), board, JobPriorities.new(JobsFixtures.config()), _nav(_map(TIE)))).is_equal(first.id)


func test_off_is_never_chosen() -> void:
	var board := JobBoard.new()
	_add(board, Vector2i(1, 2))
	var priorities := JobPriorities.new(JobsFixtures.config())
	var nav := _nav(_map(FLAT))
	priorities.set_level(&"dig", &"Off")
	assert_int(JobSelector.choose(Vector2i(1, 1), board, priorities, nav)).is_equal(-1)
	var ore: Job = _add(board, Vector2i(6, 2), &"ore_vein")
	priorities.set_level(&"mine", &"Low")
	assert_int(JobSelector.choose(Vector2i(1, 1), board, priorities, nav)).is_equal(ore.id)


func test_unreachable_is_skipped_and_flagged() -> void:
	var board := JobBoard.new()
	var pocket: Job = _add(board, Vector2i(4, 1)) # frontier via the sealed pocket, no route
	var reachable: Job = _add(board, Vector2i(1, 2))
	var priorities := JobPriorities.new(JobsFixtures.config())
	var nav := _nav(_map(POCKET))
	var flags: Dictionary = {}
	assert_int(JobSelector.choose(Vector2i(1, 1), board, priorities, nav, flags)).is_equal(reachable.id)
	assert_bool(flags.has(pocket.id)).is_true()
	board.cancel(reachable.id)
	assert_int(JobSelector.choose(Vector2i(1, 1), board, priorities, nav)).is_equal(-1)


func test_non_frontier_jobs_are_never_chosen() -> void:
	var board := JobBoard.new()
	_add(board, Vector2i(3, 1)) # neighbours: rock, rock, bedrock: not exposed
	var nav := _nav(_map("bbbbb\nb.sss\nbbbbb\n"))
	assert_int(JobSelector.choose(Vector2i(1, 1), board, JobPriorities.new(JobsFixtures.config()), nav)).is_equal(-1)


func test_repeat_runs_are_identical() -> void:
	var results: Array[int] = []
	for _i: int in 3:
		var board := JobBoard.new()
		_add(board, Vector2i(3, 1))
		_add(board, Vector2i(5, 2))
		results.append(JobSelector.choose(Vector2i(1, 1), board, JobPriorities.new(JobsFixtures.config()), _nav(_map(DETOUR))))
	assert_int(results[0]).is_not_equal(-1)
	assert_array(results).is_equal([results[0], results[0], results[0]])


func test_blocked_worker_cell_chooses_nothing() -> void:
	var board := JobBoard.new()
	_add(board, Vector2i(1, 2))
	assert_int(JobSelector.choose(Vector2i(0, 0), board, JobPriorities.new(JobsFixtures.config()), _nav(_map(FLAT)))).is_equal(-1)

extends GdUnitTestSuite
## M45-S06 sight: Lookout 6, other crew 3, lit cells, trap reveal.

var _crew: Array = []
var _lit: Dictionary = {}


func _sight() -> SightService:
	return SightService.new(CommandConfig.new(), func() -> Array: return _crew, func(c: Vector2i) -> bool: return _lit.has(c))


func test_lookout_sees_at_six_not_seven() -> void:
	_crew = [{"id": 1, "cell": Vector2i(10, 10), "role": &"lookout", "awake": true}]
	var s := _sight()
	assert_bool(s.is_cell_seen(Vector2i(16, 10))).is_true()
	assert_bool(s.is_cell_seen(Vector2i(17, 10))).is_false()


func test_runner_sees_at_three_not_four() -> void:
	_crew = [{"id": 1, "cell": Vector2i(10, 10), "role": &"runner", "awake": true}]
	var s := _sight()
	assert_bool(s.is_cell_seen(Vector2i(13, 10))).is_true()
	assert_bool(s.is_cell_seen(Vector2i(14, 10))).is_false()


func test_asleep_lookout_sees_nothing() -> void:
	_crew = [{"id": 1, "cell": Vector2i(10, 10), "role": &"lookout", "awake": false}]
	assert_bool(_sight().is_cell_seen(Vector2i(11, 10))).is_false()


func test_lit_cell_seen_dark_not() -> void:
	_crew = []
	_lit = {Vector2i(5, 5): true}
	var s := _sight()
	assert_bool(s.is_seen(1, Vector2i(5, 5))).is_true()
	assert_bool(s.is_seen(1, Vector2i(6, 5))).is_false()


func test_trap_reveals_then_fades() -> void:
	_crew = []
	_lit = {}
	var s := _sight()
	s.reveal_trap(7)
	assert_bool(s.is_seen(7, Vector2i(40, 40))).is_true()
	s.advance(10.0)
	assert_bool(s.is_seen(7, Vector2i(40, 40))).is_false()


func test_noisy_floor_is_heard_from_farther_than_it_is_seen() -> void:
	_crew = [{"id": 1, "cell": Vector2i(10, 10), "role": &"runner", "awake": true}]
	var s := _sight()
	s.noise_source = func(_c: Vector2i) -> int: return 3 # bone cobble: 3 points x 2 cells
	assert_bool(s.is_cell_seen(Vector2i(16, 10))).is_true()
	assert_bool(s.is_cell_seen(Vector2i(17, 10))).is_false()


func test_quiet_floor_adds_no_hearing() -> void:
	_crew = [{"id": 1, "cell": Vector2i(10, 10), "role": &"runner", "awake": true}]
	var s := _sight()
	s.noise_source = func(_c: Vector2i) -> int: return 0
	assert_bool(s.is_cell_seen(Vector2i(13, 10))).is_true() # plain sight still works
	assert_bool(s.is_cell_seen(Vector2i(14, 10))).is_false()


func test_sleeping_crew_hear_nothing() -> void:
	_crew = [{"id": 1, "cell": Vector2i(10, 10), "role": &"runner", "awake": false}]
	var s := _sight()
	s.noise_source = func(_c: Vector2i) -> int: return 3
	assert_bool(s.is_cell_seen(Vector2i(14, 10))).is_false()

extends GdUnitTestSuite

const DOWN := Vector3(0.0, -1.0, 0.0)


func test_straight_down_on_floor_picks_floor_cell() -> void:
	var map := GridFixtures.small_map()
	var cell := CellPicker.pick(Vector3(1.5, 10.0, 1.5), DOWN, map, GridFixtures.catalog())
	assert_that(cell).is_equal(Vector2i(1, 1))


func test_straight_down_on_rock_picks_rock_cell() -> void:
	var map := GridFixtures.small_map()
	var cell := CellPicker.pick(Vector3(0.5, 10.0, 2.5), DOWN, map, GridFixtures.catalog())
	assert_that(cell).is_equal(Vector2i(0, 2))


func test_slanted_ray_hits_rock_top_before_floor_behind_it() -> void:
	# Ray comes down onto the top of rock cell (3,1); floor (2,1) lies behind it.
	var map := GridFixtures.small_map()
	var origin := Vector3(5.0, 3.0, 1.5)
	var direction := Vector3(-1.0, -1.0, 0.0).normalized()
	assert_that(CellPicker.pick(origin, direction, map, GridFixtures.catalog())).is_equal(Vector2i(3, 1))


func test_steep_ray_over_floor_picks_floor() -> void:
	var map := GridFixtures.small_map()
	# Passes above rock (3,1) and lands on floor (2,1).
	var origin := Vector3(4.0, 5.0, 1.5)
	var direction := Vector3(-0.3, -1.0, 0.0).normalized()
	assert_that(CellPicker.pick(origin, direction, map, GridFixtures.catalog())).is_equal(Vector2i(2, 1))


func test_shallow_ray_over_floor_hits_far_rock_side() -> void:
	var map := GridFixtures.small_map()
	# Crosses the floor cells too high, then hits the side of rock (0,1).
	var origin := Vector3(4.0, 3.5, 1.5)
	var direction := Vector3(-1.0, -1.0, 0.0).normalized()
	assert_that(CellPicker.pick(origin, direction, map, GridFixtures.catalog())).is_equal(Vector2i(0, 1))


func test_ray_from_outside_map_enters_and_hits() -> void:
	var map := GridFixtures.small_map()
	var origin := Vector3(-20.0, 21.5, 1.5)
	var direction := Vector3(1.0, -1.0, 0.0).normalized()
	# Reaches rock height y=1.5 at x=0.0, the start of rock cell (0,1).
	assert_that(CellPicker.pick(origin, direction, map, GridFixtures.catalog())).is_equal(Vector2i(0, 1))


func test_ray_outside_map_returns_invalid() -> void:
	var map := GridFixtures.small_map()
	assert_that(CellPicker.pick(Vector3(50.0, 10.0, 50.0), DOWN, map, GridFixtures.catalog())).is_equal(GridMath.INVALID_CELL)


func test_horizontal_ray_returns_invalid() -> void:
	var map := GridFixtures.small_map()
	assert_that(CellPicker.pick(Vector3(1.0, 1.0, 1.0), Vector3.RIGHT, map, GridFixtures.catalog())).is_equal(GridMath.INVALID_CELL)

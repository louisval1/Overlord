extends GdUnitTestSuite
## M3-S03: NavGrid over small maps.

const BLOCKING_ROOMS_JSON := """{"types": {"vault": {"walkable": false}}}"""
const WALL_MAP := "bbbbbbb\nb.s...b\nb.s...b\nb.....b\nbbbbbbb\n"
const SEALED_MAP := "bbbbb\nb.s.b\nbbbbb\n"


func _nav_for(map: MapData, registry: RoomRegistry = null, rooms: RoomCatalog = null) -> NavGrid:
	var reg: RoomRegistry = registry if registry != null else RoomRegistry.new()
	var catalog: RoomCatalog = rooms if rooms != null else RoomsFixtures.rooms()
	return NavGrid.new(map, Walkability.new(map, GridFixtures.catalog(), reg, catalog))


func _parse(text: String) -> MapData:
	return MapLoader.parse(text, GridFixtures.catalog())["map"]


func test_path_goes_around_a_wall() -> void:
	var nav := _nav_for(_parse(WALL_MAP))
	var route: Array[Vector2i] = nav.path(Vector2i(1, 1), Vector2i(3, 1))
	assert_int(route.size()).is_equal(7)
	assert_that(route[0]).is_equal(Vector2i(1, 1))
	assert_that(route[route.size() - 1]).is_equal(Vector2i(3, 1))
	assert_bool(route.has(Vector2i(2, 1))).is_false()
	assert_bool(route.has(Vector2i(2, 2))).is_false()


func test_path_never_cuts_a_diagonal_corner() -> void:
	# Floors touch only diagonally at (1,1) and (2,2): no route.
	var nav := _nav_for(_parse("bbbb\nb.sb\nbs.b\nbbbb\n"))
	assert_int(nav.path(Vector2i(1, 1), Vector2i(2, 2)).size()).is_equal(0)
	var open_nav := _nav_for(_parse(WALL_MAP))
	var route: Array[Vector2i] = open_nav.path(Vector2i(1, 1), Vector2i(1, 3))
	for i: int in range(1, route.size()):
		var step: Vector2i = route[i] - route[i - 1]
		assert_int(absi(step.x) + absi(step.y)).is_equal(1)


func test_no_path_to_a_sealed_room() -> void:
	var nav := _nav_for(_parse(SEALED_MAP))
	assert_int(nav.path(Vector2i(1, 1), Vector2i(3, 1)).size()).is_equal(0)


func test_path_to_self_and_bad_endpoints_do_not_crash() -> void:
	var nav := _nav_for(_parse(WALL_MAP))
	assert_int(nav.path(Vector2i(1, 1), Vector2i(1, 1)).size()).is_equal(1)
	assert_int(nav.path(Vector2i(1, 1), Vector2i(2, 1)).size()).is_equal(0) # solid
	assert_int(nav.path(Vector2i(2, 1), Vector2i(1, 1)).size()).is_equal(0) # solid start
	assert_int(nav.path(Vector2i(-5, 0), Vector2i(1, 1)).size()).is_equal(0)
	assert_int(nav.path(Vector2i(1, 1), Vector2i(99, 99)).size()).is_equal(0)


func test_approach_cell_picks_nearest_by_path() -> void:
	var nav := _nav_for(_parse(WALL_MAP))
	var target := Vector2i(2, 1) # neighbours (1,1) and (3,1) are open
	assert_that(nav.approach_cell(target, Vector2i(3, 3))).is_equal(Vector2i(3, 1))
	assert_that(nav.approach_cell(target, Vector2i(1, 3))).is_equal(Vector2i(1, 1))
	# The target is closed again afterwards.
	assert_bool(nav.is_walkable(target)).is_false()


func test_approach_cell_invalid_cases() -> void:
	var nav := _nav_for(_parse(WALL_MAP))
	assert_that(nav.approach_cell(Vector2i(2, 1), Vector2i(2, 2))).is_equal(GridMath.INVALID_CELL) # start solid
	assert_that(nav.approach_cell(Vector2i(2, 1), Vector2i(-1, 9))).is_equal(GridMath.INVALID_CELL)
	assert_that(nav.approach_cell(Vector2i(40, 1), Vector2i(1, 1))).is_equal(GridMath.INVALID_CELL)
	assert_that(nav.approach_cell(Vector2i(1, 1), Vector2i(1, 1))).is_equal(GridMath.INVALID_CELL)


func test_approach_cell_to_rock_behind_rock_is_the_open_side() -> void:
	var nav := _nav_for(_parse(SEALED_MAP))
	# (2,1) is rock next to (1,1): reachable. (3,1) is floor sealed away.
	assert_that(nav.approach_cell(Vector2i(2, 1), Vector2i(1, 1))).is_equal(Vector2i(1, 1))
	assert_that(nav.approach_cell(Vector2i(3, 1), Vector2i(1, 1))).is_equal(GridMath.INVALID_CELL)


func test_update_after_a_dig_opens_a_new_route() -> void:
	var map := _parse(SEALED_MAP)
	var nav := _nav_for(map)
	assert_int(nav.path(Vector2i(1, 1), Vector2i(3, 1)).size()).is_equal(0)
	map.set_kind(Vector2i(2, 1), &"floor")
	assert_int(nav.path(Vector2i(1, 1), Vector2i(3, 1)).size()).is_equal(3)
	assert_bool(nav.is_walkable(Vector2i(2, 1))).is_true()


func test_refresh_cell_picks_up_a_room_that_blocks_walking() -> void:
	var map := _parse(WALL_MAP)
	var registry := RoomRegistry.new()
	var rooms := RoomCatalog.from_json_text(BLOCKING_ROOMS_JSON)
	var nav := _nav_for(map, registry, rooms)
	assert_bool(nav.is_walkable(Vector2i(3, 3))).is_true()
	registry.add_room(&"vault", Rect2i(3, 3, 2, 1), 0)
	assert_bool(nav.is_walkable(Vector2i(3, 3))).is_true() # not told yet
	nav.refresh_rect(Rect2i(3, 3, 2, 1))
	assert_bool(nav.is_walkable(Vector2i(3, 3))).is_false()
	assert_bool(nav.is_walkable(Vector2i(4, 3))).is_false()
	assert_bool(nav.is_walkable(Vector2i(5, 3))).is_true()


func test_is_frontier_marks_rock_next_to_walkable_cells() -> void:
	var nav := _nav_for(GridFixtures.small_map()) # "bbbb\ns..s\nss.s\n"
	assert_bool(nav.is_frontier(Vector2i(0, 1))).is_true()
	assert_bool(nav.is_frontier(Vector2i(3, 1))).is_true()
	assert_bool(nav.is_frontier(Vector2i(1, 2))).is_true()
	assert_bool(nav.is_frontier(Vector2i(0, 2))).is_false() # interior rock
	assert_bool(nav.is_frontier(Vector2i(1, 1))).is_false() # floor
	assert_bool(nav.is_frontier(Vector2i(-1, 1))).is_false()
	assert_bool(nav.is_frontier(Vector2i(9, 9))).is_false()


func test_frontier_follows_digs() -> void:
	var map := GridFixtures.small_map()
	var nav := _nav_for(map)
	assert_bool(nav.is_frontier(Vector2i(0, 2))).is_false()
	map.set_kind(Vector2i(1, 2), &"floor")
	assert_bool(nav.is_frontier(Vector2i(0, 2))).is_true()


func test_empty_map_does_not_crash() -> void:
	var nav := _nav_for(MapData.new(0, 0))
	assert_int(nav.path(Vector2i(0, 0), Vector2i(0, 0)).size()).is_equal(0)
	assert_bool(nav.is_frontier(Vector2i(0, 0))).is_false()

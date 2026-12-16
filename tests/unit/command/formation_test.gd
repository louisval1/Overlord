extends GdUnitTestSuite
## Group move orders spread over distinct nearby walkable tiles.

const ROOM := "bbbbbbb\nb.....b\nb.....b\nbbbbbbb\n"


func _nav() -> NavGrid:
	var map: MapData = MapLoader.parse(ROOM, GridFixtures.catalog())["map"]
	return NavGrid.new(map, Walkability.new(map, GridFixtures.catalog(), RoomRegistry.new(), RoomsFixtures.rooms()))


func test_cells_are_distinct_walkable_and_start_at_the_click() -> void:
	var nav: NavGrid = _nav()
	var cells: Array[Vector2i] = CommandController.formation_cells(nav, Vector2i(3, 1), 4)
	assert_int(cells.size()).is_equal(4)
	assert_that(cells[0]).is_equal(Vector2i(3, 1))
	var seen: Dictionary = {}
	for c: Vector2i in cells:
		assert_bool(nav.is_walkable(c)).is_true()
		seen[c] = true
	assert_int(seen.size()).is_equal(4)


func test_fewer_cells_when_space_runs_out() -> void:
	var cells: Array[Vector2i] = CommandController.formation_cells(_nav(), Vector2i(3, 1), 50)
	assert_int(cells.size()).is_equal(10)

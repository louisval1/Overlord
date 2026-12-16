extends GdUnitTestSuite
## Patrol route (command.json patrol): centres of COMPLETE zones in a stable order
## (listed types first), then the entrance; start offsets spread units out.

const ORDER: Array[StringName] = [&"guildmasters_table", &"fences_hoard", &"holding_cells", &"bone_bunks", &"cellar_kitchen"]
const ENTRANCE := Vector2i(30, 2)

var _registry: RoomRegistry
var _planner: PatrolPlanner


func before_test() -> void:
	_registry = RoomRegistry.new()
	_planner = PatrolPlanner.new(ORDER)


func test_route_is_complete_zone_centres_in_data_order_then_entrance() -> void:
	_registry.add_room(&"fences_hoard", Rect2i(10, 0, 3, 3), 0) # centre (11, 1)
	_registry.add_room(&"guildmasters_table", Rect2i(0, 0, 4, 4), 0) # centre (2, 2)
	_registry.add_room(&"holding_cells", Rect2i(20, 0, 2, 2), 0) # centre (21, 1)
	_registry.add_room(&"unlisted_zone", Rect2i(40, 0, 2, 2), 0) # others come after the listed ones
	_registry.add_room(&"bone_bunks", Rect2i(50, 0, 2, 2), 0, false) # incomplete: skipped
	var route: Array[Vector2i] = _planner.route(_registry.rooms(), ENTRANCE)
	assert_array(route).is_equal([Vector2i(2, 2), Vector2i(11, 1), Vector2i(21, 1), Vector2i(41, 1), ENTRANCE])


func test_route_is_stable_across_calls() -> void:
	_registry.add_room(&"fences_hoard", Rect2i(10, 0, 3, 3), 0)
	_registry.add_room(&"guildmasters_table", Rect2i(0, 0, 4, 4), 0)
	assert_array(_planner.route(_registry.rooms(), ENTRANCE)).is_equal(_planner.route(_registry.rooms(), ENTRANCE))


func test_no_complete_zone_gives_an_empty_route_and_the_table_as_idle_post() -> void:
	_registry.add_room(&"guildmasters_table", Rect2i(0, 0, 4, 4), 0, false)
	assert_array(_planner.route(_registry.rooms(), ENTRANCE)).is_empty()
	assert_object(_planner.idle_post(_registry.rooms())).is_equal(Vector2i(2, 2))
	assert_object(_planner.idle_post([] as Array[PlacedRoom])).is_equal(GridMath.INVALID_CELL)


func test_entrance_omitted_when_unknown() -> void:
	_registry.add_room(&"guildmasters_table", Rect2i(0, 0, 4, 4), 0)
	assert_array(_planner.route(_registry.rooms())).is_equal([Vector2i(2, 2)])


func test_units_start_at_different_route_offsets() -> void:
	var starts: Dictionary = {}
	for id: int in [1, 2, 3, 4]:
		starts[_planner.start_index(id, 4)] = true
	assert_int(starts.size()).is_equal(4)
	assert_int(_planner.start_index(5, 4)).is_equal(1)
	assert_int(_planner.start_index(7, 0)).is_equal(0)

extends GdUnitTestSuite
## M4.5 batch 1: edge-aware crew pathing (design/walls-and-doors.md 3.3).

const ROOM := "bbbbbbb\nb.....b\nb.....b\nb.....b\nbbbbbbb\n"
const CORRIDOR := "bbbbb\nb...b\nbbbbb\n"

var _catalog: BarrierCatalog
var _reg: BarrierRegistry
var _control: DoorControl


func _nav(text: String) -> NavGrid:
	var map: MapData = MapLoader.parse(text, GridFixtures.catalog())["map"]
	var nav := NavGrid.new(map, Walkability.new(map, GridFixtures.catalog(), RoomRegistry.new(), RoomsFixtures.rooms()))
	_catalog = BarrierCatalog.load_file()
	_reg = BarrierRegistry.new(_catalog)
	_control = DoorControl.new(_reg, _catalog)
	nav.bind_barriers(BarrierPassability.new(_reg, _catalog, _control))
	return nav


func test_a_wall_edge_forces_a_detour() -> void:
	var nav: NavGrid = _nav(ROOM)
	assert_int(nav.path(Vector2i(2, 1), Vector2i(3, 1)).size()).is_equal(2)
	_reg.add(Vector2i(2, 1), Vector2i(3, 1), &"wall", &"brick_wall", true)
	var route: Array[Vector2i] = nav.path(Vector2i(2, 1), Vector2i(3, 1))
	assert_int(route.size()).is_equal(4)
	assert_that(route[0]).is_equal(Vector2i(2, 1))
	assert_that(route[route.size() - 1]).is_equal(Vector2i(3, 1))


func test_foundation_does_not_block() -> void:
	var nav: NavGrid = _nav(CORRIDOR)
	var wall: BarrierRecord = _reg.add(Vector2i(1, 1), Vector2i(2, 1), &"wall", &"brick_wall")
	assert_int(nav.path(Vector2i(1, 1), Vector2i(3, 1)).size()).is_equal(3)
	_reg.finish_build(wall.id)
	assert_int(nav.path(Vector2i(1, 1), Vector2i(3, 1)).size()).is_equal(0)


func test_a_door_lets_a_runner_through() -> void:
	var nav: NavGrid = _nav(CORRIDOR)
	_reg.add(Vector2i(1, 1), Vector2i(2, 1), &"door", &"normal", true)
	var route: Array[Vector2i] = nav.path(Vector2i(1, 1), Vector2i(3, 1), &"runner")
	assert_int(route.size()).is_equal(3)
	assert_bool(nav.is_walkable(Vector2i(2, 1))).is_true()


func test_locked_door_blocks_a_disallowed_role_only() -> void:
	var nav: NavGrid = _nav(CORRIDOR)
	var door: BarrierRecord = _reg.add(Vector2i(1, 1), Vector2i(2, 1), &"door", &"secure", true)
	_control.set_roles(door.id, [&"lookout"] as Array[StringName])
	assert_int(nav.path(Vector2i(1, 1), Vector2i(3, 1), &"runner").size()).is_equal(0)
	assert_int(nav.path(Vector2i(1, 1), Vector2i(3, 1), &"lookout").size()).is_equal(3)
	_control.set_mode(door.id, &"sealed")
	assert_int(nav.path(Vector2i(1, 1), Vector2i(3, 1), &"lookout").size()).is_equal(0)
	_control.set_mode(door.id, &"open")
	assert_int(nav.path(Vector2i(1, 1), Vector2i(3, 1), &"runner").size()).is_equal(3)


func test_removing_the_barrier_restores_the_path() -> void:
	var nav: NavGrid = _nav(CORRIDOR)
	var wall: BarrierRecord = _reg.add(Vector2i(2, 1), Vector2i(3, 1), &"wall", &"timber_partition", true)
	assert_int(nav.path(Vector2i(1, 1), Vector2i(3, 1)).size()).is_equal(0)
	_reg.remove(wall.id)
	assert_int(nav.path(Vector2i(1, 1), Vector2i(3, 1)).size()).is_equal(3)


func test_slow_door_is_still_cheaper_than_a_three_step_detour() -> void:
	var nav: NavGrid = _nav(ROOM)
	_reg.add(Vector2i(2, 1), Vector2i(3, 1), &"door", &"vault", true) # cost 2.0 per crossing
	var route: Array[Vector2i] = nav.path(Vector2i(2, 1), Vector2i(3, 1))
	assert_int(route.size()).is_equal(2) # crossing costs 2.0, the detour 3 steps

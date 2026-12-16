extends GdUnitTestSuite
## M45-S03g (nav half): intruder role grid, breach-cost routing, IntruderRoute.

const ROOM := "bbbbbbb\nb.....b\nb.....b\nb.....b\nbbbbbbb\n"
const CORRIDOR := "bbbbb\nb...b\nbbbbb\n"

var _catalog: BarrierCatalog
var _reg: BarrierRegistry
var _control: DoorControl
var _res: BreachResolver
var _route: IntruderRoute
var _nav: NavGrid


func _setup(text: String) -> void:
	var map: MapData = MapLoader.parse(text, GridFixtures.catalog())["map"]
	_nav = NavGrid.new(map, Walkability.new(map, GridFixtures.catalog(), RoomRegistry.new(), RoomsFixtures.rooms()))
	_catalog = BarrierCatalog.load_file()
	_reg = BarrierRegistry.new(_catalog)
	_control = DoorControl.new(_reg, _catalog)
	_res = BreachResolver.load_file(_catalog)
	var pass_q := BarrierPassability.new(_reg, _catalog, _control)
	pass_q.intruder = IntruderWalkability.new(_res)
	_nav.bind_barriers(pass_q)
	_route = IntruderRoute.new(_nav, _reg, _res)


func _wall_row(x: int) -> void:
	# Full-height wall between column x and x+1 of the 3-row room.
	for y: int in range(1, 4):
		_reg.add(Vector2i(x, y), Vector2i(x + 1, y), &"wall", &"timber_partition", true)


func test_open_map_route_has_no_barriers() -> void:
	_setup(ROOM)
	var plan: Dictionary = _route.plan(Vector2i(1, 1), Vector2i(5, 1), &"burglar")
	assert_bool(plan["found"]).is_true()
	assert_int((plan["barriers"] as Array).size()).is_equal(0)
	assert_float(plan["seconds"]).is_equal_approx(2.0, 0.01) # 4 steps at speed 2
	assert_that(_nav.path(Vector2i(1, 1), Vector2i(5, 1), &"runner").size()).is_equal(5)


func test_burglar_picks_a_normal_door() -> void:
	_setup(CORRIDOR)
	var door: BarrierRecord = _reg.add(Vector2i(1, 1), Vector2i(2, 1), &"door", &"normal", true)
	var plan: Dictionary = _route.plan(Vector2i(1, 1), Vector2i(3, 1), &"burglar")
	assert_bool(plan["found"]).is_true()
	assert_array(plan["barriers"]).contains_exactly([door.id])
	assert_float(plan["seconds"]).is_equal_approx(1.0 + 3.158, 0.05) # Auto: pick 95 percent


func test_burglar_gives_up_when_the_only_route_is_a_vault_door() -> void:
	_setup(CORRIDOR)
	_reg.add(Vector2i(1, 1), Vector2i(2, 1), &"door", &"vault", true)
	assert_bool(_route.plan(Vector2i(1, 1), Vector2i(3, 1), &"burglar")["found"]).is_false()
	assert_bool(_route.plan(Vector2i(1, 1), Vector2i(3, 1), &"watchman")["found"]).is_true()


func test_secure_sealed_door_blocks_a_burglar() -> void:
	_setup(CORRIDOR)
	var door: BarrierRecord = _reg.add(Vector2i(1, 1), Vector2i(2, 1), &"door", &"secure", true)
	assert_bool(_route.plan(Vector2i(1, 1), Vector2i(3, 1), &"burglar")["found"]).is_true()
	_control.set_mode(door.id, &"sealed")
	assert_bool(_route.plan(Vector2i(1, 1), Vector2i(3, 1), &"burglar")["found"]).is_false()
	assert_bool(_route.plan(Vector2i(1, 1), Vector2i(3, 1), &"watchman")["found"]).is_true()


func test_hidden_door_is_a_wall_until_found() -> void:
	_setup(CORRIDOR)
	var door: BarrierRecord = _reg.add(Vector2i(1, 1), Vector2i(2, 1), &"door", &"hidden", true)
	assert_bool(_route.plan(Vector2i(1, 1), Vector2i(3, 1), &"burglar")["found"]).is_false()
	assert_bool(_route.plan(Vector2i(1, 1), Vector2i(3, 1), &"watchman")["found"]).is_false()
	assert_int(_nav.path(Vector2i(1, 1), Vector2i(3, 1), &"runner").size()).is_equal(3) # crew pass
	_reg.set_found(door.id)
	assert_bool(_route.plan(Vector2i(1, 1), Vector2i(3, 1), &"burglar")["found"]).is_true()


func test_prefers_an_open_detour_over_a_vault_door() -> void:
	_setup(ROOM)
	# Wall at column 2|3: vault door on the middle row, open gap at the top row.
	_reg.add(Vector2i(2, 2), Vector2i(3, 2), &"door", &"vault", true)
	_reg.add(Vector2i(2, 3), Vector2i(3, 3), &"wall", &"brick_wall", true)
	var plan: Dictionary = _route.plan(Vector2i(1, 2), Vector2i(5, 2), &"watchman")
	assert_bool(plan["found"]).is_true()
	assert_int((plan["barriers"] as Array).size()).is_equal(0)
	assert_bool((plan["cells"] as Array).has(Vector2i(2, 1))).is_true()


func test_takes_the_cheaper_barrier_when_no_detour_exists() -> void:
	_setup(ROOM)
	var timber: BarrierRecord = null
	for y: int in range(1, 4):
		var rec: BarrierRecord = _reg.add(Vector2i(2, y), Vector2i(3, y), &"wall", &"brick_wall", true)
		if y == 2:
			_reg.remove(rec.id)
			timber = _reg.add(Vector2i(2, y), Vector2i(3, y), &"wall", &"timber_partition", true)
	var plan: Dictionary = _route.plan(Vector2i(1, 2), Vector2i(5, 2), &"watchman")
	assert_array(plan["barriers"]).contains_exactly([timber.id])


func test_route_refreshes_on_barrier_signals() -> void:
	_setup(CORRIDOR)
	var door: BarrierRecord = _reg.add(Vector2i(1, 1), Vector2i(2, 1), &"door", &"vault", true)
	assert_bool(_route.plan(Vector2i(1, 1), Vector2i(3, 1), &"burglar")["found"]).is_false()
	_control.set_mode(door.id, &"open")
	assert_bool(_route.plan(Vector2i(1, 1), Vector2i(3, 1), &"burglar")["found"]).is_true()
	_control.set_mode(door.id, &"locked")
	assert_bool(_route.plan(Vector2i(1, 1), Vector2i(3, 1), &"burglar")["found"]).is_false()
	_reg.remove(door.id)
	assert_bool(_route.plan(Vector2i(1, 1), Vector2i(3, 1), &"burglar")["found"]).is_true()


func test_crew_roles_are_unaffected_by_the_intruder_grid() -> void:
	_setup(CORRIDOR)
	_reg.add(Vector2i(1, 1), Vector2i(2, 1), &"door", &"vault", true)
	assert_int(_nav.path(Vector2i(1, 1), Vector2i(3, 1), &"runner").size()).is_equal(3)

extends GdUnitTestSuite
## M45-S09: right-click target to order mapping.

const ROOM := "bbbbbbb\nb.....b\nb.....b\nbbbbbbb\n"

var _nav: NavGrid
var _reg: BarrierRegistry


func _smart() -> SmartOrder:
	var map: MapData = MapLoader.parse(ROOM, GridFixtures.catalog())["map"]
	_nav = NavGrid.new(map, Walkability.new(map, GridFixtures.catalog(), RoomRegistry.new(), RoomsFixtures.rooms()))
	_reg = BarrierRegistry.new(BarrierCatalog.load_file())
	return SmartOrder.new(_nav)


func test_floor_cell_is_a_move() -> void:
	var o: Order = _smart().resolve(Vector2i(3, 1), null)
	assert_int(o.type).is_equal(Order.Type.MOVE)
	assert_that(o.cell).is_equal(Vector2i(3, 1))


func test_rock_and_off_map_mean_nothing() -> void:
	var s: SmartOrder = _smart()
	assert_object(s.resolve(Vector2i(0, 0), null)).is_null()
	assert_object(s.resolve(GridMath.INVALID_CELL, null)).is_null()


func test_open_door_is_seal_and_sealed_door_is_unseal() -> void:
	var s: SmartOrder = _smart()
	var door: BarrierRecord = _reg.add(Vector2i(2, 1), Vector2i(3, 1), &"door", &"normal", true)
	var o: Order = s.resolve(Vector2i(2, 1), door)
	assert_int(o.type).is_equal(Order.Type.SEAL)
	door.mode = BarrierRecord.MODE_SEALED
	o = s.resolve(Vector2i(2, 1), door)
	assert_int(o.type).is_equal(Order.Type.UNSEAL)
	assert_that(o.cell_b).is_equal(Vector2i(3, 1))


func test_a_wall_edge_is_not_a_door_order() -> void:
	var s: SmartOrder = _smart()
	var wall: BarrierRecord = _reg.add(Vector2i(2, 1), Vector2i(3, 1), &"wall", &"brick_wall", true)
	assert_int(s.resolve(Vector2i(3, 1), wall).type).is_equal(Order.Type.MOVE)


func test_intruder_hook_wins_over_floor_and_door() -> void:
	var s: SmartOrder = _smart()
	s.intruder_resolver = func(cell: Vector2i) -> Variant:
		return Order.against(Order.Type.ATTACK, 7) if cell == Vector2i(4, 1) else null
	assert_int(s.resolve(Vector2i(4, 1), null).type).is_equal(Order.Type.ATTACK)
	assert_int(s.resolve(Vector2i(3, 1), null).type).is_equal(Order.Type.MOVE)

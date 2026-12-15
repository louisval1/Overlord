extends GdUnitTestSuite
## Connectivity flood fill.

const FAR_RECT := Rect2i(8, 0, 2, 2)


func _connected(map: MapData, candidate: Rect2i, registry: RoomRegistry) -> bool:
	var seeds: Array[Vector2i] = RoomCells.of(RoomsFixtures.CC_RECT)
	return Connectivity.is_linked(map, RoomsFixtures.tiles(), RoomCells.of(candidate), seeds)


func test_connected_via_dug_corridor() -> void:
	var map := RoomsFixtures.map_of(RoomsFixtures.CORRIDOR_MAP)
	assert_bool(_connected(map, FAR_RECT, null)).is_true()


func test_not_connected_when_separated_by_rock() -> void:
	var map := RoomsFixtures.map_of(RoomsFixtures.SPLIT_MAP)
	assert_bool(_connected(map, FAR_RECT, null)).is_false()


func test_connected_when_touching_room_edge() -> void:
	var map := RoomsFixtures.map_of(RoomsFixtures.SPLIT_MAP)
	assert_bool(_connected(map, Rect2i(3, 0, 2, 2), null)).is_true()


func test_diagonal_touch_is_not_connected() -> void:
	var map := RoomsFixtures.map_of(".s\ns.\n")
	var seeds: Array[Vector2i] = [Vector2i(0, 0)]
	var candidate: Array[Vector2i] = [Vector2i(1, 1)]
	assert_bool(Connectivity.is_linked(map, RoomsFixtures.tiles(), candidate, seeds)).is_false()

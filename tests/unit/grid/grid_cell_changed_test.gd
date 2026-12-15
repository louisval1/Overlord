extends GdUnitTestSuite
## MapData.cell_changed fires on real changes only.


func _record(map: MapData) -> Array:
	var events: Array = []
	map.cell_changed.connect(func(c: Vector2i, o: StringName, n: StringName) -> void: events.append([c, o, n]))
	return events


func test_set_kind_real_change_emits_once_with_old_and_new() -> void:
	var map := GridFixtures.small_map()
	var events := _record(map)
	assert_bool(map.set_kind(Vector2i(0, 1), &"floor")).is_true()
	assert_int(events.size()).is_equal(1)
	assert_that(events[0][0]).is_equal(Vector2i(0, 1))
	assert_that(events[0][1]).is_equal(&"soft_rock")
	assert_that(events[0][2]).is_equal(&"floor")


func test_set_kind_same_kind_does_not_emit() -> void:
	var map := GridFixtures.small_map()
	var events := _record(map)
	assert_bool(map.set_kind(Vector2i(0, 1), &"soft_rock")).is_true()
	assert_int(events.size()).is_equal(0)


func test_set_kind_out_of_bounds_does_not_emit() -> void:
	var map := GridFixtures.small_map()
	var events := _record(map)
	assert_bool(map.set_kind(Vector2i(-1, 0), &"floor")).is_false()
	assert_bool(map.set_kind(Vector2i(4, 0), &"floor")).is_false()
	assert_int(events.size()).is_equal(0)

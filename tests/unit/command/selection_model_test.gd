extends GdUnitTestSuite
## M45-S09: SelectionModel click, box (crew only) and the cap of 40.

const CREW: Array[int] = [1, 2, 3, 4]


func _model(max_count: int = 40) -> SelectionModel:
	return SelectionModel.new(max_count, func(id: int) -> bool: return id < 100)


func test_click_selects_exactly_one() -> void:
	var m := _model()
	assert_bool(m.select_one(2)).is_true()
	assert_bool(m.select_one(3)).is_true()
	assert_array(m.ids()).is_equal([3])


func test_click_on_a_non_crew_id_clears() -> void:
	var m := _model()
	m.select_one(2)
	assert_bool(m.select_one(150)).is_false()
	assert_bool(m.is_empty()).is_true()


func test_box_picks_every_crew_unit_inside_and_never_intruders() -> void:
	var m := _model()
	var points := {1: Vector2(10, 10), 2: Vector2(50, 50), 3: Vector2(500, 500), 150: Vector2(20, 20)}
	assert_int(m.box_select(Rect2(0, 0, 100, 100), points)).is_equal(2)
	assert_array(m.ids()).is_equal([1, 2])
	assert_bool(m.contains(150)).is_false()


func test_box_with_nothing_inside_clears() -> void:
	var m := _model()
	m.select_one(1)
	m.box_select(Rect2(300, 300, 10, 10), {1: Vector2(0, 0)})
	assert_bool(m.is_empty()).is_true()


func test_cap_is_forty_from_data() -> void:
	assert_int(CommandConfig.load_file().selection_max).is_equal(40)
	var m := SelectionModel.new(CommandConfig.load_file().selection_max)
	var points := {}
	for i: int in 55:
		points[i] = Vector2(i, 0)
	assert_int(m.box_select(Rect2(-1, -1, 1000, 10), points)).is_equal(40)
	assert_int(m.count()).is_equal(40)
	assert_bool(m.add(54)).is_false()


func test_add_remove_prune_and_changed_signal() -> void:
	var m := _model(2)
	var fired: Array[int] = [0]
	m.changed.connect(func() -> void: fired[0] += 1)
	assert_bool(m.add(1)).is_true()
	assert_bool(m.add(1)).is_false()
	assert_bool(m.add(2)).is_true()
	assert_bool(m.add(3)).is_false() # cap 2
	m.prune([2] as Array[int])
	assert_array(m.ids()).is_equal([2])
	m.remove(2)
	assert_bool(m.is_empty()).is_true()
	assert_int(fired[0]).is_equal(4)

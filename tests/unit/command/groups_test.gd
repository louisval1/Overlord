extends GdUnitTestSuite
## M45-S09b: control groups (Ctrl+N saves, N recalls, second press jumps the camera,
## roster leavers dropped) and Shift-appended order queues.


func _setup(count: int) -> Array:
	var w := CommandWorld.new()
	var members: Array[StaffMember] = w.hire(count)
	var cc := CommandController.new(w.controller, w.roster, w.nav, w.command)
	return [w, cc, members]


func _ids(members: Array[StaffMember]) -> Array[int]:
	var ids: Array[int] = []
	for m: StaffMember in members:
		ids.append(m.id)
	return ids


func test_save_then_recall_selects_the_group() -> void:
	var s: Array = _setup(3)
	var cc: CommandController = s[1]
	var ids: Array[int] = _ids(s[2])
	cc.selection.set_ids(ids)
	assert_bool(cc.save_group(3)).is_true()
	cc.selection.clear()
	assert_int(cc.recall_group(3, 0)).is_equal(3)
	assert_array(cc.selection.ids()).is_equal(ids)
	assert_int(cc.group_of(ids[0])).is_equal(3)


func test_save_rejects_empty_selection_and_out_of_range_numbers() -> void:
	var cc: CommandController = _setup(2)[1]
	assert_bool(cc.save_group(1)).is_false()
	cc.selection.select_one(1)
	assert_bool(cc.save_group(6)).is_false()
	assert_bool(cc.save_group(0)).is_false()


func test_unit_that_left_the_roster_is_dropped() -> void:
	var s: Array = _setup(3)
	var w: CommandWorld = s[0]
	var cc: CommandController = s[1]
	var members: Array[StaffMember] = s[2]
	cc.selection.set_ids(_ids(members))
	cc.save_group(2)
	w.roster._members.erase(members[1])
	cc.selection.clear()
	assert_int(cc.recall_group(2, 0)).is_equal(2)
	assert_bool(cc.selection.contains(members[1].id)).is_false()
	assert_int(cc.group_of(members[1].id)).is_equal(0)


func test_second_quick_press_requests_camera_focus() -> void:
	var s: Array = _setup(2)
	var cc: CommandController = s[1]
	cc.selection.set_ids(_ids(s[2]))
	cc.save_group(1)
	var focused: Array[Vector2i] = []
	cc.camera_focus_requested.connect(func(cell: Vector2i) -> void: focused.append(cell))
	cc.recall_group(1, 1000)
	assert_int(focused.size()).is_equal(0)
	cc.recall_group(1, 1200)
	assert_int(focused.size()).is_equal(1)
	cc.recall_group(1, 5000) # too slow: a fresh first press
	assert_int(focused.size()).is_equal(1)


func test_shift_order_appends_in_order_and_plain_order_replaces() -> void:
	var s: Array = _setup(1)
	var w: CommandWorld = s[0]
	var cc: CommandController = s[1]
	var m: StaffMember = (s[2] as Array[StaffMember])[0]
	cc.selection.select_one(m.id)
	var a := Order.move(Vector2i(5, 2))
	var b := Order.move(Vector2i(8, 2))
	var c := Order.move(Vector2i(3, 3))
	cc.order_selected(a, false)
	cc.order_selected(b, true)
	assert_array(w.runner.queue_of(m.id).orders).is_equal([a, b])
	cc.order_selected(c, false)
	assert_array(w.runner.queue_of(m.id).orders).is_equal([c])

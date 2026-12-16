extends GdUnitTestSuite
## Guard posts and patrol routes: placing, assigning, unfilled lookup and the orders they give.


func test_guard_flag_is_one_per_cell() -> void:
	var posts := PostRegistry.new()
	var a: int = posts.add_guard(Vector2i(3, 4))
	assert_int(posts.add_guard(Vector2i(3, 4))).is_equal(a)
	assert_int(posts.ids().size()).is_equal(1)
	assert_int(posts.guard_at(Vector2i(3, 4))).is_equal(a)
	assert_int(posts.guard_at(Vector2i(0, 0))).is_equal(-1)


func test_patrol_needs_two_waypoints() -> void:
	var posts := PostRegistry.new()
	assert_int(posts.add_patrol([Vector2i(1, 1)] as Array[Vector2i])).is_equal(-1)
	var id: int = posts.add_patrol([Vector2i(1, 1), Vector2i(5, 1)] as Array[Vector2i])
	assert_bool(id > 0).is_true()
	assert_str(String(posts.kind_of(id))).is_equal("patrol")
	assert_int(posts.cells_of(id).size()).is_equal(2)


func test_assign_moves_unit_between_posts_and_unfilled_tracks_it() -> void:
	var posts := PostRegistry.new()
	var a: int = posts.add_guard(Vector2i(1, 1))
	var b: int = posts.add_guard(Vector2i(2, 2))
	assert_array(posts.unfilled()).contains_exactly([a, b])
	assert_bool(posts.assign(7, a)).is_true()
	assert_array(posts.unfilled()).contains_exactly([b])
	posts.assign(7, b)
	assert_int(posts.post_of(7)).is_equal(b)
	assert_array(posts.unfilled()).contains_exactly([a])
	assert_bool(posts.assign(7, 99)).is_false()


func test_order_for_builds_guard_and_patrol_orders() -> void:
	var posts := PostRegistry.new()
	var g: int = posts.add_guard(Vector2i(4, 4))
	var p: int = posts.add_patrol([Vector2i(1, 1), Vector2i(5, 1)] as Array[Vector2i])
	var guard: Order = posts.order_for(g)
	assert_int(guard.type).is_equal(Order.Type.GUARD)
	assert_int(guard.post_id).is_equal(g)
	assert_object(guard.cell).is_equal(Vector2i(4, 4))
	var patrol: Order = posts.order_for(p)
	assert_int(patrol.type).is_equal(Order.Type.PATROL)
	assert_int(patrol.waypoints.size()).is_equal(2)
	assert_object(posts.order_for(99)).is_null()


func test_remove_unassigns_units() -> void:
	var posts := PostRegistry.new()
	var a: int = posts.add_guard(Vector2i(1, 1))
	posts.assign(3, a)
	posts.remove(a)
	assert_int(posts.post_of(3)).is_equal(-1)
	assert_bool(posts.has_post(a)).is_false()

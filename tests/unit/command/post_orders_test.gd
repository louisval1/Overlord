extends GdUnitTestSuite
## Guard and Patrol orders, the post assigner and the armed CommandMode (unit-control rework).


func _lookout(w: CommandWorld) -> StaffMember:
	var m: StaffMember = w.hire(1)[0]
	m.role = &"lookout"
	return m


func _runner(w: CommandWorld) -> void:
	w.runner.register(Order.Type.GUARD, GuardOrderHandler.new())
	w.runner.register(Order.Type.PATROL, PatrolOrderHandler.new())


func test_guard_walks_to_the_post_and_stays_until_replaced() -> void:
	var w := CommandWorld.new()
	_runner(w)
	var a: StaffMember = w.hire(1)[0]
	w.controller.give_order(a.id, Order.guard(Vector2i(8, 2)))
	w.step(200)
	assert_object(a.cell).is_equal(Vector2i(8, 2))
	assert_bool(w.runner.is_ordered(a.id)).is_true() # never ends by itself
	w.step(100)
	assert_object(a.cell).is_equal(Vector2i(8, 2))
	w.controller.give_order(a.id, Order.move(Vector2i(2, 2)))
	w.step(300)
	assert_object(a.cell).is_equal(Vector2i(2, 2))


func test_patrol_visits_waypoints_in_a_loop() -> void:
	var w := CommandWorld.new()
	_runner(w)
	var a: StaffMember = w.hire(1)[0]
	var route: Array[Vector2i] = [Vector2i(3, 2), Vector2i(9, 2)]
	w.controller.give_order(a.id, Order.patrol(route))
	var seen: Dictionary = {}
	for _i: int in 600:
		w.step(1)
		seen[a.cell] = true
	assert_bool(seen.has(Vector2i(3, 2))).is_true()
	assert_bool(seen.has(Vector2i(9, 2))).is_true()
	assert_bool(w.runner.is_ordered(a.id)).is_true()


func test_assigner_gives_unfilled_post_to_idle_lookout_only() -> void:
	var w := CommandWorld.new()
	_runner(w)
	var runner_member: StaffMember = w.hire(1)[0]
	var posts := PostRegistry.new()
	var post: int = posts.add_guard(Vector2i(6, 3))
	var assigner := PostAssigner.new(posts, w.controller, w.roster)
	assert_int(assigner.update()).is_equal(0) # a Runner is not a Lookout
	var look: StaffMember = _lookout(w)
	assert_int(assigner.update()).is_equal(1)
	assert_int(posts.post_of(look.id)).is_equal(post)
	assert_int(posts.post_of(runner_member.id)).is_equal(-1)
	w.step(200)
	assert_object(look.cell).is_equal(Vector2i(6, 3))


func test_manual_order_frees_the_post_for_another_lookout() -> void:
	var w := CommandWorld.new()
	_runner(w)
	var one: StaffMember = _lookout(w)
	var posts := PostRegistry.new()
	var post: int = posts.add_guard(Vector2i(6, 3))
	var assigner := PostAssigner.new(posts, w.controller, w.roster)
	assigner.update()
	assert_int(posts.post_of(one.id)).is_equal(post)
	w.controller.give_order(one.id, Order.move(Vector2i(2, 2))) # the player takes the unit away
	var two: StaffMember = _lookout(w)
	assigner.update()
	assert_int(posts.post_of(one.id)).is_equal(-1)
	assert_int(posts.post_of(two.id)).is_equal(post)


func _mode(w: CommandWorld, posts: PostRegistry) -> Dictionary:
	var command := CommandController.new(w.controller, w.roster, w.nav, w.command)
	var assigner := PostAssigner.new(posts, w.controller, w.roster)
	return {"command": command, "mode": CommandMode.new(command, posts, assigner, w.nav)}


func test_move_and_attack_need_a_selection() -> void:
	var w := CommandWorld.new()
	_runner(w)
	var parts: Dictionary = _mode(w, PostRegistry.new())
	var mode: CommandMode = parts["mode"]
	assert_bool(mode.arm(CommandMode.Kind.MOVE)).is_false()
	assert_bool(mode.is_armed()).is_false()
	assert_bool(mode.arm(CommandMode.Kind.GUARD)).is_true() # a flag needs no unit
	assert_bool(mode.cancel()).is_true()
	assert_bool(mode.cancel()).is_false()


func test_armed_move_orders_selected_then_disarms() -> void:
	var w := CommandWorld.new()
	_runner(w)
	var a: StaffMember = w.hire(1)[0]
	var parts: Dictionary = _mode(w, PostRegistry.new())
	var command: CommandController = parts["command"]
	var mode: CommandMode = parts["mode"]
	command.selection.select_one(a.id)
	mode.arm(CommandMode.Kind.MOVE)
	assert_bool(mode.click(Vector2i(10, 3))).is_true()
	assert_bool(mode.is_armed()).is_false()
	assert_str(String(command.status_of(a.id))).is_equal("moving")
	w.step(300)
	assert_object(a.cell).is_equal(Vector2i(10, 3))


func test_armed_guard_plants_flag_and_mans_it_with_selection() -> void:
	var w := CommandWorld.new()
	_runner(w)
	var a: StaffMember = w.hire(1)[0]
	var posts := PostRegistry.new()
	var parts: Dictionary = _mode(w, posts)
	var command: CommandController = parts["command"]
	var mode: CommandMode = parts["mode"]
	command.selection.select_one(a.id)
	mode.arm(CommandMode.Kind.GUARD)
	mode.click(Vector2i(7, 3))
	var post: int = posts.guard_at(Vector2i(7, 3))
	assert_bool(post > 0).is_true()
	assert_int(posts.post_of(a.id)).is_equal(post)
	assert_str(String(command.status_of(a.id))).is_equal("returning") # still walking to the post
	w.step(300)
	assert_str(String(command.status_of(a.id))).is_equal("guarding")


func test_patrol_collects_numbered_waypoints_and_finishes() -> void:
	var w := CommandWorld.new()
	_runner(w)
	var a: StaffMember = w.hire(1)[0]
	var posts := PostRegistry.new()
	var parts: Dictionary = _mode(w, posts)
	var command: CommandController = parts["command"]
	var mode: CommandMode = parts["mode"]
	command.selection.select_one(a.id)
	mode.arm(CommandMode.Kind.PATROL)
	mode.click(Vector2i(3, 2))
	assert_bool(mode.finish_patrol()).is_false() # one waypoint is not a route
	assert_bool(mode.is_armed()).is_true()
	mode.click(Vector2i(9, 2))
	assert_int(mode.waypoints().size()).is_equal(2)
	assert_bool(mode.arm(CommandMode.Kind.PATROL)).is_true() # pressing Patrol again finishes
	assert_bool(mode.is_armed()).is_false()
	var post: int = posts.post_of(a.id)
	assert_str(String(posts.kind_of(post))).is_equal("patrol")
	w.step(50)
	assert_str(String(command.status_of(a.id))).is_equal("patrolling")


func test_armed_click_on_wall_is_refused_and_stays_armed() -> void:
	var w := CommandWorld.new()
	_runner(w)
	var a: StaffMember = w.hire(1)[0]
	var parts: Dictionary = _mode(w, PostRegistry.new())
	var command: CommandController = parts["command"]
	var mode: CommandMode = parts["mode"]
	command.selection.select_one(a.id)
	var reasons: Array[String] = []
	mode.refused.connect(func(r: String) -> void: reasons.append(r))
	mode.arm(CommandMode.Kind.MOVE)
	mode.click(Vector2i(0, 0))
	assert_array(reasons).contains_exactly(["armed_bad_cell"])
	assert_bool(mode.is_armed()).is_true()


func test_select_same_role_and_hold() -> void:
	var w := CommandWorld.new()
	_runner(w)
	var a: StaffMember = _lookout(w)
	var b: StaffMember = _lookout(w)
	var c: StaffMember = w.hire(1)[0]
	var parts: Dictionary = _mode(w, PostRegistry.new())
	var command: CommandController = parts["command"]
	assert_int(command.select_same_role(a.id)).is_equal(2)
	assert_bool(command.selection.contains(b.id)).is_true()
	assert_bool(command.selection.contains(c.id)).is_false()
	assert_int(command.hold_selected()).is_equal(2)
	assert_str(String(command.status_of(a.id))).is_equal("guarding")


func test_released_unit_is_not_taken_back_by_a_post() -> void:
	var w := CommandWorld.new()
	var look: StaffMember = _lookout(w)
	var posts := PostRegistry.new()
	posts.add_guard(Vector2i(6, 3))
	var parts: Dictionary = _mode(w, posts)
	var command: CommandController = parts["command"]
	var mode: CommandMode = parts["mode"]
	var assigner := PostAssigner.new(posts, w.controller, w.roster)
	assigner.update()
	assert_bool(w.runner.is_ordered(look.id)).is_true()
	command.selection.select_one(look.id)
	var mode2 := CommandMode.new(command, posts, assigner, w.nav)
	mode2.release_selected()
	assert_bool(w.runner.is_ordered(look.id)).is_false()
	assigner.update()
	assert_bool(w.runner.is_ordered(look.id)).is_false() # stays on autopilot
	assert_bool(assigner.assign_unit(look.id, posts.ids()[0])).is_true() # by hand it works again
	assert_bool(mode != null).is_true()

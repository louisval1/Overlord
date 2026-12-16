extends GdUnitTestSuite
## M45-S07: orders release and resume the job, override need seeking, work while
## paused, Esc clears, Seal 3 s / Unseal 1 s at the door through DoorControl.

const KITCHEN := Rect2i(10, 1, 3, 3)


func test_queue_is_fifo_and_replace_clears() -> void:
	var q := OrderQueue.new()
	q.push(Order.move(Vector2i(2, 2)), true)
	q.push(Order.move(Vector2i(3, 3)), true)
	assert_that(q.front().cell).is_equal(Vector2i(2, 2))
	q.pop_front()
	assert_that(q.front().cell).is_equal(Vector2i(3, 3))
	q.push(Order.move(Vector2i(4, 4)), false)
	assert_int(q.orders.size()).is_equal(1)
	assert_that(q.front().cell).is_equal(Vector2i(4, 4))


func test_escape_clears_orders_and_unit_goes_idle() -> void:
	var w := CommandWorld.new()
	var a: StaffMember = w.hire(1)[0]
	assert_bool(w.controller.give_order(a.id, Order.move(Vector2i(12, 3)))).is_true()
	w.step(8)
	assert_bool(w.runner.is_ordered(a.id)).is_true()
	assert_bool(w.controller.cancel_orders(a.id)).is_true()
	assert_bool(w.runner.is_ordered(a.id)).is_false()
	assert_str(String(a.state)).is_equal("idle")
	assert_bool(w.controller.cancel_orders(a.id)).is_false()
	var stopped: Vector2i = a.cell
	w.step(30)
	assert_that(a.cell).is_equal(stopped)


func test_move_walks_then_returns_to_the_same_job() -> void:
	var w := CommandWorld.new()
	var a: StaffMember = w.hire(1)[0]
	var jobs: Array[Job] = w.designate([Vector2i(8, 4)])
	w.step(30)
	assert_int(w.controller.job_of(a.id)).is_equal(jobs[0].id)
	w.controller.give_order(a.id, Order.move(Vector2i(2, 1)))
	assert_int(w.controller.job_of(a.id)).is_equal(StaffMember.NO_JOB)
	assert_str(String(jobs[0].status)).is_equal(String(Job.OPEN))
	var ticks: int = 0
	while w.runner.is_ordered(a.id) and ticks < 500:
		w.step(1)
		ticks += 1
	assert_that(a.cell).is_equal(Vector2i(2, 1))
	assert_int(w.controller.job_of(a.id)).is_equal(jobs[0].id)
	assert_int(jobs[0].claimed_by).is_equal(a.id)


func test_job_taken_meanwhile_unit_picks_another() -> void:
	var w := CommandWorld.new()
	var a: StaffMember = w.hire(1)[0]
	var jobs: Array[Job] = w.designate([Vector2i(8, 4)])
	w.step(30)
	w.controller.give_order(a.id, Order.move(Vector2i(2, 1)))
	var b: StaffMember = w.hire(1)[0]
	w.step(3)
	assert_int(jobs[0].claimed_by).is_equal(b.id)
	var other: Array[Job] = w.designate([Vector2i(9, 4)])
	var ticks: int = 0
	while w.runner.is_ordered(a.id) and ticks < 500:
		w.step(1)
		ticks += 1
	w.step(3)
	assert_int(w.controller.job_of(a.id)).is_not_equal(jobs[0].id)
	assert_int(w.controller.job_of(a.id)).is_equal(other[0].id)


func test_ordered_unit_is_not_given_a_job_while_ordered() -> void:
	var w := CommandWorld.new()
	var a: StaffMember = w.hire(1)[0]
	w.controller.give_order(a.id, Order.move(Vector2i(15, 3)))
	w.designate([Vector2i(8, 4)])
	w.step(20)
	assert_int(w.controller.job_of(a.id)).is_equal(StaffMember.NO_JOB)
	assert_bool(w.runner.is_ordered(a.id)).is_true()


func test_ordered_unit_ignores_hunger_but_needs_keep_decaying_then_eats() -> void:
	var w := CommandWorld.new()
	w.add_kitchen(KITCHEN, 2)
	var a: StaffMember = w.hire(1)[0]
	a.food = 30.0
	w.controller.give_order(a.id, Order.move(Vector2i(15, 3)))
	var before: float = a.food
	w.step(20)
	assert_bool(w.runner.is_ordered(a.id)).is_true()
	assert_str(String(a.state)).is_not_equal("seeking")
	assert_float(a.food).is_less(before)
	var ticks: int = 0
	while w.runner.is_ordered(a.id) and ticks < 500:
		w.step(1)
		ticks += 1
	assert_that(a.cell).is_equal(Vector2i(15, 3))
	w.step(600)
	assert_float(a.food).is_greater(90.0) # then it ate
	assert_int(w.wallet.supplies).is_equal(29)


func test_order_given_while_paused_runs_on_unpause() -> void:
	var w := CommandWorld.new()
	var a: StaffMember = w.hire(1)[0]
	w.clock.toggle_pause()
	assert_bool(w.controller.give_order(a.id, Order.move(Vector2i(6, 1)))).is_true()
	w.clock.advance(1.0)
	assert_that(a.cell).is_equal(Vector2i(1, 1))
	assert_bool(w.runner.is_ordered(a.id)).is_true()
	w.clock.toggle_pause()
	for _i: int in 20:
		w.clock.advance(1.0)
	assert_that(a.cell).is_equal(Vector2i(6, 1))


func test_seal_takes_three_seconds_at_the_door_and_unseal_one() -> void:
	var w := CommandWorld.new()
	var a: StaffMember = w.hire(1)[0]
	var door: BarrierRecord = w.add_door(Vector2i(5, 1), Vector2i(6, 1))
	w.controller.give_order(a.id, Order.seal(door.cell_a, door.cell_b))
	var tps: int = w.sim_config.ticks_per_second
	var seal_ticks: int = int(w.command.seal_seconds * tps)
	var ticks: int = 0
	while a.cell != Vector2i(5, 1) and ticks < 500:
		w.step(1)
		ticks += 1
	assert_that(a.cell).is_equal(Vector2i(5, 1))
	assert_str(door.mode).is_not_equal(BarrierRecord.MODE_SEALED)
	# The arrival tick is already the first work tick.
	assert_str(String(a.state)).is_equal("working")
	w.step(seal_ticks - 2)
	assert_str(door.mode).is_not_equal(BarrierRecord.MODE_SEALED)
	w.step(1)
	assert_str(door.mode).is_equal(BarrierRecord.MODE_SEALED)
	assert_bool(w.runner.is_ordered(a.id)).is_false()
	# Unseal: 1 s.
	w.controller.give_order(a.id, Order.unseal(door.cell_a, door.cell_b))
	var unseal_ticks: int = int(w.command.unseal_seconds * tps)
	w.step(unseal_ticks - 1)
	assert_str(door.mode).is_equal(BarrierRecord.MODE_SEALED)
	w.step(2)
	assert_str(door.mode).is_not_equal(BarrierRecord.MODE_SEALED)


func test_seal_on_a_missing_door_fails_and_unit_is_released() -> void:
	var w := CommandWorld.new()
	var a: StaffMember = w.hire(1)[0]
	w.controller.give_order(a.id, Order.seal(Vector2i(5, 1), Vector2i(6, 1)))
	w.step(2)
	assert_bool(w.runner.is_ordered(a.id)).is_false()


func test_unregistered_order_type_is_refused() -> void:
	var w := CommandWorld.new()
	var a: StaffMember = w.hire(1)[0]
	assert_bool(w.controller.give_order(a.id, Order.against(Order.Type.ATTACK, 3))).is_false()
	w.runner.register(Order.Type.ATTACK, OrderHandler.new())
	assert_bool(w.controller.give_order(a.id, Order.against(Order.Type.ATTACK, 3))).is_true()

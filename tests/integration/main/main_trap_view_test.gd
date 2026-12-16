extends GdUnitTestSuite
## The trap view keeps one node per registry trap.

func test_view_node_count_matches_registry() -> void:
	var runner := scene_runner("res://src/main.tscn")
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	main.debug_wallet().credit(5000)
	main.debug_wallet().credit_supplies(500)
	var traps: TrapRegistry = main.debug_traps()
	var view: TrapView = main.debug_trap_view()
	var free: Array[Vector2i] = []
	var entrance: Vector2i = main.debug_intruders().entrance
	for step: int in range(1, 12):
		var c := Vector2i(entrance.x, entrance.y + step)
		if free.size() < 2 and bool(traps.validate(&"bell", c)["ok"]):
			free.append(c)
	assert_int(free.size()).is_equal(2)
	assert_int(view.trap_count()).is_equal(traps.cells().size())
	main.place_trap(&"bell", free[0])
	main.place_trap(&"net", free[1])
	assert_int(view.trap_count()).is_equal(2)
	traps.finish_build(free[1])
	traps.on_cell_entered(-1, free[1])
	assert_int(view.trap_count()).is_equal(2)
	assert_str(view.variant_at(free[1])).is_equal("sprung")
	traps.remove(free[0])
	assert_int(view.trap_count()).is_equal(traps.cells().size())

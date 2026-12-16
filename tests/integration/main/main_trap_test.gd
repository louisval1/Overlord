extends GdUnitTestSuite
## M45-S04: traps in the running main scene.

const MAIN_SCENE := "res://src/main.tscn"
const MAX_STEPS := 3000


func _setup_main() -> Node:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	main.debug_wallet().credit(5000)
	main.debug_wallet().credit_supplies(500)
	MainTableHelper.place_table_and_map_table(main)
	return main


func test_runner_resets_a_sprung_net_via_the_job_board() -> void:
	var main: Node = await _setup_main()
	var service: RosterService = main.debug_roster_service()
	assert_bool(service.roster.hire(service.pool.candidates()[0])["ok"]).is_true()
	var traps: TrapRegistry = main.debug_traps()
	var cell: Vector2i = _corridor_cell(main)
	assert_bool(main.place_trap(&"net", cell)["ok"]).is_true()
	var steps: int = 0
	while steps < MAX_STEPS and not traps.is_built(cell):
		main._clock.advance(1.0)
		steps += 1
	assert_bool(traps.is_built(cell)).is_true()
	traps.on_cell_entered(999, cell) # springs it
	assert_bool(traps.is_sprung(cell)).is_true()
	steps = 0
	while steps < MAX_STEPS and traps.is_sprung(cell):
		main._clock.advance(1.0)
		steps += 1
	assert_bool(traps.is_sprung(cell)).is_false()


func test_burglar_crossing_a_net_is_netted_then_freed() -> void:
	var main: Node = await _setup_main()
	var traps: TrapRegistry = main.debug_traps()
	var intruders: IntruderController = main.debug_intruders()
	var cell: Vector2i = _corridor_cell(main)
	assert_bool(main.place_trap(&"net", cell)["ok"]).is_true()
	traps.finish_build(cell)
	var burglar: Intruder = intruders.spawn(&"burglar")
	var seen_netted := [false]
	intruders.netted.connect(func(_id: int, _c: Vector2i, _s: float) -> void: seen_netted[0] = true)
	var steps: int = 0
	while steps < MAX_STEPS and not seen_netted[0]:
		main._clock.advance(1.0)
		steps += 1
	assert_bool(seen_netted[0]).is_true()
	assert_bool(intruders.is_netted(burglar.id)).is_true()
	steps = 0
	while steps < 200 and intruders.is_netted(burglar.id):
		main._clock.advance(1.0)
		steps += 1
	assert_bool(intruders.is_netted(burglar.id)).is_false()


func test_witness_routes_around_a_fired_net() -> void:
	var main: Node = await _setup_main()
	var intruders: IntruderController = main.debug_intruders()
	var a: Intruder = intruders.spawn(&"burglar")
	var b: Intruder = intruders.spawn(&"burglar")
	var cell: Vector2i = Vector2i(a.cell.x + 1, a.cell.y)
	b.cell = a.cell
	assert_bool(intruders.net(a.id, cell, 8.0)).is_true()
	assert_bool(b.avoid_cells.has(cell)).is_true()
	assert_float(intruders.avoid_cost).is_equal(30.0)


## A dug corridor cell on the entrance row, outside any zone.
func _corridor_cell(main: Node) -> Vector2i:
	var entrance: Vector2i = main.debug_intruders().entrance
	var traps: TrapRegistry = main.debug_traps()
	for step: int in range(1, 12):
		var c := Vector2i(entrance.x, entrance.y + step)
		if bool(traps.validate(&"net", c)["ok"]):
			return c
	return entrance

extends GdUnitTestSuite
## Playtest-gate additions: dig coin (TEMPORARY stub) and Food/Rest work speed.

const ONE := "bbbbb\nb.sbb\nbbbbb\n"


func _world(rest: float) -> Array:
	var world := StaffWorld.new(ONE, Vector2i(1, 1))
	var staff_config: StaffConfig = StaffConfig.load_file()
	staff_config.rest_seek_below = 0.0 # keep the Runner working, not seeking a bed
	staff_config.food_seek_below = 0.0
	world.economy = EconomyConfig.load_file()
	world.needs = Needs.new(staff_config, world.sim_config.ticks_per_day)
	world.controller.bind_needs(world.needs, world.registry, RoomCatalog.load_file(), staff_config, world.economy, world.sim_config)
	var worker: StaffMember = world.hire(1)[0]
	worker.rest = rest
	world.designate([Vector2i(2, 1)])
	return [world, worker]


func _ticks_to_dig(rest: float) -> int:
	var pair: Array = _world(rest)
	return (pair[0] as StaffWorld).run_until_done(5000)


func test_tired_runner_digs_about_twice_as_slow() -> void:
	var fresh: int = _ticks_to_dig(100.0)
	var tired: int = _ticks_to_dig(9.0)
	# Walking (0 cells here) is unaffected; work time doubles.
	assert_int(tired).is_between(fresh * 2 - 3, fresh * 2 + 3)


func test_runner_is_paid_coin_per_dug_cell() -> void:
	var pair: Array = _world(100.0)
	var world: StaffWorld = pair[0]
	var before: int = world.wallet.funds
	world.run_until_done(5000)
	assert_int(world.wallet.funds - before).is_equal(world.economy.stub_coin_per_dug_cell)

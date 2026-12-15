extends GdUnitTestSuite
## Digging feeds room building: a finished dig credits Supplies per rock kind
## (economy.json supplies_per_soft_rock / supplies_per_hard_rock); ore keeps
## its jobs.json mine yield. Credits go through Wallet.credit_supplies (cap).

const MAP := "bbbbbbbbbb\nb.s......b\nbbbbbbbbbb\n"
const HARD_MAP := "bbbbbbbbbb\nb.h......b\nbbbbbbbbbb\n"
const ORE_MAP := "bbbbbbbbbb\nb.o......b\nbbbbbbbbbb\n"


func _dig(map_text: String) -> StaffWorld:
	var world := StaffWorld.new(map_text, Vector2i(1, 1))
	world.enable_needs()
	world.wallet.supplies = 0
	world.wallet.supplies_cap = 50
	world.hire(1)
	world.designate([Vector2i(2, 1)])
	world.run_until_done(5000)
	assert_int(world.board.count(Job.DONE)).is_equal(1)
	return world


func test_data_values() -> void:
	var economy: EconomyConfig = EconomyConfig.load_file()
	assert_int(economy.supplies_per_soft_rock).is_equal(1)
	assert_int(economy.supplies_per_hard_rock).is_equal(2)
	assert_int(economy.start_supplies).is_equal(30)
	assert_int(JobsConfig.load_file().supplies_yield(&"mine")).is_equal(10)


func test_soft_rock_credits_its_supplies() -> void:
	var world: StaffWorld = _dig(MAP)
	assert_int(world.wallet.supplies).is_equal(world.economy.supplies_per_soft_rock)


func test_hard_rock_credits_its_supplies() -> void:
	var world: StaffWorld = _dig(HARD_MAP)
	assert_int(world.wallet.supplies).is_equal(world.economy.supplies_per_hard_rock)


func test_dug_cell_still_pays_the_temporary_coin() -> void:
	var world := StaffWorld.new(MAP, Vector2i(1, 1))
	world.enable_needs()
	world.hire(1)
	var funds: int = world.wallet.funds
	world.designate([Vector2i(2, 1)])
	world.run_until_done(5000)
	assert_int(world.wallet.funds).is_equal(funds + world.economy.stub_coin_per_dug_cell)


func test_ore_pays_the_mine_yield_and_no_rock_bonus() -> void:
	var world: StaffWorld = _dig(ORE_MAP)
	assert_int(world.wallet.supplies).is_equal(world.jobs_config.supplies_yield(&"mine"))


func test_dig_credit_is_clamped_to_the_cap() -> void:
	var world := StaffWorld.new(HARD_MAP, Vector2i(1, 1))
	world.enable_needs()
	world.wallet.supplies_cap = 50
	world.wallet.supplies = 49
	world.hire(1)
	world.designate([Vector2i(2, 1)])
	world.run_until_done(5000)
	assert_int(world.wallet.supplies).is_equal(50)

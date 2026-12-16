extends GdUnitTestSuite
## The game menu pauses on open and restores the speed on close.


func test_open_pauses_and_close_restores_speed() -> void:
	var clock := SimClock.new(SimConfig.load_file())
	clock.set_speed(2)
	var menu := auto_free(GameMenu.new()) as GameMenu
	menu.setup(clock, StyleBoxFlat.new(), func(_b: Button, _a: bool) -> void: pass)
	menu.open()
	assert_int(clock.speed()).is_equal(0)
	assert_bool(menu.is_open()).is_true()
	menu.close()
	assert_int(clock.speed()).is_equal(2)
	assert_bool(menu.is_open()).is_false()

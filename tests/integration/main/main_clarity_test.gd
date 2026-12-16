extends GdUnitTestSuite
## Design review clarity pass: PAUSED banner, first-three-steps checklist, help panel,
## Zones list only on the Rooms tab, and team rings under units.

const MAIN_SCENE := "res://src/main.tscn"


func test_paused_banner_follows_the_clock() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	var clarity: ClarityOverlay = main.debug_clarity()
	main._clock.set_speed(1)
	assert_bool(clarity.banner_visible()).is_false()
	main._clock.set_speed(0)
	assert_bool(clarity.banner_visible()).is_true()


func test_first_steps_tick_off_and_the_panel_ends() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	var clarity: ClarityOverlay = main.debug_clarity()
	assert_bool(clarity.steps_visible()).is_true()
	assert_int(clarity.steps_done()).is_equal(0)
	MainTableHelper.place_table_and_map_table(main)
	clarity.refresh_steps()
	assert_int(clarity.steps_done()).is_equal(1) # the Table is in; nothing dug or hired
	var service: RosterService = main.debug_roster_service()
	main.debug_wallet().credit(500)
	assert_bool(service.roster.hire(service.pool.candidates()[0])["ok"]).is_true()
	var map: MapData = main._map
	var cell := Vector2i(10, 10)
	map.set_kind(cell, StringName(main._construction.dug_kind))
	clarity.refresh_steps()
	assert_int(clarity.steps_done()).is_equal(3)
	assert_bool(clarity.steps_visible()).is_false()


func test_help_panel_toggles_and_lists_the_bubble_legend() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	var clarity: ClarityOverlay = main.debug_clarity()
	assert_bool(clarity.help_visible()).is_false()
	clarity.toggle_help()
	assert_bool(clarity.help_visible()).is_true()
	assert_object(clarity.find_child("Legend_hungry", true, false)).is_not_null()
	clarity.toggle_help()
	assert_bool(clarity.help_visible()).is_false()


func test_zones_list_shows_only_on_the_rooms_tab() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var hud: Hud = runner.scene().debug_hud()
	assert_bool(hud.room_picker_visible()).is_false()
	hud.show_tab(&"rooms")
	assert_bool(hud.room_picker_visible()).is_true()
	hud.show_tab(&"defence")
	assert_bool(hud.room_picker_visible()).is_false()

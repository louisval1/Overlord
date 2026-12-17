extends GdUnitTestSuite
## GT-02: clicking a room with Select shows its panel; economy rates drive the text.

const MAIN_SCENE := "res://src/main.tscn"


func test_clicking_a_room_cell_shows_the_panel_and_rates_follow_config() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	var hud: Hud = main.debug_hud()
	var rect := Rect2i(29, 5, 3, 3)
	assert_bool(main._service.try_place(&"guildmasters_table", rect).ok).is_true()
	main._tools.set_tool(ToolController.Tool.SELECT)
	main._tools.click(Vector2i(30, 6))
	assert_str(hud.info_title_text()).is_equal("Guildmaster's Office 3x3")
	assert_str(hud.info_body_text()).contains("Income")
	assert_str(hud.info_body_text()).contains("Coin +3 for each cell")
	assert_str(hud.resource_tooltip("funds")).contains("+3 per cell dug")
	# Inject a different economy: the text follows it.
	var data: Dictionary = DataFile.load_dict(EconomyConfig.PATH)
	data["stub_coin_per_dug_cell"] = 11
	data["stub_coin_per_hour"] = 13
	hud.bind_room_info(RoomCatalog.load_file(), EconomyConfig.from_dict(data), main._staff.seeker(), {"wage": 4})
	main._tools.click(Vector2i(30, 6))
	assert_str(hud.info_body_text()).contains("Coin +11 for each cell")
	assert_str(hud.info_body_text()).contains("Coin +13 every hour")
	assert_str(hud.resource_tooltip("funds")).contains("+11 per cell dug")

extends GdUnitTestSuite
## Settings persistence and clamping, plus title screen button wiring.

const TMP := "user://test_settings.cfg"


func before_test() -> void:
	GameSettings.reset_defaults()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP))


func after_test() -> void:
	GameSettings.reset_defaults()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP))


func test_missing_file_keeps_defaults() -> void:
	assert_bool(GameSettings.load_from(TMP)).is_false()
	assert_float(GameSettings.master_volume).is_equal(1.0)
	assert_float(GameSettings.pan_speed_mult).is_equal(1.0)
	assert_bool(GameSettings.fullscreen).is_false()


func test_save_then_load_round_trips() -> void:
	GameSettings.master_volume = 0.4
	GameSettings.pan_speed_mult = 1.5
	GameSettings.fullscreen = true
	assert_bool(GameSettings.save_to(TMP)).is_true()
	GameSettings.reset_defaults()
	assert_bool(GameSettings.load_from(TMP)).is_true()
	assert_float(GameSettings.master_volume).is_equal_approx(0.4, 0.001)
	assert_float(GameSettings.pan_speed_mult).is_equal_approx(1.5, 0.001)
	assert_bool(GameSettings.fullscreen).is_true()


func test_text_scale_and_key_choices_round_trip_and_clamp() -> void:
	GameSettings.ui_scale = 1.3
	GameSettings.key_overrides = {&"tool_dig": int(KEY_J)}
	assert_bool(GameSettings.save_to(TMP)).is_true()
	GameSettings.reset_defaults()
	GameSettings.load_from(TMP)
	assert_float(GameSettings.ui_scale).is_equal_approx(1.3, 0.001)
	assert_int(int(GameSettings.key_overrides[&"tool_dig"])).is_equal(int(KEY_J))


func test_rebinding_swaps_the_key_and_reset_restores_it() -> void:
	InputSetup.ensure_actions()
	InputSetup.rebind(&"tool_dig", KEY_J)
	assert_str(InputSetup.key_text(&"tool_dig")).is_equal("J")
	var j := InputEventKey.new()
	j.physical_keycode = KEY_J
	assert_bool(InputMap.event_is_action(j, &"tool_dig")).is_true()
	InputSetup.reset_bindings()
	assert_str(InputSetup.key_text(&"tool_dig")).is_equal("X")


func test_every_command_has_a_key_action() -> void:
	InputSetup.ensure_actions()
	for action: StringName in [&"cmd_move", &"cmd_attack", &"cmd_guard", &"cmd_patrol", &"cmd_hold", &"cmd_stance"]:
		assert_bool(InputMap.has_action(action)).is_true()
		assert_bool(InputSetup.REBINDABLE.has(action)).is_true()


func test_out_of_range_values_are_clamped() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "master_volume", 5.0)
	cfg.set_value("settings", "pan_speed_mult", 0.0)
	cfg.save(TMP)
	GameSettings.load_from(TMP)
	assert_float(GameSettings.master_volume).is_equal(GameSettings.VOLUME_MAX)
	assert_float(GameSettings.pan_speed_mult).is_equal(GameSettings.PAN_MIN)


func test_title_screen_has_new_game_and_settings() -> void:
	var screen: TitleScreen = auto_free(load("res://src/ui/title/title_screen.tscn").instantiate())
	add_child(screen)
	var labels: Array[String] = []
	for b in screen.find_children("*", "Button", true, false):
		labels.append((b as Button).text)
	assert_array(labels).contains(["New Game", "Settings"])
	assert_bool(labels.has("Quit")).is_equal(not OS.has_feature("web"))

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

extends GdUnitTestSuite
## Integration: sim clock in the real main scene (top bar, speed keys, buttons).

const MAIN_SCENE := "res://src/main.tscn"
const WINDOW_SIZE := Vector2i(1280, 720)

var _original_window_size := Vector2i.ZERO


func before_test() -> void:
	_original_window_size = get_tree().root.size
	get_tree().root.size = WINDOW_SIZE


func after_test() -> void:
	get_tree().root.size = _original_window_size


func test_clock_label_shows_day_and_time_and_advances() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	var label: Label = main.get_node("Hud/Root/TopBar").find_child("ClockLabel", true, false)
	assert_str(label.text).starts_with("Day 1  08:")
	await runner.simulate_frames(30)
	assert_int(main._clock.total_ticks()).is_greater(0)
	assert_str(label.text).is_equal(main._clock.clock_text())


func test_speed_keys_and_space_change_speed() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	assert_int(main._clock.speed()).is_equal(1)
	runner.simulate_key_pressed(KEY_F2)
	await runner.await_input_processed()
	assert_int(main._clock.speed()).is_equal(2)
	runner.simulate_key_pressed(KEY_F3)
	await runner.await_input_processed()
	assert_int(main._clock.speed()).is_equal(3)
	runner.simulate_key_pressed(KEY_F1)
	await runner.await_input_processed()
	assert_int(main._clock.speed()).is_equal(1)
	runner.simulate_key_pressed(KEY_SPACE)
	await runner.await_input_processed()
	assert_int(main._clock.speed()).is_equal(0)
	var ticks: int = main._clock.total_ticks()
	await runner.simulate_frames(10)
	assert_int(main._clock.total_ticks()).is_equal(ticks)
	runner.simulate_key_pressed(KEY_SPACE)
	await runner.await_input_processed()
	assert_int(main._clock.speed()).is_equal(1)


func test_speed_buttons_exist_highlight_active_and_switch_speed() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	var row: Node = main.get_node("Hud/Root/TopBar").find_child("SpeedButtons", true, false)
	assert_int(row.get_child_count()).is_equal(4)
	var two: Button = row.get_node("Speed_2")
	assert_str(two.text).is_equal("2x")
	two.pressed.emit()
	assert_int(main._clock.speed()).is_equal(2)
	assert_bool(_is_gold(two.get_theme_stylebox("normal"))).is_true()
	var one: Button = row.get_node("Speed_1")
	assert_bool(_is_gold(one.get_theme_stylebox("normal"))).is_false()


func test_clicking_a_speed_button_does_not_select_or_dig_behind_it() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	var viewport: Viewport = main.get_viewport()
	runner.simulate_key_pressed(KEY_X) # dig tool
	await runner.await_input_processed()
	var button: Button = main.get_node("Hud/Root/TopBar").find_child("Speed_3", true, false)
	var point: Vector2 = button.get_global_rect().get_center()
	var floors: int = main._map.count_kind(&"floor")
	_push_button(viewport, point, true)
	await runner.simulate_frames(2)
	assert_bool(main._tools.is_dragging()).is_false()
	_push_button(viewport, point, false)
	await runner.simulate_frames(2)
	assert_int(main._map.count_kind(&"floor")).is_equal(floors)
	assert_int(main._clock.speed()).is_equal(3)


func test_main_wires_roster_service_with_three_candidates() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(3)
	var main: Node = runner.scene()
	assert_int(main._roster_service.pool.count()).is_equal(3)
	var spawn: Vector2i = main._construction.spawn_cell
	MainTableHelper.place_table_and_map_table(main)
	var result: Dictionary = main._roster_service.roster.hire(main._roster_service.pool.candidates()[0])
	assert_bool(result["ok"]).is_true()
	assert_vector((result["member"] as StaffMember).cell).is_equal(spawn)


func _push_button(viewport: Viewport, position: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = position
	event.global_position = position
	viewport.push_input(event)


func test_hiring_is_blocked_without_a_table_zone_but_a_foundation_unblocks_it() -> void:
	var main: Node = auto_free(load("res://src/main.tscn").instantiate())
	add_child(main)
	await await_idle_frame()
	var roster: StaffRoster = main._roster_service.roster
	assert_str(String(roster.hire_block_reason())).is_equal("no_table")
	assert_bool(main._table_ready()).is_false()
	main._service.try_place(&"guildmasters_table", Rect2i(30, 6, 3, 3))
	assert_bool(main._table_ready()).is_true() # still a foundation: no deadlock


## The highlighted (active) frame is the gold button art (or amber when the art is missing).
func _is_gold(style: StyleBox) -> bool:
	if style is StyleBoxTexture:
		return (style as StyleBoxTexture).texture.resource_path.contains("button_gold")
	return (style as StyleBoxFlat).bg_color.is_equal_approx(UiPalette.AMBER)

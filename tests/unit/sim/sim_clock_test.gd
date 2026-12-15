extends GdUnitTestSuite
## M3-S02: sim clock and sim.json config.

const CONFIG_JSON := """{
	"ticks_per_second": 10, "speeds": {"0": 0.0, "1": 1.0, "2": 2.0, "3": 3.0},
	"speed_labels": {"0": "Pause", "1": "1x", "2": "2x", "3": "3x"},
	"default_speed": 1, "max_ticks_per_frame": 12, "ticks_per_day": 100, "start_hour": 0.0
}"""
const FRAME := 0.1


func _clock() -> SimClock:
	return SimClock.new(SimConfig.from_json_text(CONFIG_JSON))


func test_n_frames_at_2x_give_2n_ticks() -> void:
	var clock := _clock()
	clock.set_speed(2)
	var total: int = 0
	for _i: int in 7:
		total += clock.advance(FRAME)
	assert_int(total).is_equal(14)
	assert_int(clock.total_ticks()).is_equal(14)


func test_1x_runs_ten_ticks_per_second() -> void:
	var clock := _clock()
	var total: int = 0
	for _i: int in 60:
		total += clock.advance(1.0 / 60.0)
	assert_int(total).is_between(9, 10)


func test_pause_gives_zero_ticks() -> void:
	var clock := _clock()
	clock.set_speed(0)
	assert_int(clock.advance(FRAME)).is_equal(0)
	assert_int(clock.advance(5.0)).is_equal(0)


func test_cap_holds_on_a_one_second_frame_and_drops_backlog() -> void:
	var clock := _clock()
	clock.set_speed(3)
	assert_int(clock.advance(1.0)).is_equal(12)
	assert_int(clock.advance(0.0)).is_equal(0)


func test_tick_signal_carries_count() -> void:
	var clock := _clock()
	var counts: Array[int] = []
	clock.tick.connect(func(c: int) -> void: counts.append(c))
	clock.advance(FRAME)
	assert_array(counts).is_equal([1])


func test_speed_changed_only_on_real_change_and_rejects_unknown() -> void:
	var clock := _clock()
	var seen: Array[int] = []
	clock.speed_changed.connect(func(s: int) -> void: seen.append(s))
	clock.set_speed(1)
	clock.set_speed(9)
	clock.set_speed(3)
	assert_array(seen).is_equal([3])


func test_toggle_pause_returns_to_previous_speed() -> void:
	var clock := _clock()
	clock.set_speed(3)
	clock.toggle_pause()
	assert_int(clock.speed()).is_equal(0)
	clock.toggle_pause()
	assert_int(clock.speed()).is_equal(3)


func test_day_and_hour_derive_from_ticks() -> void:
	var clock := _clock()
	assert_int(clock.day()).is_equal(1)
	assert_float(clock.hour_of_day()).is_equal(0.0)
	clock.set_speed(3)
	clock.advance(FRAME * 10.0 / 3.0) # 10 ticks
	assert_float(clock.hour_of_day()).is_equal_approx(2.4, 0.001)
	assert_str(clock.clock_text()).is_equal("Day 1  02:24")


func test_day_changed_fires_once_per_day() -> void:
	var clock := _clock()
	clock.set_speed(3)
	var days: Array[int] = []
	clock.day_changed.connect(func(d: int) -> void: days.append(d))
	for _i: int in 40: # 40 frames x 3 ticks = 120 ticks, ticks_per_day 100
		clock.advance(FRAME)
	assert_array(days).is_equal([2])
	assert_int(clock.day()).is_equal(2)
	for _i: int in 70: # 210 more ticks -> tick 330 -> day 4
		clock.advance(FRAME)
	assert_array(days).is_equal([2, 3, 4])


func test_start_hour_offsets_the_clock() -> void:
	var config := SimConfig.from_json_text(CONFIG_JSON.replace('"start_hour": 0.0', '"start_hour": 8.0').replace('"ticks_per_day": 100', '"ticks_per_day": 240'))
	assert_str(SimClock.new(config).clock_text()).is_equal("Day 1  08:00")


func test_bad_text_logs_error_and_falls_back() -> void:
	var config := SimConfig.from_json_text("not json")
	assert_int(config.ticks_per_second).is_equal(10)
	assert_int(config.speeds.size()).is_equal(2)
	assert_float(config.speeds[0]).is_equal(0.0)
	var clock := SimClock.new(config)
	assert_int(clock.advance(FRAME)).is_equal(1)


func test_bad_values_fall_back_per_field() -> void:
	var config := SimConfig.from_dict({"ticks_per_second": -3, "speeds": {"0": 1.0, "1": 2.0}, "ticks_per_day": 0})
	assert_int(config.ticks_per_second).is_equal(10)
	assert_int(config.ticks_per_day).is_equal(6000)
	assert_int(config.speeds.size()).is_equal(2)
	assert_float(config.speeds[0]).is_equal(0.0)


func test_missing_file_falls_back() -> void:
	var config := SimConfig.load_file("res://assets/data/does_not_exist.json")
	assert_int(config.max_ticks_per_frame).is_equal(12)


func test_shipped_sim_json_has_four_speeds() -> void:
	var config := SimConfig.load_file()
	assert_array(config.speeds).is_equal([0.0, 1.0, 2.0, 3.0])
	assert_array(config.speed_labels).is_equal(["Pause", "1x", "2x", "3x"])

extends GdUnitTestSuite
## Recreation breaks at the Crown and Rat (design/recreation.md 1 and 2).

const FLOOR := "bbbbbbbbbbbbbbbbbb\nb................b\nb................b\nb................b\nb................b\nb................b\nb................b\nb................b\nbbbbbbbbbbbbbbbbbb\n"
const CROWN := Rect2i(10, 1, 5, 5)


func _world() -> StaffWorld:
	var world := StaffWorld.new(FLOOR, Vector2i(1, 1))
	world.enable_needs()
	world.wallet.supplies = 30
	return world


func test_bored_runner_walks_to_the_crown_and_rat_and_recovers() -> void:
	var world: StaffWorld = _world()
	world.add_crown(CROWN)
	var a: StaffMember = world.hire(1)[0]
	a.recreation = 20.0
	world.step(1)
	assert_str(String(a.state)).is_equal("seeking")
	world.step(1200)
	assert_float(a.recreation).is_greater(85.0)
	assert_bool(CROWN.has_point(a.cell)).is_true()
	assert_str(String(a.state)).is_equal("idle")


func test_two_runners_on_a_break_together_earn_the_social_bonus() -> void:
	var world: StaffWorld = _world()
	world.add_crown(CROWN)
	var crew: Array[StaffMember] = world.hire(2)
	for m: StaffMember in crew:
		m.recreation = 20.0
	world.step(1500)
	assert_bool(crew[0].social_today or crew[1].social_today).is_true()


func test_no_crown_and_rat_marks_nowhere_to_unwind() -> void:
	var world: StaffWorld = _world()
	var a: StaffMember = world.hire(1)[0]
	a.recreation = 20.0
	world.step(5)
	assert_bool(a.no_unwind_today).is_true()

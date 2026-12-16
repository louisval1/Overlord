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


func test_each_piece_has_its_own_recreation_rate() -> void:
	var world: StaffWorld = _world()
	var room: PlacedRoom = world.add_crown(CROWN)
	var barrel: PlacedFurniture = world.place_furniture(room, &"ale_barrel", CROWN.position + Vector2i(3, 0))
	var beside_barrel: Vector2i = barrel.cells()[0] + Vector2i(1, 0)
	assert_float(world.room_catalog.recreation_rate_at(room, beside_barrel, 1.0)).is_equal_approx(100.0 / 60.0, 0.001)
	assert_float(world.room_catalog.recreation_rate_at(room, CROWN.position + Vector2i(0, 3), 1.0)).is_equal_approx(70.0 / 60.0, 0.001)
	# a cell no recreation piece serves gets the fallback
	assert_float(world.room_catalog.recreation_rate_at(room, CROWN.position + Vector2i(4, 4), 1.0)).is_equal(1.0)

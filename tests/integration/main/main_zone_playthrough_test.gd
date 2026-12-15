extends GdUnitTestSuite
## Whole early loop through the real Main scene services, no UI clicks:
## place a Table zone, hire (a foundation Table must unlock hiring), Runners
## build it, place furniture, Runners build that, a tired Runner sleeps in a bed.

const TABLE := Rect2i(31, 6, 3, 3)
const BUNKS := Rect2i(34, 6, 4, 4)


func test_zone_hire_build_furnish_and_sleep() -> void:
	var main: Node = auto_free(load("res://src/main.tscn").instantiate())
	add_child(main)
	await await_idle_frame()
	var roster: StaffRoster = main._roster_service.roster
	assert_bool(bool(main._service.try_place(&"guildmasters_table", TABLE).ok)).is_true()
	# A foundation Table must not deadlock hiring.
	for i: int in 3:
		var pool: Array = main._roster_service.pool.candidates()
		assert_bool(bool(roster.hire(pool[0])["ok"])).is_true()
	assert_bool(bool(main._service.try_place(&"bone_bunks", BUNKS).ok)).is_true()
	main._staff.tick(1500)
	var table: PlacedRoom = main._registry.room_at(TABLE.position)
	var bunks: PlacedRoom = main._registry.room_at(BUNKS.position)
	assert_bool(table.is_complete()).is_true()
	assert_bool(bunks.is_complete()).is_true()
	assert_bool(main._furniture_service.try_place(&"map_table", table.id, TABLE.position, 0).ok).is_true()
	assert_bool(main._furniture_service.try_place(&"bunk", bunks.id, BUNKS.position, 0).ok).is_true()
	assert_bool(main._furniture_service.try_place(&"bunk", bunks.id, BUNKS.position + Vector2i(1, 0), 0).ok).is_true()
	main._staff.tick(1500)
	for f: PlacedFurniture in main._furniture_registry.by_room(table.id) + main._furniture_registry.by_room(bunks.id):
		assert_bool(f.built).is_true()
	# Beds exist now: a tired Runner goes to sleep in one of them.
	var runner: StaffMember = roster.members()[0]
	runner.rest = 5.0
	main._staff.tick(600)
	assert_float(runner.rest).is_greater(5.0)

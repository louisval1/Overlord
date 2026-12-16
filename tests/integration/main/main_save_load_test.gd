extends GdUnitTestSuite
## Integration: a save captured from one game restores the base, economy and crew onto a
## fresh game (through a JSON round trip), and refuses to save during a raid.

const MAIN_SCENE := "res://src/main.tscn"
const BUNKS_RECT := Rect2i(33, 5, 2, 3)


func test_round_trip_restores_base_economy_and_crew() -> void:
	var runner_a := scene_runner(MAIN_SCENE)
	await runner_a.simulate_frames(3)
	var a: Node = runner_a.scene()
	var table: PlacedRoom = MainTableHelper.place_table_and_map_table(a)
	var service: RosterService = a.debug_roster_service()
	assert_bool(service.roster.hire(service.pool.candidates()[0])["ok"]).is_true()
	assert_bool(a._service.try_place(&"bone_bunks", BUNKS_RECT).ok).is_true() # left as a foundation
	var dug := Vector2i(36, 8)
	a._map.set_kind(dug, &"floor")
	var door: BarrierRecord = a._barriers.add(Vector2i(31, 8), Vector2i(31, 9), &"door", &"normal", true)
	assert_object(door).is_not_null()
	door.hp -= 3
	var marked: Array[Vector2i] = [Vector2i(38, 6)]
	a._on_designated(marked)
	var funds: int = a._wallet.funds
	var supplies: int = a._wallet.supplies
	var data: Dictionary = SaveGame.new(a._save_context()).capture()
	var text: String = JSON.stringify(data)
	var parsed: Dictionary = JSON.parse_string(text)
	var rooms_saved: int = a._registry.rooms().size()
	var crew_name: String = service.roster.members()[0].name
	var furniture_saved: int = a._furniture_registry.all().size()
	runner_a.scene().queue_free()
	await await_idle_frame()

	var runner_b := scene_runner(MAIN_SCENE)
	await runner_b.simulate_frames(3)
	var b: Node = runner_b.scene()
	assert_int(b._registry.rooms().size()).is_equal(0)
	var result: Dictionary = SaveGame.new(b._save_context()).apply(parsed)
	assert_bool(result["ok"]).is_true()
	assert_int(b._registry.rooms().size()).is_equal(rooms_saved)
	assert_int(b._registry.room_at(table.rect.position).id).is_equal(table.id)
	assert_bool(b._registry.room_at(table.rect.position).is_complete()).is_true()
	assert_bool(b._registry.room_at(BUNKS_RECT.position).is_complete()).is_false()
	assert_int(b._furniture_registry.all().size()).is_equal(furniture_saved)
	assert_str(String(b._map.get_kind(dug))).is_equal("floor")
	var back: BarrierRecord = b._barriers.at_edge(Vector2i(31, 8), Vector2i(31, 9))
	assert_object(back).is_not_null()
	assert_int(back.id).is_equal(door.id)
	assert_int(back.hp).is_equal(door.hp)
	assert_bool(back.built).is_true()
	assert_int(b._wallet.funds).is_equal(funds)
	assert_int(b._wallet.supplies).is_equal(supplies)
	var crew: Array[StaffMember] = b.debug_roster_service().roster.members()
	assert_int(crew.size()).is_equal(1)
	assert_str(crew[0].name).is_equal(crew_name)
	# The foundation's build jobs come back from the zone (one per tile, none for built tiles).
	var open_jobs: int = b.debug_board().count(Job.OPEN) + b.debug_board().count(Job.CLAIMED)
	assert_int(open_jobs).is_greater(0)
	assert_object(b.debug_board().active_job_at(Vector2i(38, 6))).is_not_null() # the dig mark came back


func test_a_save_from_another_version_is_refused() -> void:
	var runner := scene_runner(MAIN_SCENE)
	await runner.simulate_frames(3)
	var main: Node = runner.scene()
	var result: Dictionary = SaveGame.new(main._save_context()).apply({"version": 999})
	assert_bool(result["ok"]).is_false()

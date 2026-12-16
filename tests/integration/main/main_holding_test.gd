extends GdUnitTestSuite
## Integration: holding zone and furniture placed through main (M45-S10).


func test_holding_zone_slots_through_main() -> void:
	var runner := scene_runner("res://src/main.tscn")
	await runner.simulate_frames(5)
	var main: Node = runner.scene()
	main._apply_evidence_args(PackedStringArray([
		"--evidence-place=guildmasters_table,31,6,33,8",
		"--evidence-place=holding_cells,34,6,37,9",
		"--evidence-complete",
		"--evidence-furniture=cell_door,34,6,0",
		"--evidence-furniture=cot,35,7,0",
		"--evidence-furniture=shackle_post,37,9,0",
	]))
	var holding: HoldingService = main._holding
	assert_int(main._registry.count_of_type(&"holding_cells")).is_equal(1)
	assert_int(holding.total_slots()).is_equal(2)
	var alerts: Array[int] = []
	holding.red_alert.connect(func(c: Captive) -> void: alerts.append(c.intruder_id))
	holding.capture(1, &"burglar", Vector2i(35, 8))
	holding.capture(2, &"spy", Vector2i(36, 8))
	assert_int(holding.used_slots()).is_equal(2)
	holding.capture(3, &"burglar", Vector2i(36, 6))
	assert_array(alerts).is_equal([3])
	var room: PlacedRoom = main._registry.rooms_of_type(&"holding_cells")[0]
	assert_int(holding.captives_in_room(room.id)).is_equal(3)
	var catalog: RoomCatalog = main._service.room_catalog()
	assert_int(catalog.slot_cells(room).size()).is_equal(2)
	assert_str(catalog.slot_label(&"holding_cells")).is_equal("Cells")

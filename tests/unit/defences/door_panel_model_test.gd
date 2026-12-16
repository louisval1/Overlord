extends GdUnitTestSuite
## Door panel model (M45-S03e/f): role presets, copy and paste, upgrade, stats, zone controls, door feed.

var _catalog: BarrierCatalog
var _wallet: Wallet
var _reg: BarrierRegistry
var _control: DoorControl
var _model: DoorPanelModel
var _rooms: RoomRegistry


func _setup(coin: int = 1000) -> void:
	_catalog = BarrierCatalog.load_file()
	_wallet = Wallet.new(coin, 50)
	_reg = BarrierRegistry.new(_catalog, _wallet)
	_control = DoorControl.new(_reg, _catalog, 10)
	_rooms = RoomRegistry.new()
	_model = DoorPanelModel.new(_reg, _control, _catalog, {"door_tier_vault": "Vault door"})
	_model.bind_wallet(_wallet)
	_model.bind_defenders([&"lookout"])
	_model.bind_zones(_rooms, null, DoorGroups.new(_reg, _control))


func _door(x: int, y: int, tier: StringName = &"secure") -> BarrierRecord:
	return _reg.add(Vector2i(x, y), Vector2i(x + 1, y), &"door", tier, true)


func test_role_presets_all_and_defenders_only() -> void:
	_setup()
	var door: BarrierRecord = _door(2, 2)
	_model.select(door.id)
	assert_bool(_model.set_roles_defenders()).is_true()
	assert_array(door.roles).is_equal([&"lookout"])
	assert_bool(_model.set_roles_all()).is_true()
	assert_array(door.roles).is_equal(_catalog.default_roles(&"secure"))


func test_defender_roles_come_from_staff_json() -> void:
	assert_array(StaffConfig.load_file().defender_roles()).is_equal([&"lookout"])


func test_copy_and_paste_mode_roles_and_unbar() -> void:
	_setup()
	var a: BarrierRecord = _door(2, 2)
	var b: BarrierRecord = _door(5, 2, &"normal")
	_model.select(a.id)
	_model.set_mode(BarrierRecord.MODE_OPEN)
	_model.set_roles_defenders()
	_model.set_crew_may_unbar(true)
	assert_bool(_model.copy_settings()).is_true()
	_model.select(b.id)
	assert_bool(_model.paste_settings()).is_true()
	assert_str(b.mode).is_equal(BarrierRecord.MODE_OPEN)
	assert_array(b.roles).is_equal([&"lookout"])
	assert_bool(b.crew_may_unbar).is_true()


func test_paste_without_copy_does_nothing() -> void:
	_setup()
	var a: BarrierRecord = _door(2, 2)
	_model.select(a.id)
	assert_bool(_model.can_paste()).is_false()
	assert_bool(_model.paste_settings()).is_false()


func test_paste_skips_a_mode_the_tier_refuses() -> void:
	_setup()
	var a: BarrierRecord = _door(2, 2)
	var vault: BarrierRecord = _door(5, 2, &"vault")
	_model.select(a.id)
	_model.set_mode(BarrierRecord.MODE_SEALED)
	_model.copy_settings()
	_model.select(vault.id)
	_model.paste_settings()
	assert_str(vault.mode).is_equal(_catalog.default_mode(&"vault"))


func test_upgrade_pays_the_difference_and_keeps_the_mode() -> void:
	_setup(100)
	var door: BarrierRecord = _door(2, 2)
	var before: int = _wallet.funds
	_model.select(door.id)
	_model.set_mode(BarrierRecord.MODE_OPEN)
	assert_str(_model.upgrade_tier()).is_equal("vault")
	assert_int(_model.upgrade_cost()["coin"]).is_equal(60)
	assert_str(_model.upgrade_text()).contains("Vault door").contains("60")
	assert_bool(_model.upgrade()).is_true()
	assert_str(door.tier).is_equal("vault")
	assert_str(door.mode).is_equal(BarrierRecord.MODE_OPEN)
	assert_int(_wallet.funds).is_equal(before - 60)
	assert_str(_model.upgrade_tier()).is_equal("")


func test_upgrade_refused_when_unaffordable() -> void:
	_setup(100)
	var door: BarrierRecord = _door(2, 2)
	_wallet.spend(_wallet.funds - 10)
	_model.select(door.id)
	assert_bool(_model.can_upgrade()).is_false()
	assert_str(_model.upgrade_refused_text()).is_not_empty()
	assert_bool(_model.upgrade()).is_false()
	assert_str(door.tier).is_equal("secure")


func test_hp_bar_and_stats_line() -> void:
	_setup()
	var door: BarrierRecord = _door(2, 2)
	_model.select(door.id)
	assert_float(_model.hp_ratio()).is_equal(1.0)
	_reg.apply_damage(door.id, 15)
	assert_float(_model.hp_ratio()).is_equal(0.5)
	assert_str(_model.stats_text()).is_equal("Lock 40   Pick: yes   Noise 2")
	var wall: BarrierRecord = _reg.add(Vector2i(2, 5), Vector2i(3, 5), &"wall", &"brick_wall", true)
	_model.select(wall.id)
	assert_str(_model.stats_text()).is_equal("")


func test_set_zone_mode_only_touches_that_zones_doors_and_skips_walls() -> void:
	_setup()
	var zone_a: PlacedRoom = _rooms.add_room(&"bone_bunks", Rect2i(0, 0, 4, 4), 0)
	var zone_b: PlacedRoom = _rooms.add_room(&"fences_hoard", Rect2i(10, 0, 4, 4), 0)
	var in_a: BarrierRecord = _door(1, 1)
	var edge_a: BarrierRecord = _door(3, 2, &"normal") # cell 3 in A, cell 4 outside
	var in_b: BarrierRecord = _door(11, 1)
	var wall: BarrierRecord = _reg.add(Vector2i(1, 3), Vector2i(2, 3), &"wall", &"brick_wall", true)
	_model.select(in_a.id)
	var zones: Array[Dictionary] = _model.zones()
	assert_int(zones.size()).is_equal(1)
	assert_int(_model.set_zone_mode(zone_a.id, BarrierRecord.MODE_OPEN)).is_equal(2)
	assert_str(in_a.mode).is_equal(BarrierRecord.MODE_OPEN)
	assert_str(edge_a.mode).is_equal(BarrierRecord.MODE_OPEN)
	assert_str(in_b.mode).is_equal(_catalog.default_mode(&"secure"))
	assert_str(wall.mode).is_equal("")
	assert_int(_model.set_zone_mode(zone_b.id, BarrierRecord.MODE_AUTO)).is_equal(1)


func test_paste_to_zone() -> void:
	_setup()
	var zone: PlacedRoom = _rooms.add_room(&"bone_bunks", Rect2i(0, 0, 4, 4), 0)
	var source: BarrierRecord = _door(8, 8)
	var d1: BarrierRecord = _door(1, 1)
	var d2: BarrierRecord = _door(1, 2)
	_model.select(source.id)
	_model.set_mode(BarrierRecord.MODE_SEALED)
	_model.copy_settings()
	assert_int(_model.paste_zone(zone.id)).is_equal(2)
	assert_str(d1.mode).is_equal(BarrierRecord.MODE_SEALED)
	assert_str(d2.mode).is_equal(BarrierRecord.MODE_SEALED)


func test_door_feed_lines_for_barred_unbarred_and_broken() -> void:
	_setup()
	var feed := EventFeed.new(10)
	var ticks: Array[int] = [7]
	var door_feed := DoorFeed.new(_reg, CommandConfig.load_file(), feed, func() -> int: return ticks[0])
	assert_object(door_feed).is_not_null() # keep it alive: its signal hooks die with it
	var door: BarrierRecord = _door(2, 2)
	_control.set_mode(door.id, BarrierRecord.MODE_SEALED)
	assert_str(feed.recent(1)[0]["kind"]).is_equal("door_barred")
	door.crew_may_unbar = true
	_control.try_crew_unbar(door.id, &"runner")
	assert_str(feed.recent(1)[0]["text"]).is_equal("A door was unbarred")
	_reg.apply_damage(door.id, 1000)
	assert_str(feed.recent(1)[0]["text"]).is_equal("Door broken: repair queued")
	assert_int(feed.size()).is_equal(3)

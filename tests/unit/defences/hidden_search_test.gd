extends GdUnitTestSuite
## M45-S05d: Watch hidden-door search (60 percent per 8 s attempt) and the Found door's values.

const A := Vector2i(1, 1)
const B := Vector2i(2, 1)


func test_sixty_percent_over_a_thousand_seeded_tries() -> void:
	var cfg := IntruderConfig.new()
	var search := HiddenSearch.new(cfg, CombatRng.new(12345))
	var found: int = 0
	for _i: int in 1000:
		var attempt: Dictionary = search.begin(1)
		assert_str(String(search.step(attempt, cfg.search_seconds() - 0.5))).is_equal("working")
		if search.step(attempt, 0.5) == HiddenSearch.FOUND:
			found += 1
	assert_float(float(found) / 10.0).is_equal_approx(60.0, 4.0)


func test_search_defaults_come_from_config() -> void:
	var cfg := IntruderConfig.load_file()
	assert_float(cfg.search_seconds()).is_equal(8.0)
	assert_float(cfg.search_percent()).is_equal(60.0)
	assert_int(cfg.debug_spawn_count(&"F7")).is_equal(3)


func test_found_hidden_door_is_a_plain_door_with_lock_20_and_25_hp() -> void:
	var catalog := BarrierCatalog.load_file()
	var reg := BarrierRegistry.new(catalog)
	var res := BreachResolver.load_file(catalog)
	var rec: BarrierRecord = reg.add(A, B, &"door", &"hidden", true)
	assert_bool(bool(res.price(&"burglar", rec)["ok"])).is_false() # hidden: intruders see a wall
	reg.set_found(rec.id)
	assert_bool(rec.found).is_true()
	assert_int(rec.hp).is_equal(25)
	assert_int(int(catalog.def(&"door", &"hidden")["lock_rating"])).is_equal(20)
	var p: Dictionary = res.price(&"burglar", rec)
	assert_bool(bool(p["ok"])).is_true()
	assert_float(res.pick_chance(&"burglar", rec)).is_greater(0.0)

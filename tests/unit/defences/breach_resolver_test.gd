extends GdUnitTestSuite
## M45-S03b: BreachResolver against design/walls-and-doors.md 4.3.

const A := Vector2i(1, 1)
const B := Vector2i(2, 1)

var _catalog: BarrierCatalog
var _reg: BarrierRegistry
var _control: DoorControl
var _res: BreachResolver


func before_test() -> void:
	_catalog = BarrierCatalog.load_file()
	_reg = BarrierRegistry.new(_catalog)
	_control = DoorControl.new(_reg, _catalog)
	_res = BreachResolver.load_file(_catalog)


func _door(tier: StringName, mode: StringName) -> BarrierRecord:
	var rec: BarrierRecord = _reg.add(A, B, &"door", tier, true)
	_control.set_mode(rec.id, mode)
	return rec


func _wall(tier: StringName) -> BarrierRecord:
	return _reg.add(A, B, &"wall", tier, true)


func _check(rec: BarrierRecord, type_id: StringName, method: StringName, seconds: float, noise: int, chance: float = -1.0) -> void:
	var p: Dictionary = _res.price(type_id, rec)
	assert_bool(p["ok"]).is_true()
	assert_str(String(p["method"])).is_equal(String(method))
	assert_float(p["seconds"]).is_equal_approx(seconds, 0.1)
	assert_int(p["noise"]).is_equal(noise)
	if chance >= 0.0:
		assert_float(p["chance"]).is_equal_approx(chance, 0.5)


func _no(rec: BarrierRecord, type_id: StringName) -> void:
	assert_bool(_res.price(type_id, rec)["ok"]).is_false()
	assert_bool(is_inf(_res.route_cost(type_id, rec))).is_true()


func test_normal_door_locked() -> void:
	var rec: BarrierRecord = _door(&"normal", &"locked")
	_check(rec, &"burglar", &"pick", 3.3, 1, 90)
	_check(rec, &"spy", &"pick", 3.2, 1, 95)
	_check(rec, &"watchman", &"bash", 4.0, 6)


func test_secure_door_locked() -> void:
	var rec: BarrierRecord = _door(&"secure", &"locked")
	_check(rec, &"burglar", &"pick", 5.0, 2, 60)
	_check(rec, &"spy", &"pick", 4.6, 2, 65)
	_check(rec, &"watchman", &"bash", 10.0, 8)


func test_vault_door_locked() -> void:
	var rec: BarrierRecord = _door(&"vault", &"locked")
	_no(rec, &"burglar")
	_no(rec, &"spy")
	_check(rec, &"watchman", &"ram", 17.3, 16)
	assert_float(_res.bash_seconds(&"burglar", rec)).is_equal_approx(112.5, 0.1)


func test_double_door_leaf_locked() -> void:
	var rec: BarrierRecord = _reg.add_double(A, B, Vector2i(1, 2), Vector2i(2, 2), &"double", true)
	_control.set_mode(rec.id, &"locked")
	_check(rec, &"burglar", &"pick", 4.3, 1, 70)
	_check(rec, &"spy", &"pick", 4.0, 1, 75)
	_check(rec, &"watchman", &"bash", 6.7, 7)


func test_hidden_door_unfound_then_found() -> void:
	var rec: BarrierRecord = _door(&"hidden", &"locked")
	_no(rec, &"burglar")
	_no(rec, &"watchman")
	assert_str(String(_res.price(&"burglar", rec)["reason"])).is_equal("hidden")
	_reg.set_found(rec.id)
	_check(rec, &"burglar", &"pick", 3.8, 1, 80)
	_check(rec, &"spy", &"pick", 3.5, 1, 85)
	_check(rec, &"watchman", &"bash", 8.3, 6)


func test_sealed_rows() -> void:
	var normal: BarrierRecord = _door(&"normal", &"sealed")
	_check(normal, &"burglar", &"bash", 27.5, 6)
	_no(normal, &"spy") # no crew known: no bribe (S05e prices it)
	_check(normal, &"watchman", &"bash", 7.3, 6)
	_reg.remove(normal.id)
	var secure: BarrierRecord = _door(&"secure", &"sealed")
	_no(secure, &"burglar")
	_check(secure, &"watchman", &"bash", 13.3, 8)
	_reg.remove(secure.id)
	var dbl: BarrierRecord = _reg.add_double(A, B, Vector2i(1, 2), Vector2i(2, 2), &"double", true)
	_control.set_mode(dbl.id, &"sealed")
	_check(dbl, &"burglar", &"bash", 37.5, 7)
	_check(dbl, &"watchman", &"bash", 10.0, 7)


func test_wall_rows() -> void:
	var timber: BarrierRecord = _wall(&"timber_partition")
	_check(timber, &"burglar", &"bash", 18.8, 7)
	_no(timber, &"spy")
	_check(timber, &"watchman", &"bash", 5.0, 7)
	_reg.remove(timber.id)
	var brick: BarrierRecord = _wall(&"brick_wall")
	_no(brick, &"burglar")
	_check(brick, &"watchman", &"bash", 13.3, 9)
	_reg.remove(brick.id)
	var stone: BarrierRecord = _wall(&"reinforced_stone")
	_no(stone, &"burglar")
	_check(stone, &"watchman", &"ram", 18.5, 15)
	_reg.remove(stone.id)
	var vault: BarrierRecord = _wall(&"vault_wall")
	_no(vault, &"burglar")
	_no(vault, &"spy")
	_check(vault, &"watchman", &"ram", 37.3, 18)


func test_auto_rows_halve_the_lock() -> void:
	var rec: BarrierRecord = _door(&"normal", &"auto")
	_check(rec, &"burglar", &"pick", 3.2, 1, 95)
	_check(rec, &"spy", &"pick", 3.2, 1, 95)
	_reg.remove(rec.id)
	rec = _door(&"secure", &"auto")
	_check(rec, &"burglar", &"pick", 3.8, 2, 80)
	_check(rec, &"spy", &"pick", 3.5, 2, 85)
	_reg.remove(rec.id)
	rec = _reg.add_double(A, B, Vector2i(1, 2), Vector2i(2, 2), &"double", true)
	_control.set_mode(rec.id, &"auto")
	_check(rec, &"burglar", &"pick", 3.5, 1, 85)
	_check(rec, &"spy", &"pick", 3.3, 1, 90)
	_reg.remove(rec.id)
	rec = _door(&"hidden", &"auto")
	_reg.set_found(rec.id)
	_check(rec, &"burglar", &"pick", 3.3, 1, 90)
	_check(rec, &"spy", &"pick", 3.2, 1, 95)


func test_open_door_null_foundation_and_broken_are_free() -> void:
	assert_bool(_res.price(&"burglar", null)["free"]).is_true()
	var rec: BarrierRecord = _door(&"vault", &"open")
	assert_float(_res.route_cost(&"burglar", rec)).is_equal(0.0)
	_control.set_mode(rec.id, &"locked")
	assert_bool(is_inf(_res.route_cost(&"burglar", rec))).is_true()
	_reg.set_state(rec.id, BarrierRecord.STATE_BROKEN)
	assert_bool(_res.price(&"burglar", rec)["free"]).is_true()


func test_pick_chance_clamps_at_5_and_95() -> void:
	var rec: BarrierRecord = _door(&"normal", &"auto")
	assert_float(_res.pick_chance(&"spy", rec)).is_equal(95.0)
	var strong := BreachResolver.new(_catalog, {"types": {&"x": {"pick_skill": 400}}})
	assert_float(strong.pick_chance(&"x", rec)).is_equal(95.0)
	var weak := BreachResolver.new(_catalog, {"pick_skill_weight": 5.0, "types": {&"x": {"pick_skill": 1}}})
	var vault: BarrierRecord = _reg.add(Vector2i(1, 2), Vector2i(2, 2), &"door", &"secure", true)
	_control.set_mode(vault.id, &"locked")
	assert_float(weak.pick_chance(&"x", vault)).is_equal(5.0)


func test_pick_is_zero_for_sealed_vault_and_skill_zero() -> void:
	assert_float(_res.pick_chance(&"burglar", _door(&"normal", &"sealed"))).is_equal(0.0)
	assert_float(_res.pick_chance(&"watchman", _reg.add(Vector2i(1, 2), Vector2i(2, 2), &"door", &"normal", true))).is_equal(0.0)


func test_vault_door_pick_chance_zero() -> void:
	assert_float(_res.pick_chance(&"burglar", _door(&"vault", &"locked"))).is_equal(0.0)


func test_ram_needs_two_units_and_damage_stays() -> void:
	var rec: BarrierRecord = _door(&"vault", &"locked")
	assert_bool(is_inf(_res.ram_seconds(&"watchman", rec, 1))).is_true()
	assert_float(_res.ram_seconds(&"watchman", rec, 2)).is_equal_approx(17.25, 0.01)
	_reg.apply_damage(rec.id, 40)
	assert_float(_res.ram_seconds(&"watchman", rec, 2)).is_equal_approx(12.25, 0.01)


func test_give_up_limit_and_seal_bonus_hp() -> void:
	var rec: BarrierRecord = _door(&"normal", &"sealed")
	assert_float(_res.bash_seconds(&"burglar", rec)).is_equal_approx(27.5, 0.01) # (12 + 10) / 0.8
	var tight := BreachResolver.new(_catalog, {"types": {&"x": {"bash_power": 0.8, "give_up_breach_seconds": 20, "units": 1, "max_attackers": 1}}})
	assert_str(String(tight.price(&"x", rec)["reason"])).is_equal("over_limit")


func test_method_choice_uses_noise_weight() -> void:
	# Bash 0.6 s + 9 noise = 9.6; pick 3.33 s + 1.5 = 4.83: the quiet pick wins.
	var rec: BarrierRecord = _door(&"normal", &"locked")
	var t := BreachResolver.new(_catalog, {"attempt_seconds": 3.0, "types": {&"x": {"pick_skill": 40, "bash_power": 20.0, "max_attackers": 1, "units": 1, "give_up_breach_seconds": 50, "noise_weight": 1.5}}})
	assert_str(String(t.price(&"x", rec)["method"])).is_equal("pick")
	var loud := BreachResolver.new(_catalog, {"types": {&"x": {"pick_skill": 40, "bash_power": 20.0, "max_attackers": 1, "units": 1, "give_up_breach_seconds": 50, "noise_weight": 0}}})
	assert_str(String(loud.price(&"x", rec)["method"])).is_equal("bash")


func test_tailgate_window() -> void:
	assert_bool(_res.tailgate(BarrierRecord.MODE_AUTO, 5.0, 2.0)).is_true()
	assert_bool(_res.tailgate(BarrierRecord.MODE_AUTO, 6.0, 2.0)).is_false()
	assert_bool(_res.tailgate(BarrierRecord.MODE_LOCKED, 4.0, 2.0)).is_true()
	assert_bool(_res.tailgate(BarrierRecord.MODE_LOCKED, 5.0, 2.0)).is_false()

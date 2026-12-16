extends GdUnitTestSuite
## M4.5 batch 1: defences.json catalog, registry refunds, door control, passability.
## Spec: design/walls-and-doors.md sections 2, 3, 5, 6.

const A := Vector2i(1, 1)
const B := Vector2i(2, 1)

var _catalog: BarrierCatalog
var _wallet: Wallet
var _reg: BarrierRegistry
var _control: DoorControl
var _pass: BarrierPassability


func before_test() -> void:
	_catalog = BarrierCatalog.load_file()
	_wallet = Wallet.new(1000, 100)
	_reg = BarrierRegistry.new(_catalog, _wallet)
	_control = DoorControl.new(_reg, _catalog, 10)
	_pass = BarrierPassability.new(_reg, _catalog, _control)


func test_door_rows_match_the_spec() -> void:
	var rows: Dictionary = {
		&"normal": [12, 1, 4, 12, 1.0], &"secure": [30, 3, 8, 30, 0.8], &"vault": [90, 8, 16, 90, 0.5],
		&"double": [40, 4, 8, 20, 1.0], &"hidden": [40, 3, 6, 25, 0.7],
	}
	for tier: StringName in rows:
		var row: Array = rows[tier]
		assert_int(_catalog.cost_coin(&"door", tier)).is_equal(row[0])
		assert_int(_catalog.cost_supplies(&"door", tier)).is_equal(row[1])
		assert_int(int(_catalog.number(&"door", tier, "build_seconds"))).is_equal(row[2])
		assert_int(_catalog.hp(&"door", tier)).is_equal(row[3])
		assert_float(_catalog.crew_speed_mult(&"door", tier)).is_equal(row[4])
	assert_int(int(_catalog.number(&"door", &"secure", "lock_rating"))).is_equal(40)
	assert_int(_catalog.leaves(&"door", &"double")).is_equal(2)
	assert_int(int(_catalog.number(&"door", &"double", "lanes"))).is_equal(2)
	assert_bool(_catalog.allowed_modes(&"vault").has(&"sealed")).is_false()
	assert_bool(_catalog.allowed_modes(&"normal").has(&"sealed")).is_true()


func test_wall_rows_match_the_spec() -> void:
	var rows: Dictionary = {
		&"timber_partition": [4, 1, 2, 15], &"brick_wall": [10, 1, 4, 40],
		&"reinforced_stone": [25, 3, 8, 100], &"vault_wall": [60, 6, 14, 250],
	}
	for tier: StringName in rows:
		var row: Array = rows[tier]
		assert_int(_catalog.cost_coin(&"wall", tier)).is_equal(row[0])
		assert_int(_catalog.cost_supplies(&"wall", tier)).is_equal(row[1])
		assert_int(int(_catalog.number(&"wall", tier, "build_seconds"))).is_equal(row[2])
		assert_int(_catalog.hp(&"wall", tier)).is_equal(row[3])
	assert_float(_catalog.control("auto_close_seconds")).is_equal(2.0)
	assert_float(_catalog.seal_value("bonus_hp")).is_equal(10.0)


func test_missing_or_bad_data_falls_back_safely() -> void:
	var empty: BarrierCatalog = BarrierCatalog.from_json_text("not json")
	assert_bool(empty.has_tier(&"door", &"normal")).is_false()
	assert_float(empty.control("auto_close_seconds")).is_equal(2.0)
	assert_int(empty.cost_coin(&"door", &"nope")).is_equal(0)


func test_mode_defaults_per_tier() -> void:
	for tier: StringName in [&"normal", &"double", &"hidden"]:
		assert_that(_catalog.default_mode(tier)).is_equal(&"auto")
	for tier: StringName in [&"secure", &"vault"]:
		assert_that(_catalog.default_mode(tier)).is_equal(&"locked")
	assert_int(_catalog.default_roles(&"normal").size()).is_equal(5)
	assert_bool(_catalog.default_roles(&"normal").has(&"runner")).is_true()
	var rec: BarrierRecord = _reg.add(A, B, &"door", &"secure", true)
	assert_that(rec.mode).is_equal(&"locked")


func test_open_costs_nothing_and_auto_uses_crew_speed() -> void:
	var rec: BarrierRecord = _reg.add(A, B, &"door", &"secure", true)
	assert_float(_pass.pass_cost(&"runner", rec)).is_equal_approx(1.25, 0.001) # locked, 1/0.8
	_control.set_mode(rec.id, &"open")
	assert_float(_pass.pass_cost(&"runner", rec)).is_equal(1.0)
	_control.set_mode(rec.id, &"auto")
	assert_float(_pass.pass_cost(&"runner", rec)).is_equal_approx(1.25, 0.001)
	var vault: BarrierRecord = _reg.add(Vector2i(1, 2), Vector2i(2, 2), &"door", &"vault", true)
	assert_float(_pass.pass_cost(&"runner", vault)).is_equal_approx(2.0, 0.001)


func test_role_not_on_the_list_is_solid() -> void:
	var rec: BarrierRecord = _reg.add(A, B, &"door", &"normal", true)
	assert_bool(_control.crew_may_pass(rec, &"runner")).is_true()
	_control.set_roles(rec.id, [&"lookout"] as Array[StringName])
	assert_bool(_control.crew_may_pass(rec, &"runner")).is_false()
	assert_bool(is_inf(_pass.pass_cost(&"runner", rec))).is_true()
	assert_bool(_control.crew_may_pass(rec, &"lookout")).is_true()
	_control.set_mode(rec.id, &"locked")
	assert_bool(is_inf(_pass.pass_cost(&"runner", rec))).is_true()
	_control.set_mode(rec.id, &"open")
	assert_bool(_control.crew_may_pass(rec, &"runner")).is_true()


func test_sealed_is_solid_for_all_crew_and_unbar_flag_defaults_off() -> void:
	var rec: BarrierRecord = _reg.add(A, B, &"door", &"normal", true)
	assert_bool(_control.set_mode(rec.id, &"sealed")).is_true()
	assert_bool(is_inf(_pass.pass_cost(&"runner", rec))).is_true()
	assert_bool(rec.crew_may_unbar).is_false()
	assert_bool(_control.try_crew_unbar(rec.id, &"runner")).is_false()
	_control.set_crew_may_unbar(rec.id, true)
	assert_bool(_control.try_crew_unbar(rec.id, &"runner")).is_true()
	assert_that(rec.mode).is_equal(&"auto")


func test_vault_cannot_be_sealed() -> void:
	var rec: BarrierRecord = _reg.add(A, B, &"door", &"vault", true)
	assert_bool(_control.set_mode(rec.id, &"sealed")).is_false()
	assert_that(rec.mode).is_equal(&"locked")


func test_foundation_blocks_nobody_and_walls_are_solid() -> void:
	var wall: BarrierRecord = _reg.add(A, B, &"wall", &"brick_wall")
	assert_that(wall.state).is_equal(&"foundation")
	assert_float(_pass.pass_cost(&"runner", wall)).is_equal(1.0)
	_reg.finish_build(wall.id)
	assert_that(wall.state).is_equal(&"closed")
	assert_bool(is_inf(_pass.pass_cost(&"runner", wall))).is_true()
	assert_bool(is_inf(_pass.pass_cost(&"fixer", wall))).is_true()


func test_rubble_and_broken_door_pass_everyone() -> void:
	var wall: BarrierRecord = _reg.add(A, B, &"wall", &"timber_partition", true)
	_reg.apply_damage(wall.id, 15)
	assert_that(wall.state).is_equal(&"rubble")
	assert_float(_pass.pass_cost(&"runner", wall)).is_equal_approx(2.0, 0.001)
	var door: BarrierRecord = _reg.add(Vector2i(1, 2), Vector2i(2, 2), &"door", &"secure", true)
	_control.set_roles(door.id, [] as Array[StringName])
	_reg.apply_damage(door.id, 30)
	assert_that(door.state).is_equal(&"broken")
	assert_float(_pass.pass_cost(&"runner", door)).is_equal(1.0)
	assert_bool(_control.set_mode(door.id, &"open")).is_false()


func test_removal_refunds_100_unbuilt_and_50_built() -> void:
	var before: int = _wallet.funds
	var unbuilt: BarrierRecord = _reg.add(A, B, &"door", &"normal")
	assert_int(_wallet.funds).is_equal(before - 12)
	var refund: Dictionary = _reg.remove(unbuilt.id)
	assert_int(refund["coin"]).is_equal(12)
	assert_int(_wallet.funds).is_equal(before)
	var built: BarrierRecord = _reg.add(A, B, &"door", &"normal", true)
	refund = _reg.remove(built.id)
	assert_int(refund["coin"]).is_equal(6)
	assert_int(_wallet.funds).is_equal(before - 6)
	assert_int(_reg.count()).is_equal(0)


func test_upgrade_pays_the_difference_and_keeps_mode_and_roles() -> void:
	var door: BarrierRecord = _reg.add(A, B, &"door", &"normal", true)
	_control.set_mode(door.id, &"open")
	_control.set_roles(door.id, [&"runner"] as Array[StringName])
	var funds: int = _wallet.funds
	var sup: int = _wallet.supplies
	var up: BarrierRecord = _reg.change(door.id, &"door", &"secure")
	assert_that(up).is_same(door)
	assert_int(_wallet.funds).is_equal(funds - 18)
	assert_int(_wallet.supplies).is_equal(sup - 2)
	assert_that(up.tier).is_equal(&"secure")
	assert_that(up.mode).is_equal(&"open")
	assert_int(up.roles.size()).is_equal(1)


func test_replace_pays_full_and_refunds_the_old_piece() -> void:
	var built: BarrierRecord = _reg.add(A, B, &"wall", &"brick_wall", true)
	var funds: int = _wallet.funds
	var door: BarrierRecord = _reg.change(built.id, &"door", &"normal")
	assert_that(door.kind).is_equal(&"door")
	assert_that(door.state).is_equal(&"foundation")
	assert_int(_wallet.funds).is_equal(funds - 12 + 5) # pay 12, refund 50% of 10
	var unbuilt: BarrierRecord = _reg.add(Vector2i(1, 2), Vector2i(2, 2), &"wall", &"brick_wall")
	funds = _wallet.funds
	_reg.change(unbuilt.id, &"wall", &"timber_partition") # cheaper tier: full price, 100% refund
	assert_int(_wallet.funds).is_equal(funds - 4 + 10)
	assert_object(_reg.at_edge(Vector2i(2, 2), Vector2i(1, 2))).is_not_null()


func test_unaffordable_add_is_refused_without_charge() -> void:
	var poor := Wallet.new(5, 0)
	var reg := BarrierRegistry.new(_catalog, poor)
	assert_object(reg.add(A, B, &"door", &"normal")).is_null()
	assert_int(poor.funds).is_equal(5)
	assert_object(reg.add(A, Vector2i(5, 5), &"wall", &"timber_partition")).is_null() # not neighbours


func test_double_door_leaves_have_independent_hp_and_share_controls() -> void:
	var first: BarrierRecord = _reg.add_double(Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2), Vector2i(2, 2), &"double", true)
	assert_object(first).is_not_null()
	var second: BarrierRecord = _reg.at_edge(Vector2i(1, 2), Vector2i(2, 2))
	assert_int(first.hp).is_equal(20)
	assert_int(second.hp).is_equal(20)
	assert_int(second.leaf).is_equal(1)
	_reg.apply_damage(first.id, 5)
	assert_int(first.hp).is_equal(15)
	assert_int(second.hp).is_equal(20)
	assert_bool(_control.set_mode(first.id, &"locked")).is_true()
	assert_that(second.mode).is_equal(&"locked")
	_reg.apply_damage(first.id, 100)
	assert_that(first.state).is_equal(&"broken")
	assert_that(second.state).is_equal(&"closed")
	assert_bool(_control.set_mode(second.id, &"sealed")).is_false() # repair first
	assert_object(_reg.add_double(Vector2i(1, 4), Vector2i(2, 4), Vector2i(1, 6), Vector2i(2, 6))).is_null()


func test_auto_door_opens_for_crew_then_closes_after_the_window() -> void:
	var door: BarrierRecord = _reg.add(A, B, &"door", &"normal", true)
	assert_bool(_control.notify_passage(door.id, &"runner")).is_true()
	assert_that(door.state).is_equal(&"open")
	_control.advance_ticks(19)
	assert_that(door.state).is_equal(&"open")
	_control.advance_ticks(1)
	assert_that(door.state).is_equal(&"closed")
	_control.set_roles(door.id, [] as Array[StringName])
	assert_bool(_control.notify_passage(door.id, &"runner")).is_false()
	assert_that(door.state).is_equal(&"closed")
	_control.set_roles(door.id, [&"runner"] as Array[StringName])
	_control.set_mode(door.id, &"open")
	_control.advance_ticks(100)
	assert_that(door.state).is_equal(&"open") # stay open never closes

extends GdUnitTestSuite
## M45-S05e: bribe pricing and execution against design/walls-and-doors.md 4.3.

const A := Vector2i(1, 1)
const B := Vector2i(2, 1)

var _catalog: BarrierCatalog
var _reg: BarrierRegistry
var _control: DoorControl
var _res: BreachResolver
var _crew: Array = []


class FixedRng:
	extends CombatRng
	var result: bool = true
	var rolls: Array[float] = []

	func percent_roll(percent: float) -> bool:
		rolls.append(percent)
		return result


func before_test() -> void:
	_catalog = BarrierCatalog.load_file()
	_reg = BarrierRegistry.new(_catalog)
	_control = DoorControl.new(_reg, _catalog)
	_res = BreachResolver.load_file(_catalog)
	_crew = []
	_res.crew_source = func() -> Array: return _crew


func _door(tier: StringName, mode: StringName = &"sealed") -> BarrierRecord:
	var rec: BarrierRecord
	if tier == &"double":
		rec = _reg.add_double(A, B, A + Vector2i(0, 1), B + Vector2i(0, 1), &"double", true)
	else:
		rec = _reg.add(A, B, &"door", tier, true)
	_control.set_mode(rec.id, mode)
	return rec


func _member(cell: Vector2i) -> StaffMember:
	var m := StaffMember.new()
	m.id = _crew.size() + 1
	m.cell = cell
	_crew.append(m)
	return m


func _chance(tier: StringName, mode: StringName = &"sealed", type_id: StringName = &"spy") -> float:
	var rec: BarrierRecord = _door(tier, mode)
	var c: float = _res.bribe_chance(type_id, rec)
	before_test()
	return c


func test_chance_by_tier_and_only_sealed() -> void:
	assert_float(_chance(&"normal")).is_equal(30.0)
	assert_float(_chance(&"secure")).is_equal(20.0)
	assert_float(_chance(&"double")).is_equal(20.0)
	assert_float(_chance(&"vault")).is_equal(0.0)
	assert_float(_chance(&"normal", &"locked")).is_equal(0.0)
	assert_float(_chance(&"normal", &"sealed", &"burglar")).is_equal(0.0)


func test_priced_only_with_crew_within_six_on_far_side() -> void:
	var rec: BarrierRecord = _door(&"normal")
	assert_bool(_res.price(&"spy", rec, -1, A)["ok"]).is_false() # no crew
	_member(Vector2i(9, 1)) # 7 away
	assert_bool(_res.price(&"spy", rec, -1, A)["ok"]).is_false()
	_member(Vector2i(0, 1)) # near, but on the spy's own side
	assert_bool(_res.price(&"spy", rec, -1, A)["ok"]).is_false()
	_member(Vector2i(8, 1)) # 6 cells beyond the far cell
	var p: Dictionary = _res.price(&"spy", rec, -1, A)
	assert_bool(p["ok"]).is_true()
	assert_str(p["method"]).is_equal("bribe")
	assert_float(p["seconds"]).is_equal_approx(4.0 / 0.3, 0.01)
	assert_int(p["noise"]).is_equal(0)
	assert_bool(_res.price(&"burglar", rec, -1, A)["ok"]).is_true() # bash still prices for the burglar
	assert_str(_res.price(&"burglar", rec, -1, A)["method"]).is_equal("bash")


func test_two_tries_of_four_seconds_then_failure() -> void:
	var rec: BarrierRecord = _door(&"normal")
	_member(Vector2i(4, 1))
	var rng := FixedRng.new()
	rng.result = false
	var runner := BreachRunner.new(_res, _reg, rng)
	runner.bind_doors(_control)
	var failed: Array = []
	runner.bribe_failed.connect(func(id: int, _c: Vector2i) -> void: failed.append(id))
	var att: Dictionary = runner.begin(&"spy", rec, -1, A)
	assert_str(att["method"]).is_equal("bribe")
	for i: int in 39:
		assert_str(runner.step(att, 0.1)).is_equal("working")
	assert_int(rng.rolls.size()).is_equal(0) # nothing rolled before 4 s
	assert_str(runner.step(att, 0.1)).is_equal("working") # first try rolls at 4 s
	assert_int(rng.rolls.size()).is_equal(1)
	for i: int in 39:
		assert_str(runner.step(att, 0.1)).is_equal("working")
	assert_str(runner.step(att, 0.1)).is_equal("failed")
	assert_int(rng.rolls.size()).is_equal(2)
	assert_array(failed).is_equal([rec.id])
	assert_str(rec.mode).is_equal("sealed")


func test_success_unseals_silently_with_bribe_source() -> void:
	var rec: BarrierRecord = _door(&"normal")
	var m: StaffMember = _member(Vector2i(4, 1))
	var rng := FixedRng.new()
	var runner := BreachRunner.new(_res, _reg, rng)
	runner.bind_doors(_control)
	var sources: Array = []
	_reg.door_mode_changed.connect(func(_i: int, _o: StringName, _n: StringName, src: StringName) -> void: sources.append(src))
	var opened: Array = []
	_reg.door_opened.connect(func(_i: int, src: StringName) -> void: opened.append(src))
	var got: Array = []
	runner.bribed.connect(func(_id: int, crew: Object) -> void: got.append(crew))
	var att: Dictionary = runner.begin(&"spy", rec, -1, A)
	var result: StringName = &"working"
	for i: int in 41:
		result = runner.step(att, 0.1)
		if result != &"working":
			break
	assert_str(result).is_equal("done")
	assert_str(rec.mode).is_not_equal("sealed")
	assert_array(sources).is_equal([&"bribe"])
	assert_array(opened).is_empty()
	assert_array(got).is_equal([m])

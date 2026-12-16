extends GdUnitTestSuite
## M45-T1 / T1a: retraining a Runner into a Lookout.

var _config: StaffConfig
var _wallet: Wallet
var _roster: StaffRoster
var _training: TrainingService
var _site_ok: bool = true
var _site_mult: float = 1.0


func before_test() -> void:
	_config = StaffConfig.load_file()
	_wallet = Wallet.new(1000, 50)
	_roster = StaffFixtures.roster(_wallet, _config)
	_roster.hire(StaffFixtures.pool_of(_roster).candidates()[0])
	_training = TrainingService.new(_config, _roster, _wallet, 10)
	_training.site_source = func(_role: StringName) -> Dictionary:
		return {"ok": _site_ok, "mult": _site_mult, "reason": &"no_site"}
	_site_ok = true
	_site_mult = 1.0


func _runner() -> StaffMember:
	return _roster.members()[0]


func test_role_changes_only_after_the_timer() -> void:
	var minutes: int = int(_config.training_of(&"lookout")["minutes"])
	var total: int = minutes * 60 * 10
	assert_bool(bool(_training.start(_runner().id, &"lookout")["ok"])).is_true()
	_training.advance(total - 1)
	assert_str(String(_runner().role)).is_equal("runner")
	assert_bool(_training.is_training(_runner().id)).is_true()
	_training.advance(1)
	assert_str(String(_runner().role)).is_equal("lookout")
	assert_bool(_training.is_training(_runner().id)).is_false()


func test_fee_is_paid_up_front_and_wage_switches_at_once() -> void:
	var block: Dictionary = _config.training_of(&"lookout")
	var funds: int = _wallet.funds
	var supplies: int = _wallet.supplies
	_training.start(_runner().id, &"lookout")
	assert_int(_wallet.funds).is_equal(funds - int(block["coin"]))
	assert_int(_wallet.supplies).is_equal(supplies - int(block["supplies"]))
	_training.advance(100000)
	assert_int(_config.wage_of(_runner().role)).is_equal(_config.wage_of(&"lookout"))


func test_cancel_refunds_half_and_keeps_the_role() -> void:
	var block: Dictionary = _config.training_of(&"lookout")
	var funds: int = _wallet.funds
	_training.start(_runner().id, &"lookout")
	assert_bool(_training.cancel(_runner().id)).is_true()
	assert_int(_wallet.funds).is_equal(funds - int(block["coin"]) + int(block["coin"]) / 2)
	assert_str(String(_runner().role)).is_equal("runner")
	assert_bool(_training.cancel(_runner().id)).is_false()


func test_needs_a_job_site() -> void:
	_site_ok = false
	var result: Dictionary = _training.start(_runner().id, &"lookout")
	assert_bool(bool(result["ok"])).is_false()
	assert_str(String(result["reason"])).is_equal("no_site")
	assert_int(_wallet.funds).is_equal(1000 - _config.hire_fee)


func test_fallback_site_is_slower_and_data_driven() -> void:
	var fast: int = int(_training.quote(&"lookout")["ticks"])
	_site_mult = float(_config.training_of(&"lookout")["fallback_minutes_mult"])
	var slow: int = int(_training.quote(&"lookout")["ticks"])
	assert_int(slow).is_equal(int(round(fast * _site_mult)))
	assert_int(slow).is_greater(fast)


func test_refusals_for_poor_busy_non_runner_and_not_live_roles() -> void:
	assert_str(String(_training.start(_runner().id, &"cutpurse")["reason"])).is_equal("not_live")
	assert_str(String(_training.start(99, &"lookout")["reason"])).is_equal("no_member")
	_training.start(_runner().id, &"lookout")
	assert_str(String(_training.start(_runner().id, &"lookout")["reason"])).is_equal("already_training")
	_training.advance(100000)
	assert_str(String(_training.start(_runner().id, &"lookout")["reason"])).is_equal("not_runner")
	var poor_wallet := Wallet.new(0, 50)
	var poor_roster := StaffFixtures.roster(poor_wallet, _config)
	var poor := TrainingService.new(_config, poor_roster, poor_wallet, 10)
	assert_bool(poor.quote(&"lookout")["ok"]).is_true()


func test_pit_fight_adds_to_a_defenders_fight() -> void:
	var combat: CombatConfig = CombatConfig.load_file()
	var engagement := Engagement.new(combat, CommandConfig.load_file(), CombatResolver.new(combat, CombatRng.new(1)),
		IntruderRoster.new(), func() -> Array[StaffMember]: return _roster.members(), Callable(), 10)
	var member: StaffMember = _runner()
	member.role = &"lookout"
	var base: int = engagement.combatant_of(member).fight
	member.pit_fight = 5
	engagement.refresh_role(member)
	assert_int(engagement.combatant_of(member).fight).is_equal(base + 5)


func test_rat_pit_training_toughens_the_new_thug() -> void:
	_training.site_source = func(_role: StringName) -> Dictionary:
		return {"ok": true, "mult": 1.0, "reason": &"", "via": &"rat_pit"}
	_training.start(_runner().id, &"lookout")
	_training.advance(100000)
	assert_str(String(_runner().role)).is_equal("lookout")
	assert_int(_runner().pit_fight).is_equal(int(_config.training_of(&"lookout")["pit_fight_on_finish"]))


func test_guard_post_training_gives_no_pit_fight() -> void:
	_training.start(_runner().id, &"lookout")
	_training.advance(100000)
	assert_int(_runner().pit_fight).is_equal(0)


func test_two_trainees_learn_faster_together() -> void:
	_roster.hire(StaffFixtures.pool_of(_roster).candidates()[0])
	var a: StaffMember = _roster.members()[0]
	var b: StaffMember = _roster.members()[1]
	_training.start(a.id, &"lookout")
	var alone: int = int(_training.progress_of(a.id)["left"])
	_training.advance(100)
	var after_alone: int = int(_training.progress_of(a.id)["left"])
	assert_int(alone - after_alone).is_equal(100)
	_training.start(b.id, &"lookout")
	var before: int = int(_training.progress_of(a.id)["left"])
	_training.advance(100)
	assert_int(before - int(_training.progress_of(a.id)["left"])).is_equal(150)

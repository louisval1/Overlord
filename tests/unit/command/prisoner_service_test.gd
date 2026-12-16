extends GdUnitTestSuite
## M45-S11: PrisonerService options and decisions, suspicion log, witness hook.

var _f: CaptureFixture
var _wallet: Wallet
var _svc: PrisonerService
var _decided: Array = []


func before_test() -> void:
	_start(HoldingConfig.load_file())


func _start(config: HoldingConfig) -> void:
	_f = CaptureFixture.new(config)
	_wallet = Wallet.new(0)
	_svc = PrisonerService.new(_f.holding, _f.ctl, _wallet, config, _f.world.command,
		func() -> Array[StaffMember]: return _f.world.roster.members())
	_decided = []
	_svc.prisoner_decided.connect(func(id: int, option: StringName) -> void: _decided.append([id, option]))


func _option(id: int, option_id: StringName) -> Dictionary:
	for o: Dictionary in _svc.options_for(id):
		if o["id"] == option_id:
			return o
	return {}


func test_ransom_pays_by_type_and_removes_captive_and_intruder() -> void:
	var b: Captive = _f.captive(&"burglar", Vector2i(12, 3))
	var s: Captive = _f.captive(&"spy", Vector2i(13, 3))
	var res: Dictionary = _svc.decide(b.intruder_id, &"ransom")
	assert_bool(res["ok"]).is_true()
	assert_int(_wallet.funds).is_equal(60)
	assert_object(_f.holding.captive(b.intruder_id)).is_null()
	assert_bool(_f.ctl.roster.has(b.intruder_id)).is_false()
	assert_bool(_svc.decide(s.intruder_id, &"ransom")["ok"]).is_true()
	assert_int(_wallet.funds).is_equal(180)
	assert_array(_decided).has_size(2)


func test_no_ransom_for_watch_types_with_reason() -> void:
	var w: Captive = _f.captive(&"watchman", Vector2i(12, 3))
	var opt: Dictionary = _option(w.intruder_id, &"ransom")
	assert_bool(opt["enabled"]).is_false()
	assert_str(opt["reason"]).is_not_empty()
	var res: Dictionary = _svc.decide(w.intruder_id, &"ransom")
	assert_bool(res["ok"]).is_false()
	assert_int(_wallet.funds).is_equal(0)
	assert_object(_f.holding.captive(w.intruder_id)).is_not_null()


func test_recruit_is_disabled_until_later() -> void:
	var b: Captive = _f.captive(&"burglar", Vector2i(12, 3))
	var opt: Dictionary = _option(b.intruder_id, &"recruit")
	assert_bool(opt["enabled"]).is_false()
	assert_str(opt["reason"]).is_equal("Recruiting arrives later")
	assert_bool(_svc.decide(b.intruder_id, &"recruit")["ok"]).is_false()
	assert_int(_svc.options_for(b.intruder_id).size()).is_equal(3)


func test_release_walks_the_captive_out_without_payoff() -> void:
	var b: Captive = _f.captive(&"burglar", Vector2i(12, 3))
	var res: Dictionary = _svc.decide(b.intruder_id, &"release")
	assert_bool(res["ok"]).is_true()
	assert_int(_wallet.funds).is_equal(0)
	assert_object(_f.holding.captive(b.intruder_id)).is_null()
	assert_str(String(_f.ctl.mode_of(b.intruder_id))).is_equal("leaving")
	var left: Array = []
	_f.ctl.intruder_left.connect(func(id: int, reason: StringName) -> void: left.append([id, reason]))
	_f.run(600)
	assert_bool(_f.ctl.roster.has(b.intruder_id)).is_false()
	assert_array(left).has_size(1)


func test_one_decision_per_captive() -> void:
	var b: Captive = _f.captive(&"burglar", Vector2i(12, 3))
	assert_bool(_svc.decide(b.intruder_id, &"release")["ok"]).is_true()
	assert_bool(_svc.decide(b.intruder_id, &"ransom")["ok"]).is_false()
	assert_int(_wallet.funds).is_equal(0)
	assert_array(_decided).has_size(1)


func test_log_entries_match_command_deltas() -> void:
	var b: Captive = _f.captive(&"burglar", Vector2i(12, 3))
	var w: Captive = _f.captive(&"watchman", Vector2i(13, 3))
	_svc.decide(b.intruder_id, &"ransom")
	_svc.decide(w.intruder_id, &"release")
	var entries: Array[Dictionary] = _svc.suspicion_log.entries()
	assert_int(entries.size()).is_equal(2)
	assert_int(entries[0]["amount"]).is_equal(_f.world.command.suspicion_delta(&"ransom"))
	assert_int(entries[1]["amount"]).is_equal(_f.world.command.suspicion_delta(&"release_watchman"))


func test_suspicion_log_is_capped() -> void:
	_start(HoldingConfig.from_json_text("{\"suspicion_log_max\": 3}"))
	for i: int in 5:
		var c: Captive = _f.captive(&"burglar", Vector2i(11 + (i % 4), 3))
		_svc.decide(c.intruder_id, &"ransom")
	assert_int(_svc.suspicion_log.size()).is_equal(3)


func test_witness_hook_costs_nearby_runners_and_lookouts_loyalty() -> void:
	var near: StaffMember = _f.lookout(Vector2i(3, 1))
	var far: StaffMember = _f.lookout(Vector2i(16, 1))
	var before: int = near.loyalty
	assert_int(_svc.witness_kill(Vector2i(5, 1))).is_equal(1)
	assert_int(near.loyalty).is_equal(before + _f.world.command.kill_witness_loyalty)
	assert_int(far.loyalty).is_equal(before)

extends GdUnitTestSuite
## M45-S08b + S11: a Lookout downs a burglar (seeded), binds it, carries it to a
## built Holding Cells cot slot and goes back to its job; Ransom then pays Coin.
## Runs on the CommandWorld fixture with a real HoldingService and CaptureFlow.


func test_lookout_downs_binds_carries_to_cot_returns_to_job_then_ransom() -> void:
	var f := CaptureFixture.new()
	f.put(&"cot", 12, 2)
	var m: StaffMember = f.lookout(Vector2i(2, 2))
	var jobs: Array[Job] = f.world.designate([Vector2i(9, 4)])
	f.run_until(func() -> bool: return m.job_id == jobs[0].id, 600)
	var job_id: int = m.job_id
	var it: Intruder = f.intruder(Vector2i(5, 2))
	f.ctl.set_mode(it.id, IntruderController.EXPLORING)
	f.ctl.set_mode(it.id, IntruderController.AT_GOAL) # stands its ground for the fight
	it.goal_left = 1.0e9
	var downed: Array[int] = []
	f.eng.intruder_downed.connect(func(id: int, _s: StringName) -> void: downed.append(id))
	f.run_until(func() -> bool: return not downed.is_empty(), 1500)
	assert_array(downed).contains([it.id])
	assert_int(f.flow.carrier_of(it.id)).is_equal(m.id)
	f.run_until(func() -> bool: return it.mode == IntruderController.CAPTIVE, 3000)
	var c: Captive = f.holding.captive(it.id)
	assert_object(c).is_not_null()
	assert_vector(c.slot_cell).is_equal(Vector2i(12, 2))
	f.run_until(func() -> bool: return not f.world.runner.is_ordered(m.id), 300)
	assert_bool(f.world.runner.is_ordered(m.id)).is_false()
	if job_id != StaffMember.NO_JOB:
		assert_int(m.job_id).is_equal(job_id) # reclaimed its job
	var wallet := Wallet.new(0)
	var svc := PrisonerService.new(f.holding, f.ctl, wallet, HoldingConfig.load_file(), f.world.command)
	assert_bool(svc.decide(it.id, &"ransom")["ok"]).is_true()
	assert_int(wallet.funds).is_equal(HoldingConfig.load_file().ransom(&"burglar"))
	assert_bool(f.ctl.roster.has(it.id)).is_false()

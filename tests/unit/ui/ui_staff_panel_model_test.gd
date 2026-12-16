extends GdUnitTestSuite
## M3-S09: pure row building for the staff panel (no nodes).

const STAFF_JSON := """{
	"default_role": "runner",
	"roles": {"runner": {"display_name": "Runner", "wage": 4, "live": true}, "lookout": {"display_name": "Lookout", "wage": 6, "live": true}},
	"roster_cap": 1, "hire_fee": 100, "move_speed": 2.0, "candidate_count": 3,
	"skill_min": 1.0, "skill_max": 1.0, "rng_seed": 7, "names": ["A", "B", "C"],
	"texts": {"roster_full": "Full", "cannot_afford": "Poor", "no_such_candidate": "Gone", "no_candidates": "None"}
}"""
const TEXTS := {"candidate_line": "%s|%.2f|%d", "roster_line": "%s/%s", "state_idle": "Idle"}


func _setup(funds: int) -> Array:
	var config: StaffConfig = StaffConfig.from_json_text(STAFF_JSON)
	var wallet := Wallet.new(funds, 0)
	var pool := CandidatePool.new(config)
	return [config, wallet, pool, StaffRoster.new(config, wallet, pool, Vector2i.ZERO)]


func test_affordable_candidates_are_enabled_without_reason() -> void:
	var s: Array = _setup(500)
	var rows: Array[Dictionary] = StaffPanelModel.candidate_rows(s[2], s[3], s[0], TEXTS)
	assert_int(rows.size()).is_equal(3)
	assert_bool(rows[0]["enabled"]).is_true()
	assert_str(rows[0]["reason_text"]).is_empty()
	assert_str(rows[0]["label"]).is_equal("%s|1.00|100" % rows[0]["candidate"].name)


func test_unaffordable_rows_are_disabled_with_reason() -> void:
	var s: Array = _setup(50)
	var rows: Array[Dictionary] = StaffPanelModel.candidate_rows(s[2], s[3], s[0], TEXTS)
	assert_bool(rows[0]["enabled"]).is_false()
	assert_str(rows[0]["reason_text"]).is_equal("Poor")


func test_full_roster_disables_with_full_reason() -> void:
	var s: Array = _setup(500)
	s[3].hire(s[2].candidates()[0])
	var rows: Array[Dictionary] = StaffPanelModel.candidate_rows(s[2], s[3], s[0], TEXTS)
	assert_bool(rows[0]["enabled"]).is_false()
	assert_str(rows[0]["reason_text"]).is_equal("Full")


func test_job_rows_mark_the_active_level() -> void:
	var config: JobsConfig = JobsFixtures.config()
	var priorities := JobPriorities.new(config)
	priorities.set_level(&"dig", &"Low")
	var rows: Array[Dictionary] = StaffPanelModel.job_rows(config, priorities)
	assert_int(rows.size()).is_equal(config.type_ids().size())
	var dig: Dictionary = rows[0]
	assert_str(String(dig["type_id"])).is_equal("dig")
	var active: Array = dig["buttons"].filter(func(b: Dictionary) -> bool: return b["active"])
	assert_int(active.size()).is_equal(1)
	assert_str(String(active[0]["level"])).is_equal("Low")
	assert_str(String(dig["buttons"][0]["level"])).is_equal("High") # highest first


func test_roster_rows_show_name_and_state() -> void:
	var s: Array = _setup(500)
	s[3].hire(s[2].candidates()[0])
	var rows: Array[Dictionary] = StaffPanelModel.roster_rows(s[3], TEXTS)
	assert_int(rows.size()).is_equal(1)
	assert_str(rows[0]["text"]).is_equal("%s/Idle" % rows[0]["name"])


func test_roster_row_warns_below_loyalty_threshold() -> void:
	var world := StaffWorld.new("bbbbbbbb\nb.sssbbb\nbbbbbbbb\n", Vector2i(1, 1))
	var members: Array[StaffMember] = world.hire(2)
	members[0].loyalty = 39
	members[1].loyalty = 40
	var rows: Array[Dictionary] = StaffPanelModel.roster_rows(world.roster, {"roster_line": "%s %s", "roster_warning": "%s LOW %d"}, 40)
	assert_bool(rows[0]["warn"]).is_true()
	assert_str(rows[0]["text"]).contains("LOW 39")
	assert_bool(rows[1]["warn"]).is_false()


func test_rows_offer_role_choice_with_different_wages_default_first() -> void:
	var s: Array = _setup(500)
	(s[2] as CandidatePool).candidates()[0].roles = [&"runner", &"lookout"] # the model still handles several roles
	var rows: Array[Dictionary] = StaffPanelModel.candidate_rows(s[2], s[3], s[0], {"hire_as": "%s|%d"})
	var roles: Array = rows[0]["roles"]
	assert_int(roles.size()).is_equal(2)
	assert_str(String(roles[0]["role"])).is_equal("runner")
	assert_str(String(roles[1]["role"])).is_equal("lookout")
	assert_int(roles[0]["wage"]).is_equal(4)
	assert_int(roles[1]["wage"]).is_equal(6)
	assert_str(roles[1]["label"]).is_equal("Lookout|6")

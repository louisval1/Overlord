class_name StaffFixtures
extends RefCounted
## Shared fixtures for staff tests.

const STAFF_JSON := """{
	"default_role": "runner",
	"roles": {"runner": {"display_name": "Runner", "live": true}, "lookout": {"display_name": "Lookout", "live": false}},
	"roster_cap": 2, "hire_fee": 100, "move_speed": 2.0, "candidate_count": 3,
	"skill_min": 0.8, "skill_max": 1.2, "rng_seed": 42,
	"names": ["A", "B", "C", "D"],
	"texts": {"roster_full": "Full", "cannot_afford": "Poor", "no_such_candidate": "Gone", "no_candidates": "None today"}
}"""
const SPAWN := Vector2i(3, 4)


static func config() -> StaffConfig:
	return StaffConfig.from_json_text(STAFF_JSON)


static func roster(wallet: Wallet, cfg: StaffConfig = null) -> StaffRoster:
	var c: StaffConfig = cfg if cfg != null else config()
	return StaffRoster.new(c, wallet, CandidatePool.new(c), SPAWN)


static func pool_of(roster_: StaffRoster) -> CandidatePool:
	return roster_._pool

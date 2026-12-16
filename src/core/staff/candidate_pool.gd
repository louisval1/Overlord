class_name CandidatePool
extends RefCounted
## The candidates on offer (M3 spec 4.2). Slots are filled from a seeded RNG,
## so one seed always gives the same people. Hiring removes a candidate; the
## empty slot refills only when the day changes.

## Emitted after candidates were added or removed.
signal pool_changed

var _config: StaffConfig
var _rng := RandomNumberGenerator.new()
var _slots: Array[Candidate] = []
var _next_id: int = 1


## Creates the pool and fills every slot (day 1).
var _used_names: Dictionary = {} # names already given to a candidate

func _init(config: StaffConfig) -> void:
	_config = config
	_rng.seed = config.rng_seed
	_fill_empty_slots()


## Candidates currently on offer (a copy).
func candidates() -> Array[Candidate]:
	return _slots.duplicate()


## Roles on offer: every live role in staff.json (M45-S01b).
func offered_roles() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in _config.role_ids():
		if _config.is_live(id):
			out.append(id)
	return out


## A name nobody on offer or hired has used yet (names repeat only once all are used).
func _fresh_name() -> String:
	var unused: Array[String] = []
	for n: String in _config.names:
		if not _used_names.has(n):
			unused.append(n)
	if unused.is_empty():
		_used_names.clear()
		unused.assign(_config.names)
	var name: String = unused[_rng.randi() % unused.size()]
	_used_names[name] = true
	return name


## One role for a new candidate, weighted by staff.json roles.<id>.offer_weight
## (missing = 1; 0 = never offered). The default role if nothing is weighted.
func _roll_role() -> StringName:
	var live: Array[StringName] = offered_roles()
	var total: int = 0
	for id: StringName in live:
		total += _config.offer_weight(id)
	if total <= 0:
		return _config.default_role
	var pick: int = _rng.randi() % total
	for id: StringName in live:
		pick -= _config.offer_weight(id)
		if pick < 0:
			return id
	return _config.default_role


## Number of candidates on offer.
func count() -> int:
	return _slots.size()


## True if the candidate is on offer.
func has_candidate(candidate: Candidate) -> bool:
	return candidate != null and _slots.has(candidate)


## Removes a candidate from the pool. Returns false if it is not on offer.
func take(candidate: Candidate) -> bool:
	if not has_candidate(candidate):
		return false
	_slots.erase(candidate)
	pool_changed.emit()
	return true


## Fills empty slots with new rolls. Call when the day changes.
func refresh_on_day_change() -> void:
	if _slots.size() >= _config.candidate_count:
		return
	_fill_empty_slots()
	pool_changed.emit()


## Text shown when nobody is on offer.
func empty_text() -> String:
	return _config.text("no_candidates")


func _fill_empty_slots() -> void:
	while _slots.size() < _config.candidate_count:
		var candidate := Candidate.new()
		candidate.id = _next_id
		_next_id += 1
		candidate.name = _fresh_name()
		candidate.skill = snappedf(lerpf(_config.skill_min, _config.skill_max, _rng.randf()), 0.01)
		candidate.roles = [_roll_role()] # each candidate has one fixed role
		_slots.append(candidate)

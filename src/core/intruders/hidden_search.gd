class_name HiddenSearch
extends RefCounted
## Watch search for a hidden door (design/m45-intruders-and-command.md section 5,
## story M45-S05d). A patrol member stands next to a candidate hidden-door edge;
## every `search_seconds` one attempt rolls `p_found` percent on the injected rng.

const WORKING := &"working"
const FOUND := &"found"

var _seconds: float
var _percent: float
var _rng: CombatRng


func _init(config: IntruderConfig, rng: CombatRng) -> void:
	_seconds = maxf(config.search_seconds(), 0.01)
	_percent = config.search_percent()
	_rng = rng


## New attempt record for the hidden barrier `barrier_id`.
func begin(barrier_id: int) -> Dictionary:
	return {"barrier_id": barrier_id, "elapsed": 0.0, "attempts": 0}


## Advances by `dt`; returns FOUND when an attempt succeeded, else WORKING (failed attempts restart the timer).
func step(attempt: Dictionary, dt: float) -> StringName:
	attempt["elapsed"] = float(attempt["elapsed"]) + dt
	while float(attempt["elapsed"]) >= _seconds - 1e-6:
		attempt["elapsed"] = float(attempt["elapsed"]) - _seconds
		attempt["attempts"] = int(attempt["attempts"]) + 1
		if _rng.percent_roll(_percent):
			return FOUND
	return WORKING

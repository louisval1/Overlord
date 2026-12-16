class_name BreachRunner
extends RefCounted
## Breach execution (design/walls-and-doors.md 4.1 to 4.3, story M45-S03k).
## `begin` prices the barrier for the intruder type and returns an attempt
## record; `step` advances it by `dt` seconds: pick rolls once per attempt
## interval at the resolver's pick chance (a failed roll makes noise), bash
## and ram wear the barrier HP down live (a ram first winds up), and the
## barrier breaks through BarrierRegistry.apply_damage (door Broken, wall
## Rubble). Noise is announced through `noise` at the start and every
## NOISE_REPEAT_SECONDS while it continues. All dice come from the injected rng.

## Emitted with the barrier cell and the Manhattan radius a crew member can hear it from.
signal noise(cell: Vector2i, radius: int)

const WORKING := &"working"
## The way through is open (picked, broken or became free).
const DONE := &"done"
## The attempt cannot go on (barrier gone or no longer breachable by this method): replan.
const FAILED := &"failed"
const NOISE_REPEAT_SECONDS := 5.0

var _resolver: BreachResolver
var _registry: BarrierRegistry
var _rng: CombatRng


func _init(resolver: BreachResolver, registry: BarrierRegistry, rng: CombatRng) -> void:
	_resolver = resolver
	_registry = registry
	_rng = rng


## Starts an attempt on `rec`, or returns {} when the type cannot or will not breach it.
func begin(type_id: StringName, rec: BarrierRecord, units: int = -1) -> Dictionary:
	if rec == null:
		return {}
	var price: Dictionary = _resolver.price(type_id, rec, units)
	if not bool(price["ok"]) or bool(price["free"]):
		return {}
	var method: StringName = price["method"]
	var attempt: Dictionary = {"type_id": type_id, "barrier_id": rec.id, "method": method,
		"seconds": float(price["seconds"]), "chance": float(price["chance"]), "noise": int(price["noise"]),
		"elapsed": 0.0, "pick_timer": 0.0, "noise_timer": 0.0, "hp_start": rec.hp, "hp_dealt": 0,
		"windup": _resolver.ram_windup_seconds() if method == BreachResolver.METHOD_RAM else 0.0,
		"cell": rec.cell_a, "units": units}
	if method != BreachResolver.METHOD_PICK:
		noise.emit(rec.cell_a, int(price["noise"]))
	return attempt


## Advances an attempt; returns WORKING, DONE or FAILED.
func step(attempt: Dictionary, dt: float) -> StringName:
	var rec: BarrierRecord = _registry.get_record(int(attempt["barrier_id"]))
	if rec == null:
		return FAILED
	var type_id: StringName = attempt["type_id"]
	if rec.state == BarrierRecord.STATE_BROKEN or rec.state == BarrierRecord.STATE_RUBBLE \
			or _resolver.price(type_id, rec, int(attempt["units"]))["free"]:
		return DONE
	attempt["elapsed"] = float(attempt["elapsed"]) + dt
	if attempt["method"] == BreachResolver.METHOD_PICK:
		return _step_pick(attempt, rec, dt)
	return _step_force(attempt, rec, dt)


func _step_pick(attempt: Dictionary, rec: BarrierRecord, dt: float) -> StringName:
	var chance: float = _resolver.pick_chance(attempt["type_id"], rec)
	if chance <= 0.0:
		return FAILED
	attempt["pick_timer"] = float(attempt["pick_timer"]) + dt
	var interval: float = _resolver.attempt_seconds()
	while float(attempt["pick_timer"]) >= interval - 1e-6:
		attempt["pick_timer"] = float(attempt["pick_timer"]) - interval
		if _rng.percent_roll(chance):
			_registry.set_state(rec.id, BarrierRecord.STATE_OPEN)
			_registry.door_opened.emit(rec.id, &"intruder")
			return DONE
		noise.emit(rec.cell_a, _resolver.failed_pick_noise())
	return WORKING


func _step_force(attempt: Dictionary, rec: BarrierRecord, dt: float) -> StringName:
	var total: float = float(attempt["seconds"])
	var windup: float = float(attempt["windup"])
	attempt["noise_timer"] = float(attempt["noise_timer"]) + dt
	if float(attempt["noise_timer"]) >= NOISE_REPEAT_SECONDS - 1e-6:
		attempt["noise_timer"] = float(attempt["noise_timer"]) - NOISE_REPEAT_SECONDS
		noise.emit(rec.cell_a, int(attempt["noise"]))
	var work: float = clampf((float(attempt["elapsed"]) - windup) / maxf(total - windup, 0.001), 0.0, 1.0)
	var target: int = ceili(float(attempt["hp_start"]) * work - 1e-6)
	if float(attempt["elapsed"]) >= total - 1e-6:
		target = int(attempt["hp_start"])
	var delta: int = target - int(attempt["hp_dealt"])
	if delta > 0:
		attempt["hp_dealt"] = target
		_registry.apply_damage(rec.id, delta)
	if rec.state == BarrierRecord.STATE_BROKEN or rec.state == BarrierRecord.STATE_RUBBLE:
		return DONE
	return WORKING

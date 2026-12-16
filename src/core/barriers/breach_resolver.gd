class_name BreachResolver
extends RefCounted
## Pure breach pricing (design/walls-and-doors.md 4.1 to 4.3, story M45-S03b).
## For an intruder type and a barrier it prices pick, bash and ram and returns
## the cheapest method under the type's give-up limit. Numbers come from
## defences.json `breach`. Bribe pricing is added by S05e.

const METHOD_FREE := &"free"
const METHOD_PICK := &"pick"
const METHOD_BASH := &"bash"
const METHOD_RAM := &"ram"

var _catalog: BarrierCatalog
var _cfg: Dictionary = {}
var _types: Dictionary = {}


func _init(catalog: BarrierCatalog, breach_config: Dictionary = {}) -> void:
	_catalog = catalog
	_cfg = breach_config
	var types: Variant = breach_config.get("types", {})
	if types is Dictionary:
		for id: Variant in types:
			_types[StringName(String(id))] = types[id]


## Builds from the whole defences.json text. Never null.
static func from_json_text(text: String, catalog: BarrierCatalog) -> BreachResolver:
	var parsed: Variant = JSON.parse_string(text)
	var cfg: Dictionary = {}
	if parsed is Dictionary and (parsed as Dictionary).get("breach", null) is Dictionary:
		cfg = (parsed as Dictionary)["breach"]
	return BreachResolver.new(catalog, cfg)


## Loads defences.json (breach block).
static func load_file(catalog: BarrierCatalog, path: String = BarrierCatalog.PATH) -> BreachResolver:
	if not FileAccess.file_exists(path):
		push_error("BreachResolver: missing %s" % path)
		return BreachResolver.new(catalog)
	return from_json_text(FileAccess.get_file_as_string(path), catalog)


func has_type(type_id: StringName) -> bool:
	return _types.has(type_id)


func type_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in _types:
		out.append(id)
	return out


## Intruder walking speed in cells per second.
func intruder_speed() -> float:
	return maxf(0.01, float(_cfg.get("intruder_speed", 2.0)))


## Seconds between pick attempts (T_a).
func attempt_seconds() -> float:
	return maxf(0.1, float(_cfg.get("attempt_seconds", 3.0)))


## Noise radius of a failed pick attempt (spec 4.2: 2).
func failed_pick_noise() -> int:
	return int(_cfg.get("failed_pick_noise", 2))


## Seconds a ram spends winding up before its damage starts.
func ram_windup_seconds() -> float:
	return float(_cfg.get("ram_base_seconds", 6.0))


## Party size used when planning (units that can attack together).
func units_of(type_id: StringName) -> int:
	return int(_t(type_id, "units", 1.0))


## Share of the lock rating applied: Locked 1.0, Auto auto_lock_fraction.
func mode_fraction(rec: BarrierRecord) -> float:
	if rec != null and rec.mode == BarrierRecord.MODE_AUTO:
		return _catalog.control("auto_lock_fraction")
	return 1.0


## Pick chance in percent, 0 if this type cannot pick this barrier.
func pick_chance(type_id: StringName, rec: BarrierRecord) -> float:
	if rec == null or not rec.is_door() or rec.mode == BarrierRecord.MODE_SEALED:
		return 0.0
	var d: Dictionary = _catalog.def(rec.kind, rec.tier)
	var skill: float = _t(type_id, "pick_skill", 0.0)
	if not bool(d.get("pickable", false)) or skill <= 0.0:
		return 0.0
	var raw: float = 100.0 - float(d.get("lock_rating", 0.0)) * mode_fraction(rec) \
		+ (skill - float(_cfg.get("pick_skill_base", 40.0))) * float(_cfg.get("pick_skill_weight", 0.5))
	return clampf(raw, float(_cfg.get("pick_min", 5.0)), float(_cfg.get("pick_max", 95.0)))


## Seconds to bash through with `units` attackers (INF if impossible).
func bash_seconds(type_id: StringName, rec: BarrierRecord, units: int = -1) -> float:
	var power: float = _t(type_id, "bash_power", 0.0)
	var attackers: int = mini(_units(type_id, units), int(_t(type_id, "max_attackers", 1.0)))
	if rec == null or power <= 0.0 or attackers <= 0 or not _allows(rec, &"bash"):
		return INF
	return _effective_hp(rec) / (power * attackers)


## Seconds to ram through (INF if impossible or too few units).
func ram_seconds(type_id: StringName, rec: BarrierRecord, units: int = -1) -> float:
	var power: float = _t(type_id, "ram_power", 0.0)
	var count: int = _units(type_id, units)
	if rec == null or power <= 0.0 or count < int(_t(type_id, "ram_min_units", 99.0)) or not _allows(rec, &"ram"):
		return INF
	if _effective_hp(rec) < float(_cfg.get("ram_min_hp", 0.0)):
		return INF
	var attackers: int = mini(count, int(_t(type_id, "max_attackers", 1.0)))
	return float(_cfg.get("ram_base_seconds", 6.0)) + _effective_hp(rec) / (power * attackers)


## Prices crossing `rec`. Keys: ok (bool, false = cannot or gives up), free,
## method, seconds (expected time of the method), chance (percent, pick only),
## noise (radius), cost (seconds + noise_weight * noise), reason (&"" when ok;
## &"hidden", &"impossible" or &"over_limit"). A null or passable barrier is
## free. `units` -1 means the type's planning party size.
func price(type_id: StringName, rec: BarrierRecord, units: int = -1) -> Dictionary:
	var out: Dictionary = {"ok": true, "free": false, "method": METHOD_FREE, "seconds": 0.0,
		"chance": 100.0, "noise": 0, "cost": 0.0, "reason": &""}
	if _is_free(rec):
		out["free"] = true
		return out
	if rec.is_door() and not bool(_catalog.def(rec.kind, rec.tier).get("visible_to_intruders", true)) and not rec.found:
		return _blocked(out, &"hidden")
	var d: Dictionary = _catalog.def(rec.kind, rec.tier)
	var weight: float = _t(type_id, "noise_weight", 0.0)
	var limit: float = _t(type_id, "give_up_breach_seconds", 0.0)
	var options: Array[Dictionary] = []
	var chance: float = pick_chance(type_id, rec)
	if chance > 0.0:
		options.append({"method": METHOD_PICK, "seconds": float(_cfg.get("attempt_seconds", 3.0)) / (chance / 100.0),
			"chance": chance, "noise": int(d.get("noise_pick_radius", 0))})
	var bash: float = bash_seconds(type_id, rec, units)
	var bash_noise: int = int(d.get("noise_bash_radius", 0))
	if not is_inf(bash):
		options.append({"method": METHOD_BASH, "seconds": bash, "chance": 100.0, "noise": bash_noise})
	var ram: float = ram_seconds(type_id, rec, units)
	if not is_inf(ram):
		options.append({"method": METHOD_RAM, "seconds": ram, "chance": 100.0,
			"noise": bash_noise + int(_cfg.get("ram_noise_bonus", 4))})
	if options.is_empty():
		return _blocked(out, &"impossible")
	var best: Dictionary = {}
	var best_cost: float = INF
	for opt: Dictionary in options:
		if float(opt["seconds"]) > limit:
			continue
		var cost: float = float(opt["seconds"]) + weight * int(opt["noise"])
		if cost < best_cost:
			best_cost = cost
			best = opt
	if best.is_empty():
		return _blocked(out, &"over_limit")
	out["method"] = best["method"]
	out["seconds"] = best["seconds"]
	out["chance"] = best["chance"]
	out["noise"] = best["noise"]
	out["cost"] = best_cost
	return out


## Route cost of the barrier in seconds (method cost incl. noise); INF when the
## intruder cannot or will not breach it; 0 when free.
func route_cost(type_id: StringName, rec: BarrierRecord, units: int = -1) -> float:
	var p: Dictionary = price(type_id, rec, units)
	return float(p["cost"]) if bool(p["ok"]) else INF


## Spec 3.4: an intruder that saw the door open passes free if
## distance / speed <= open window + tailgate grace. `mode` is the door's mode.
func tailgate(mode: StringName, distance_cells: float, speed: float) -> bool:
	if speed <= 0.0 or mode == BarrierRecord.MODE_SEALED:
		return false
	var window: float = _catalog.control("locked_open_window_seconds") if mode == BarrierRecord.MODE_LOCKED else _catalog.control("auto_close_seconds")
	return distance_cells / speed <= window + _catalog.control("tailgate_grace_seconds")


func _is_free(rec: BarrierRecord) -> bool:
	if rec == null or rec.state == BarrierRecord.STATE_FOUNDATION or rec.state == BarrierRecord.STATE_RUBBLE:
		return true
	if rec.is_door():
		return rec.state == BarrierRecord.STATE_BROKEN or rec.mode == BarrierRecord.MODE_OPEN
	return false


func _effective_hp(rec: BarrierRecord) -> float:
	var hp: float = float(rec.hp)
	if rec.is_door() and rec.mode == BarrierRecord.MODE_SEALED:
		hp += _catalog.seal_value("bonus_hp")
	return hp


func _allows(rec: BarrierRecord, method: StringName) -> bool:
	if rec.is_door():
		return true
	var list: Variant = _catalog.def(rec.kind, rec.tier).get("breachable_by", [])
	return list is Array and (list as Array).has(String(method))


func _units(type_id: StringName, units: int) -> int:
	return units if units >= 0 else int(_t(type_id, "units", 1.0))


func _t(type_id: StringName, key: String, fallback: float) -> float:
	var block: Variant = _types.get(type_id, null)
	return float((block as Dictionary).get(key, fallback)) if block is Dictionary else fallback


func _blocked(out: Dictionary, reason: StringName) -> Dictionary:
	out["ok"] = false
	out["method"] = &""
	out["seconds"] = INF
	out["cost"] = INF
	out["reason"] = reason
	return out

class_name TrapCatalog
extends RefCounted
## Trap definitions from assets/data/traps.json (design/m45-intruders-and-command.md
## section 5, story M45-S04). A bad or missing file logs an error and yields the
## spec defaults, so callers never crash.

const PATH := "res://assets/data/traps.json"
const BELL := &"bell"
const NET := &"net"

const DEFAULTS: Dictionary = {
	"kinds": {
		"bell": {"cost_coin": 15, "cost_supplies": 1, "build_seconds": 3.0, "rearm_seconds": 10.0, "reveal_seconds": 30.0},
		"net": {"cost_coin": 40, "cost_supplies": 2, "build_seconds": 4.0, "netted_seconds": 8.0, "reset_seconds": 5.0},
	},
	"refunds": {"built": 0.5, "unbuilt": 1.0},
	"avoid_cost": 30.0,
}

var _kinds: Dictionary = {} # StringName -> Dictionary
var _refunds: Dictionary = {"built": 0.5, "unbuilt": 1.0}
var avoid_cost: float = 30.0


## Builds a catalog from JSON text. Never null; a bad file gives the defaults.
static func from_json_text(text: String) -> TrapCatalog:
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("TrapCatalog: JSON is not an object")
		return from_dict(DEFAULTS)
	return from_dict(parsed)


static func from_dict(data: Dictionary) -> TrapCatalog:
	var c := TrapCatalog.new()
	var kinds: Variant = data.get("kinds", {})
	if kinds is Dictionary:
		for id: Variant in kinds:
			if kinds[id] is Dictionary:
				c._kinds[StringName(String(id))] = kinds[id]
	if c._kinds.is_empty():
		for id: Variant in DEFAULTS["kinds"]:
			c._kinds[StringName(String(id))] = DEFAULTS["kinds"][id]
	var refunds: Variant = data.get("refunds", {})
	if refunds is Dictionary:
		for k: Variant in refunds:
			c._refunds[String(k)] = float(refunds[k])
	c.avoid_cost = maxf(float(data.get("avoid_cost", c.avoid_cost)), 0.0)
	return c


## Loads from a res:// path; a missing file gives the defaults.
static func load_file(path: String = PATH) -> TrapCatalog:
	if not FileAccess.file_exists(path):
		push_error("TrapCatalog: missing %s" % path)
		return from_dict(DEFAULTS)
	return from_json_text(FileAccess.get_file_as_string(path))


func has_kind(kind: StringName) -> bool:
	return _kinds.has(kind)


func kinds() -> Array[StringName]:
	var out: Array[StringName] = []
	for k: StringName in _kinds:
		out.append(k)
	return out


## Kinds the TRAP tool offers: `kinds` minus any whose data says `placeable: false`.
func placeable_kinds() -> Array[StringName]:
	var out: Array[StringName] = []
	for k: StringName in _kinds:
		if bool((_kinds[k] as Dictionary).get("placeable", true)):
			out.append(k)
	return out


## Numeric key of a kind (fallback when unknown or absent).
func number(kind: StringName, key: String, fallback: float = 0.0) -> float:
	var def: Dictionary = _kinds.get(kind, {})
	return float(def.get(key, fallback))


func cost_coin(kind: StringName) -> int:
	return int(number(kind, "cost_coin"))


func cost_supplies(kind: StringName) -> int:
	return int(number(kind, "cost_supplies"))


## Share of the cost returned on removal.
func refund_fraction(built: bool) -> float:
	return float(_refunds.get("built" if built else "unbuilt", 0.5 if built else 1.0))

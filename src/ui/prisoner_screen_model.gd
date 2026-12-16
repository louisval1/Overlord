class_name PrisonerScreenModel
extends RefCounted
## Data for the prisoner screen (design/m45-intruders-and-command.md section 8,
## story M45-S13b). Pure logic, no nodes: turns the held captives plus a
## PrisonerService (options_for / decide, duck-typed so tests can fake it) into rows
## of display data. The screen shows these rows and forwards button presses to decide().
## A row always carries the three options in OPTION_ORDER; one the service does not
## report is shown disabled.

const OPTION_ORDER: Array[StringName] = [&"ransom", &"recruit", &"release"]
const PORTRAIT_DIR := "res://assets/ui/prisoners/"
const HURT_FRACTION := 0.5

var _service: Object
var _captives: Callable
var _info_of: Callable
var _texts: Dictionary


## service: object with options_for(id) and decide(id, option). captives: () -> Array[Captive].
## info_of: (captive id) -> {grit, max_grit} (empty or invalid Callable = unknown Grit).
## texts: hud.json "texts".
func _init(service: Object, captives: Callable, info_of: Callable, texts: Dictionary) -> void:
	_service = service
	_captives = captives
	_info_of = info_of
	_texts = texts


## Portrait frame id for a captive: bound when tied in place (no slot), else by Grit.
static func frame_for(grit: int, max_grit: int, slotted: bool) -> StringName:
	if not slotted:
		return &"bound"
	if grit < 0:
		return &"healthy"
	if grit <= 0:
		return &"downed"
	if max_grit > 0 and float(grit) <= float(max_grit) * HURT_FRACTION:
		return &"hurt"
	return &"healthy"


## One row per held captive: {captive_id, type_id, type_name, grit_text, days_text,
## frame, frame_path, portrait_path, options}. options = Array of {id, label, enabled, reason}.
func rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not _captives.is_valid():
		return out
	for c: Captive in _captives.call():
		var grit: int = -1
		var max_grit: int = -1
		if _info_of.is_valid():
			var info: Dictionary = _info_of.call(c.intruder_id)
			grit = int(info.get("grit", -1))
			max_grit = int(info.get("max_grit", grit))
		var frame: StringName = frame_for(grit, max_grit, c.is_slotted())
		var grit_value: String = "--" if grit < 0 else "%d/%d" % [grit, max_grit]
		out.append({
			"captive_id": c.intruder_id,
			"type_id": c.type_id,
			"type_name": type_name(c.type_id),
			"grit_text": String(_texts.get("prisoner_grit", "Grit %s")) % grit_value,
			"days_text": String(_texts.get("prisoner_days", "%d days held")) % floori(c.days_held),
			"frame": frame,
			"frame_path": "%sframe_%s.png" % [PORTRAIT_DIR, frame],
			"portrait_path": "%sportrait_%s.png" % [PORTRAIT_DIR, c.type_id],
			"options": options(c.intruder_id),
		})
	return out


## Display name of an intruder type (hud.json prisoner_type_<id>, else the capitalised id).
func type_name(type_id: StringName) -> String:
	return String(_texts.get("prisoner_type_%s" % type_id, String(type_id).capitalize()))


## The three options of a captive in OPTION_ORDER: {id, label, enabled, reason}.
func options(captive_id: int) -> Array[Dictionary]:
	var reported: Dictionary = {}
	if is_instance_valid(_service):
		for o: Dictionary in _service.call("options_for", captive_id):
			reported[StringName(o.get("id", &""))] = o
	var out: Array[Dictionary] = []
	for id: StringName in OPTION_ORDER:
		var o: Dictionary = reported.get(id, {})
		var label: String = String(o.get("label", ""))
		out.append({
			"id": id,
			"label": label if label != "" else String(_texts.get("btn_%s" % id, String(id).capitalize())),
			"enabled": bool(o.get("enabled", false)),
			"reason": String(o.get("reason", "" if not o.is_empty() else _texts.get("prisoner_unavailable", "Unavailable"))),
		})
	return out


## Forwards a decision to the service: {ok, reason, text}.
func decide(captive_id: int, option_id: StringName) -> Dictionary:
	if not is_instance_valid(_service):
		return {"ok": false, "reason": "no_service", "text": ""}
	return _service.call("decide", captive_id, option_id)

class_name ResearchService
extends RefCounted
## Research (design/GDD.md section 10): 18 projects in three branches, one active at a time.
## Tinkers at a Survey Desk in the Cartographer's Crypt make Research Points (RP) through station
## shifts (StationService). Completing a project applies its live effects: unlock_room (a zone type
## becomes buildable) and modifier (a named bonus other systems read with modifier()).

const PATH := "res://assets/data/research.json"

## The running game's research, for systems that only read a bonus (lamp light, dig speed).
## Null in tests that do not set it, which means no bonus.
static var shared: ResearchService = null


## Bonus for `key` from the shared research, 0.0 when there is none.
static func bonus(key: StringName) -> float:
	return shared.modifier(key) if shared != null else 0.0

signal changed
signal project_done(id: StringName)

var _projects: Dictionary = {} # id -> definition
var _branches: Dictionary = {}
var _branch_order: Array = []
var _rooms: RoomCatalog
var _done: Dictionary = {} # id -> true
var _active: StringName = &""
var _progress: float = 0.0 # RP put into the active project
var _total_made: float = 0.0


## Loads `path` (a Dictionary with "projects", "branches", "branch_order").
static func load_file(rooms: RoomCatalog, path: String = PATH) -> ResearchService:
	var service := ResearchService.new()
	service._rooms = rooms
	var data: Dictionary = DataFile.load_dict(path)
	service._projects = data.get("projects", {})
	service._branches = data.get("branches", {})
	service._branch_order = data.get("branch_order", [])
	return service


func project_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for branch: Variant in _branch_order:
		for id: String in _projects:
			if String((_projects[id] as Dictionary).get("branch", "")) == String(branch):
				out.append(StringName(id))
	return out


func branch_ids() -> Array:
	return _branch_order


func branch_name(branch: StringName) -> String:
	return String(_branches.get(String(branch), String(branch)))


func definition(id: StringName) -> Dictionary:
	return _projects.get(String(id), {})


func name_of(id: StringName) -> String:
	return String(definition(id).get("name", String(id)))


func branch_of(id: StringName) -> StringName:
	return StringName(String(definition(id).get("branch", "")))


func cost_of(id: StringName) -> int:
	return int(definition(id).get("cost", 0))


func requires_of(id: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for r: Variant in definition(id).get("requires", []):
		out.append(StringName(String(r)))
	return out


func is_done(id: StringName) -> bool:
	return _done.has(id)


func done_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in _done:
		out.append(id)
	return out


## True when every prerequisite is done (and the project itself is not).
func is_available(id: StringName) -> bool:
	if not _projects.has(String(id)) or is_done(id):
		return false
	for r: StringName in requires_of(id):
		if not is_done(r):
			return false
	return true


## The first unfinished prerequisite name, "" if none.
func missing_requirement(id: StringName) -> String:
	for r: StringName in requires_of(id):
		if not is_done(r):
			return name_of(r)
	return ""


func active() -> StringName:
	return _active


func has_active() -> bool:
	return _active != &""


func progress() -> float:
	return _progress


func total_made() -> float:
	return _total_made


## Starts a project. {ok, reason}: unknown, done, locked, or another project is running.
func start(id: StringName) -> Dictionary:
	if not _projects.has(String(id)):
		return {"ok": false, "reason": &"unknown"}
	if is_done(id):
		return {"ok": false, "reason": &"done"}
	if not is_available(id):
		return {"ok": false, "reason": &"locked"}
	if has_active():
		return {"ok": false, "reason": &"busy"}
	_active = id
	_progress = 0.0
	changed.emit()
	return {"ok": true, "reason": &""}


## Stops the active project; the points already put in are lost.
func cancel() -> void:
	if has_active():
		_active = &""
		_progress = 0.0
		changed.emit()


## Adds Research Points to the active project (nothing without one). Completes it at its cost.
func add_points(points: float) -> void:
	if not has_active() or points <= 0.0:
		return
	_progress += points
	_total_made += points
	if _progress + 1e-6 >= float(cost_of(_active)):
		var id: StringName = _active
		_complete(id)
	else:
		changed.emit()


func _complete(id: StringName) -> void:
	_done[id] = true
	_active = &""
	_progress = 0.0
	_apply_effects(id)
	changed.emit()
	project_done.emit(id)


func _apply_effects(id: StringName) -> void:
	for e: Variant in definition(id).get("effects", []):
		var effect: Dictionary = e
		if effect.get("kind", "") == "unlock_room" and _rooms != null:
			_rooms.set_unlocked(StringName(String(effect.get("id", ""))))


## Sum of every live "modifier" effect with `key` from finished projects (0.0 when none).
func modifier(key: StringName) -> float:
	var total: float = 0.0
	for id: StringName in _done:
		for e: Variant in definition(id).get("effects", []):
			var effect: Dictionary = e
			if effect.get("kind", "") == "modifier" and String(effect.get("key", "")) == String(key):
				total += float(effect.get("value", 0.0))
	return total


## Effect lines for the panel: [{text, live}].
func effect_lines(id: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e: Variant in definition(id).get("effects", []):
		var effect: Dictionary = e
		var text: String = String(effect.get("text", ""))
		if text == "":
			match String(effect.get("kind", "")):
				"unlock_room":
					text = "Unlocks the %s room." % (_rooms.display_name(StringName(String(effect.get("id", "")))) if _rooms != null else String(effect.get("id", "")))
				"modifier":
					text = "%s +%d percent." % [String(effect.get("key", "")).replace("_", " ").capitalize(), roundi(float(effect.get("value", 0.0)) * 100.0)]
		out.append({"text": text, "live": bool(effect.get("live", false))})
	return out


## Plain data for the save file.
func capture() -> Dictionary:
	return {"done": done_ids().map(func(i: StringName) -> String: return String(i)),
		"active": String(_active), "progress": _progress, "total": _total_made}


## Restores a save (on a fresh game): finished projects re-apply their effects.
func restore(data: Dictionary) -> void:
	_done.clear()
	for id: Variant in data.get("done", []):
		_done[StringName(String(id))] = true
		_apply_effects(StringName(String(id)))
	_active = StringName(String(data.get("active", "")))
	_progress = float(data.get("progress", 0.0))
	_total_made = float(data.get("total", 0.0))
	changed.emit()

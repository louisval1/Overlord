class_name IntruderRoster
extends RefCounted
## Every live intruder by id (spawned, downed, bound, captive; removed when it
## leaves, dies and is cleared or is recruited).

signal intruder_added(id: int)
signal intruder_removed(id: int)

var _by_id: Dictionary = {} # int -> Intruder
var _next_id: int = 1


## Creates an intruder of a type (stats from `type_def`) standing on `cell`.
func add(type_id: StringName, type_def: Dictionary, cell: Vector2i) -> Intruder:
	var it := Intruder.new()
	it.id = _next_id
	_next_id += 1
	it.type_id = type_id
	it.cell = cell
	it.pos = Vector2(cell)
	it.combatant = Combatant.from_intruder(StringName("i%d" % it.id), type_def)
	_by_id[it.id] = it
	intruder_added.emit(it.id)
	return it


func get_intruder(id: int) -> Intruder:
	return _by_id.get(id, null)


func has(id: int) -> bool:
	return _by_id.has(id)


func remove(id: int) -> bool:
	if not _by_id.has(id):
		return false
	_by_id.erase(id)
	intruder_removed.emit(id)
	return true


## All intruders, ascending id.
func all() -> Array[Intruder]:
	var out: Array[Intruder] = []
	var ids: Array = _by_id.keys()
	ids.sort()
	for id: int in ids:
		out.append(_by_id[id])
	return out


func count() -> int:
	return _by_id.size()


func in_mode(mode: StringName) -> Array[Intruder]:
	var out: Array[Intruder] = []
	for it: Intruder in all():
		if it.mode == mode:
			out.append(it)
	return out

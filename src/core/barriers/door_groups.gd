class_name DoorGroups
extends RefCounted
## Group door controls (design/walls-and-doors.md 3.7, M45-S03f): act on every
## door whose edge touches a placed zone (a cell rectangle). Walls are skipped.

var _registry: BarrierRegistry
var _control: DoorControl


func _init(registry: BarrierRegistry, control: DoorControl) -> void:
	_registry = registry
	_control = control


## Doors (not walls) with a cell_a or cell_b inside `rect`.
func doors_touching(rect: Rect2i) -> Array[BarrierRecord]:
	var out: Array[BarrierRecord] = []
	for rec: BarrierRecord in _registry.all():
		if rec.is_door() and (rect.has_point(rec.cell_a) or rect.has_point(rec.cell_b)):
			out.append(rec)
	return out


## Sets every door of the zone to `mode`. Returns how many doors changed (refused ones are skipped).
func set_mode_in(rect: Rect2i, mode: StringName) -> int:
	var changed: int = 0
	for rec: BarrierRecord in doors_touching(rect):
		var before: StringName = rec.mode
		if _control.set_mode(rec.id, mode) and before != mode:
			changed += 1
	return changed


## Pastes a copied snapshot (DoorControl.snapshot) onto every door of the zone. Returns the count pasted.
func paste_in(rect: Rect2i, snap: Dictionary) -> int:
	var count: int = 0
	for rec: BarrierRecord in doors_touching(rect):
		if rec.leaf == 0 and _control.apply_snapshot(rec.id, snap):
			count += 1
	return count

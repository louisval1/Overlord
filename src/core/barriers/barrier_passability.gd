class_name BarrierPassability
extends RefCounted
## One query for pathfinding (design/walls-and-doors.md 3.3, 6):
## pass_cost(role, record) -> float, INF when solid. Crew only in batch 1.

var registry: BarrierRegistry
var _catalog: BarrierCatalog
var _control: DoorControl
## Optional intruder pricing; roles named `intruder_<type_id>` use it.
var intruder: IntruderWalkability


func _init(barriers: BarrierRegistry, catalog: BarrierCatalog, control: DoorControl) -> void:
	registry = barriers
	_catalog = catalog
	_control = control


## Cost multiplier of crossing `record` for crew of `role` (1.0 = free cell
## step; INF = solid). A null record is a free edge.
func pass_cost(role: StringName, record: BarrierRecord) -> float:
	if IntruderWalkability.is_intruder_role(role):
		if intruder == null:
			return 1.0
		return intruder.pass_cost(IntruderWalkability.type_of(role), record)
	if record == null or record.state == BarrierRecord.STATE_FOUNDATION:
		return 1.0
	if not _control.crew_may_pass(record, role):
		return INF
	if not record.is_door():
		return 1.0 / maxf(0.01, _catalog.state_value("rubble_speed_mult")) # rubble
	if record.state == BarrierRecord.STATE_BROKEN or record.mode == BarrierRecord.MODE_OPEN:
		return 1.0
	return 1.0 / _catalog.crew_speed_mult(&"door", record.tier)


## pass_cost of whatever sits on the edge a-b.
func edge_cost(role: StringName, a: Vector2i, b: Vector2i) -> float:
	return pass_cost(role, registry.at_edge(a, b))

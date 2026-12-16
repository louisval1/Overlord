class_name IntruderWalkability
extends RefCounted
## What an intruder can cross (design/walls-and-doors.md 3.3, story M45-S03g).
## Open edges cost one step; a closed door or wall costs one step plus its
## breach cost in seconds converted to steps at the intruder speed; hidden
## unfound doors, Sealed doors the type cannot beat, and barriers over the
## give-up limit are solid (INF). Rock is not a barrier: it is a non-walkable
## cell, so it is never crossable. BarrierPassability routes roles named
## `intruder_<type_id>` here.

const ROLE_PREFIX := "intruder_"

var _resolver: BreachResolver


func _init(resolver: BreachResolver) -> void:
	_resolver = resolver


static func role_for(type_id: StringName) -> StringName:
	return StringName(ROLE_PREFIX + String(type_id))


static func is_intruder_role(role: StringName) -> bool:
	return String(role).begins_with(ROLE_PREFIX)


static func type_of(role: StringName) -> StringName:
	return StringName(String(role).substr(ROLE_PREFIX.length()))


## Step cost of the edge for the type (1.0 free, INF solid).
func pass_cost(type_id: StringName, rec: BarrierRecord) -> float:
	if rec == null:
		return 1.0
	var seconds: float = _resolver.route_cost(type_id, rec)
	if is_inf(seconds):
		return INF
	return 1.0 + seconds * _resolver.intruder_speed()

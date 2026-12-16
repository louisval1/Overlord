class_name PatrolGroup
extends RefCounted
## A Watch patrol that spawned together and moves as one (M45-S05d). The leader
## (first member still active) follows the route and does the breaching and
## searching; followers walk the same route and wait when more than
## `follow_cells` ahead of the leader. A member that is Downed, captured, dead or
## fleeing drops out; the rest carry on. When none is active the patrol is over.

const ACTIVE_MODES: Array[StringName] = [&"entering", &"exploring", &"breaching", &"at_goal", &"leaving"]

var member_ids: Array[int] = []
var follow_cells: int = 2


func _init(ids: Array[int], follow: int = 2) -> void:
	member_ids = ids
	follow_cells = follow


## Members still in the roster and acting as part of the patrol, in spawn order.
func active(roster: IntruderRoster) -> Array[Intruder]:
	var out: Array[Intruder] = []
	for id: int in member_ids:
		var it: Intruder = roster.get_intruder(id)
		if it != null and it.mode in ACTIVE_MODES:
			out.append(it)
	return out


func has_member(id: int) -> bool:
	return member_ids.has(id)


func leader(roster: IntruderRoster) -> Intruder:
	var list: Array[Intruder] = active(roster)
	return list[0] if not list.is_empty() else null


func is_over(roster: IntruderRoster) -> bool:
	return active(roster).is_empty()


## Active members within `follow_cells` (Chebyshev) of `it`, itself included.
func units_near(it: Intruder, roster: IntruderRoster) -> int:
	var n: int = 0
	for m: Intruder in active(roster):
		if maxi(absi(m.cell.x - it.cell.x), absi(m.cell.y - it.cell.y)) <= follow_cells:
			n += 1
	return n


## A follower that is farther than `follow_cells` from the leader and nearer the goal waits.
func should_wait(it: Intruder, roster: IntruderRoster) -> bool:
	var lead: Intruder = leader(roster)
	if lead == null or lead.id == it.id:
		return false
	var d: int = maxi(absi(lead.cell.x - it.cell.x), absi(lead.cell.y - it.cell.y))
	return d > follow_cells and (it.route.size() - it.route_i) < (lead.route.size() - lead.route_i)

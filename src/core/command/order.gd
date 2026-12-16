class_name Order
extends RefCounted
## One player order for a crew unit (design/m45-intruders-and-command.md
## section 7, story M45-S07). Plain data; OrderRunner executes it through the
## OrderHandler registered for its type. S08 adds ATTACK and CAPTURE handlers.

enum Type { MOVE, SEAL, UNSEAL, ATTACK, CAPTURE, GUARD, BIND, CARRY, PATROL }
## What a handler reports each tick.
enum Result { RUNNING, DONE, FAILED }

var type: Type = Type.MOVE
## Target cell (Move), or one side of the door edge (Seal, Unseal).
var cell: Vector2i = GridMath.INVALID_CELL
## The other side of the door edge (Seal, Unseal).
var cell_b: Vector2i = GridMath.INVALID_CELL
## Target unit id (Attack, Capture), -1 otherwise.
var target_id: int = -1
## Attack/Capture: issued by Engagement auto-engage (leashed to `anchor`).
var auto: bool = false
## Auto orders: the cell the unit stood on when it engaged (the leash origin).
var anchor: Vector2i = GridMath.INVALID_CELL
## Attack/Capture from a smart right-click: the finishing-blow source follows the unit's stance.
var by_stance: bool = false
## Bind: seconds spent binding so far (M45-S08b).
var progress: float = 0.0
## Carry: true for the second carrier, who follows the first (M45-S08b).
var helper: bool = false
## Guard, Patrol: the post (PostRegistry id) this order serves, -1 for a one-off Hold.
var post_id: int = -1
## Patrol: the waypoints, walked in a loop.
var waypoints: Array[Vector2i] = []
## Patrol: index of the waypoint being walked to.
var leg: int = 0


static func move(to: Vector2i) -> Order:
	var o := Order.new()
	o.type = Type.MOVE
	o.cell = to
	return o


static func seal(a: Vector2i, b: Vector2i) -> Order:
	var o := Order.new()
	o.type = Type.SEAL
	o.cell = a
	o.cell_b = b
	return o


static func unseal(a: Vector2i, b: Vector2i) -> Order:
	var o := Order.new()
	o.type = Type.UNSEAL
	o.cell = a
	o.cell_b = b
	return o


## Stand at `at` and fight what comes near, until another order replaces it.
static func guard(at: Vector2i, for_post: int = -1) -> Order:
	var o := Order.new()
	o.type = Type.GUARD
	o.cell = at
	o.post_id = for_post
	return o


## Walk the waypoints in a loop until another order replaces it.
static func patrol(route: Array[Vector2i], for_post: int = -1) -> Order:
	var o := Order.new()
	o.type = Type.PATROL
	o.waypoints = route.duplicate()
	o.cell = route[0] if not route.is_empty() else GridMath.INVALID_CELL
	o.post_id = for_post
	return o


## Order targeting a unit (S08 uses it for ATTACK and CAPTURE).
static func against(kind: Type, unit_id: int) -> Order:
	var o := Order.new()
	o.type = kind
	o.target_id = unit_id
	return o


## Order id string as used in command.json "orders".
func id() -> StringName:
	return &"move" if type == Type.MOVE else StringName(String(Type.keys()[type]).to_lower())

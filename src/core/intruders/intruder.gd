class_name Intruder
extends RefCounted
## One intruder (design/m45-intruders-and-command.md section 3). Plain data
## owned by IntruderRoster and moved by IntruderController. `pos` is in
## fractional cell coordinates (the cell's top-left is its integer value, as
## StaffController.position_of); `cell` is the last cell fully reached.

var id: int = 0
var type_id: StringName = &""
var mode: StringName = &"entering"
var combatant: Combatant
## Cell the intruder stands on (last reached).
var cell: Vector2i = Vector2i.ZERO
var pos: Vector2 = Vector2.ZERO
## Route cells (route[route_i] is `cell` while on a cell), and progress 0..1 along the next edge.
var route: Array[Vector2i] = []
var route_i: int = 0
var edge_t: float = 0.0
var goal: Vector2i = GridMath.INVALID_CELL
var goal_left: float = 0.0
## Running breach attempt (BreachRunner.begin), {} when none; `resume` is the mode to go back to.
var breach: Dictionary = {}
var resume: StringName = &"exploring"
## Edge keys (Vector4i) this intruder has opened and not yet crossed; barrier ids it may tailgate through.
var cleared: Dictionary = {}
var tailgate_ok: Dictionary = {}
## Why it is leaving or left: &"loot", &"gave_up", &"fled", &"" while it is still on its errand.
var reason: StringName = &""
var has_loot: bool = false
var known_route: Dictionary = {}
var born_tick: int = 0
## Id of the crew member carrying it (-1 none), set by the engagement stories.
var carrier: int = -1
## Id of the second carrier (-1 none): two carriers walk at two_carrier_speed_mult (M45-S08b).
var helper: int = -1
## True once `route` leads to the entrance (leaving and fleeing replan when it is not).
var exit_planned: bool = false
## World version and tick of the last plan (the controller replans when barriers changed, at most every repath_ticks).
var seen_version: int = 0
var last_plan_tick: int = 0
## Chosen goal target cell (INVALID while the goal is unknown) and whether the route is only an exploration walk.
var target: Vector2i = GridMath.INVALID_CELL
var partial: bool = false
## M45-S04: seconds left Netted (cannot move; 0 = free) and the cells where it saw a net fire (it avoids them).
var netted_left: float = 0.0
var avoid_cells: Dictionary = {}

## M45-S05d: running hidden-door search attempt (HiddenSearch.begin), {} when none.
var search: Dictionary = {}

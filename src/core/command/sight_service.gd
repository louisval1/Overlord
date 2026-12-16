class_name SightService
extends RefCounted
## Who is seen (design/m45-intruders-and-command.md section 6, M45-S06).
## An intruder is seen within `sight.lookout_radius` cells (Chebyshev) of an
## awake Lookout, within `sight.crew_radius` of any other awake crew, on a lit
## cell (`is_lit` Callable(cell) -> bool, see LightQuery), or while a fired trap
## reveals it (`sight.trap_reveal_seconds`). Crew come from `crew_source`, a
## Callable returning Array of {id, cell, role, awake}.

var _config: CommandConfig
var _crew_source: Callable
var _is_lit: Callable
## Optional (cell) -> int step noise 0 to 3 of the floor under a cell; with `hear_cells_per_point` it lets awake
## crew HEAR an intruder on a noisy floor from farther than they can see (floors-and-hallways.md 1.2).
var noise_source: Callable = Callable()
var hear_cells_per_point: int = 2
var _revealed: Dictionary = {} # intruder id -> seconds left


func _init(config: CommandConfig, crew_source: Callable, is_lit: Callable = Callable()) -> void:
	_config = config
	_crew_source = crew_source
	_is_lit = is_lit


## Reveals an intruder because a trap fired on it.
## `seconds` < 0 uses sight.trap_reveal_seconds.
func reveal_trap(intruder_id: int, seconds: float = -1.0) -> void:
	_revealed[intruder_id] = seconds if seconds >= 0.0 else _config.sight_trap_reveal_seconds


## Ages trap reveals by `delta` seconds.
func advance(delta: float) -> void:
	for id: int in _revealed.keys():
		_revealed[id] = float(_revealed[id]) - delta
		if float(_revealed[id]) <= 0.0:
			_revealed.erase(id)


## True when a cell is within crew sight or lit.
func is_cell_seen(cell: Vector2i) -> bool:
	if _config.sight_lit_room_seen and _is_lit.is_valid() and bool(_is_lit.call(cell)):
		return true
	for crew: Dictionary in _crew_source.call():
		if not bool(crew.get("awake", true)):
			continue
		var radius: int = _config.sight_lookout_radius if StringName(crew.get("role", &"")) == &"lookout" else _config.sight_crew_radius
		if noise_source.is_valid():
			radius = maxi(radius, int(noise_source.call(cell)) * hear_cells_per_point)
		var c: Vector2i = crew["cell"]
		if maxi(absi(c.x - cell.x), absi(c.y - cell.y)) <= radius:
			return true
	return false


## True when the intruder is seen (cell sight or trap reveal).
func is_seen(intruder_id: int, cell: Vector2i) -> bool:
	return _revealed.has(intruder_id) or is_cell_seen(cell)

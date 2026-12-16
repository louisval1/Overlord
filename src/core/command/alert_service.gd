class_name AlertService
extends RefCounted
## Amber and red alerts into the EventFeed (design section 6, M45-S06).
## Amber: first sight per intruder (`on_seen`), and a breach noise heard by crew
## inside its radius (`on_noise`, at most every alerts.heard_repeat_seconds).
## Red: Table threatened (`scan_table`), captive escaping, no free cell,
## crew trapped; each red kind repeats at most every alerts.red_repeat_seconds.
## Time is the `tick_source` Callable() -> int and ticks_per_second.

const AMBER := &"amber"
const RED := &"red"
const LEVELS := {&"seen": AMBER, &"heard": AMBER, &"bell": AMBER, &"bribe": AMBER, &"table": RED, &"escape": RED, &"no_slot": RED, &"trapped": RED, &"found_door": RED}

var _config: CommandConfig
var _feed: EventFeed
var _tick: Callable
var _tps: int
var _seen: Dictionary = {} # intruder id -> true
var _last: Dictionary = {} # kind -> tick of last record


func _init(config: CommandConfig, feed: EventFeed, tick_source: Callable, ticks_per_second: int) -> void:
	_config = config
	_feed = feed
	_tick = tick_source
	_tps = maxi(ticks_per_second, 1)


## Alert level (&"amber" or &"red") of a kind, &"" if not an alert kind.
static func level_of(kind: StringName) -> StringName:
	return LEVELS.get(kind, &"")


## First sighting of an intruder; true when an alert was raised.
func on_seen(intruder_id: int, cell: Vector2i) -> bool:
	if _seen.has(intruder_id):
		return false
	_seen[intruder_id] = true
	_emit(&"seen", cell)
	return true


## A bell tripwire rang at `cell`: one amber per crossing (the bell re-arms itself, so no extra limit).
func on_bell(cell: Vector2i) -> bool:
	_emit(&"bell", cell)
	return true


## A spy's bribe failed at `cell` (M45-S05e): one amber.
func on_bribe_failed(cell: Vector2i) -> bool:
	_emit(&"bribe", cell)
	return true


## Forgets an intruder (it left), so a later one with the same id is new.
func forget(intruder_id: int) -> void:
	_seen.erase(intruder_id)


## Breach noise at `cell` with `radius`: amber only when some crew cell is inside the radius.
func on_noise(cell: Vector2i, radius: int, crew_cells: Array[Vector2i]) -> bool:
	var heard: bool = false
	for c: Vector2i in crew_cells:
		if maxi(absi(c.x - cell.x), absi(c.y - cell.y)) <= radius:
			heard = true
			break
	if not heard or not _due(&"heard", _config.alert_heard_repeat_seconds):
		return false
	_emit(&"heard", cell)
	return true


## Red when any intruder cell is on or within table_threat_radius of the Table zone rect.
func scan_table(table_rect: Rect2i, intruder_cells: Array[Vector2i]) -> bool:
	var grown: Rect2i = table_rect.grow(_config.alert_table_threat_radius)
	for c: Vector2i in intruder_cells:
		if grown.has_point(c):
			return red(&"table", c)
	return false


## Raises a red alert of `kind` (table, escape, no_slot, trapped), rate limited per kind.
func red(kind: StringName, cell: Vector2i) -> bool:
	if not _due(kind, _config.alert_red_repeat_seconds):
		return false
	_emit(kind, cell)
	return true


func _due(kind: StringName, seconds: float) -> bool:
	return not _last.has(kind) or int(_tick.call()) - int(_last[kind]) >= int(ceil(seconds * _tps))


func _emit(kind: StringName, cell: Vector2i) -> void:
	_last[kind] = int(_tick.call())
	_feed.record(int(_tick.call()), kind, cell, _config.alert_text(kind))

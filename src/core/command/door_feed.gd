class_name DoorFeed
extends RefCounted
## Door lines for the event feed (design/walls-and-doors.md 3.7): a door barred
## (Sealed), unbarred by crew, or broken. Only signals that exist today are
## used; texts come from command.json `feed_text`. A bribe unbars silently.

var _feed: EventFeed
var _config: CommandConfig
var _registry: BarrierRegistry
var _tick: Callable


## Binds the registry's door signals to the feed. `tick_source` is Callable() -> int.
func _init(registry: BarrierRegistry, config: CommandConfig, feed: EventFeed, tick_source: Callable) -> void:
	_registry = registry
	_config = config
	_feed = feed
	_tick = tick_source
	registry.door_mode_changed.connect(_on_mode)
	registry.barrier_broken.connect(_on_broken)


func _on_mode(id: int, old_mode: StringName, new_mode: StringName, source: StringName) -> void:
	var rec: BarrierRecord = _registry.get_record(id)
	if rec == null or (rec.leaf == 1):
		return
	if new_mode == BarrierRecord.MODE_SEALED:
		_say(&"door_barred", rec)
	elif old_mode == BarrierRecord.MODE_SEALED and source == &"crew":
		_say(&"door_unbarred", rec)


func _on_broken(id: int) -> void:
	var rec: BarrierRecord = _registry.get_record(id)
	if rec != null and rec.is_door():
		_say(&"door_broken", rec)


func _say(kind: StringName, rec: BarrierRecord) -> void:
	_feed.record(int(_tick.call()), kind, rec.cell_a, _config.feed_text(String(kind)))

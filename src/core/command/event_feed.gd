class_name EventFeed
extends RefCounted
## Ordered event records {tick, kind, cell, text} (design section 6, M8-saveable).
## Keeps at most `max_kept` (oldest dropped).

signal recorded(entry: Dictionary)

var _max_kept: int
var _entries: Array[Dictionary] = []


func _init(max_kept: int = 50) -> void:
	_max_kept = maxi(max_kept, 1)


## Appends a record and returns it.
func record(tick: int, kind: StringName, cell: Vector2i, text: String) -> Dictionary:
	var entry: Dictionary = {"tick": tick, "kind": kind, "cell": cell, "text": text}
	_entries.append(entry)
	while _entries.size() > _max_kept:
		_entries.pop_front()
	recorded.emit(entry)
	return entry


func size() -> int:
	return _entries.size()


## Newest first, at most `count` (all when count < 0).
func recent(count: int = -1) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in range(_entries.size() - 1, -1, -1):
		if count >= 0 and out.size() >= count:
			break
		out.append(_entries[i])
	return out


## Number of records of a kind.
func count_of(kind: StringName) -> int:
	var n: int = 0
	for e: Dictionary in _entries:
		if e["kind"] == kind:
			n += 1
	return n


## Plain-data form (JSON safe).
func to_dict() -> Dictionary:
	var list: Array = []
	for e: Dictionary in _entries:
		var c: Vector2i = e["cell"]
		list.append({"tick": int(e["tick"]), "kind": String(e["kind"]), "cell": [c.x, c.y], "text": String(e["text"])})
	return {"entries": list}


## Restores records from to_dict (replaces current contents; bad rows skipped).
func from_dict(data: Dictionary) -> void:
	_entries.clear()
	var list: Variant = data.get("entries", [])
	if not list is Array:
		return
	for row: Variant in list:
		if not row is Dictionary or not (row as Dictionary).has("cell"):
			continue
		var d: Dictionary = row
		var c: Array = d["cell"]
		if c.size() < 2:
			continue
		_entries.append({"tick": int(d.get("tick", 0)), "kind": StringName(String(d.get("kind", ""))),
			"cell": Vector2i(int(c[0]), int(c[1])), "text": String(d.get("text", ""))})
	while _entries.size() > _max_kept:
		_entries.pop_front()

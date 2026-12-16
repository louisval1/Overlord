class_name PingView
extends Node3D
## Map markers for alerts (M45-S13): an expanding amber or red ring with a
## billboard icon at an alert's cell for PING_SECONDS, and a grey "last seen"
## marker at an unseen intruder's last seen cell that fades over
## sight.marker_fade_seconds. Time comes from `advance` (game seconds).

const PING_SECONDS := 3.0
const MARKER_DIR := "res://assets/ui/icons/alerts/marker_"
const KIND_MARKERS := {
	&"seen": "intruder_sighted", &"heard": "door_breached", &"bell": "trap_fired",
	&"table": "raid_warning", &"no_slot": "raid_warning", &"trapped": "raid_warning",
	&"escape": "captive_escaping",
}
const LIFT := 0.05

var _config: CommandConfig
var _floor_top: float = 0.0
var _pings: Array[Dictionary] = [] # {node, age, mat, sprite}
var _last_known: Dictionary = {} # intruder id -> {node, age, sprite}
var _seen_cell: Dictionary = {} # intruder id -> last seen cell (while seen)
var _ring_mesh: TorusMesh


func bind(feed: EventFeed, config: CommandConfig, floor_top: float) -> void:
	_config = config
	_floor_top = floor_top
	_ring_mesh = TorusMesh.new()
	_ring_mesh.inner_radius = 0.42
	_ring_mesh.outer_radius = 0.5
	_ring_mesh.rings = 32
	_ring_mesh.ring_segments = 6
	feed.recorded.connect(_on_recorded)


## Number of live alert pings.
func ping_count() -> int:
	return _pings.size()


## Number of live last-known markers.
func last_known_count() -> int:
	return _last_known.size()


## Cell of the last-known marker of an intruder, (-1,-1) when none.
func last_known_cell(id: int) -> Vector2i:
	if not _last_known.has(id):
		return Vector2i(-1, -1)
	return _last_known[id]["cell"]


## Reports an intruder each tick: seen ones remember their cell; one that
## stops being seen leaves a last-known marker at that cell.
func note_intruder(id: int, cell: Vector2i, seen: bool) -> void:
	if seen:
		_seen_cell[id] = cell
		forget_marker(id)
	elif _seen_cell.has(id):
		_add_last_known(id, _seen_cell[id])
		_seen_cell.erase(id)


## Drops everything about an intruder (it left or died).
func forget(id: int) -> void:
	_seen_cell.erase(id)
	forget_marker(id)


func forget_marker(id: int) -> void:
	if _last_known.has(id):
		(_last_known[id]["node"] as Node).queue_free()
		_last_known.erase(id)


## Ages and expands markers by game seconds.
func advance(seconds: float) -> void:
	for i: int in range(_pings.size() - 1, -1, -1):
		var p: Dictionary = _pings[i]
		p["age"] = float(p["age"]) + seconds
		var t: float = float(p["age"]) / PING_SECONDS
		if t >= 1.0:
			(p["node"] as Node).queue_free()
			_pings.remove_at(i)
			continue
		var ring: Node3D = p["ring"]
		ring.scale = Vector3.ONE * lerpf(0.6, 2.2, t)
		var mat: StandardMaterial3D = p["mat"]
		mat.albedo_color.a = 1.0 - t
		(p["sprite"] as Sprite3D).modulate.a = 1.0 - t * t
	var fade: float = maxf(_config.sight_marker_fade_seconds, 0.01)
	for id: int in _last_known.keys():
		var m: Dictionary = _last_known[id]
		m["age"] = float(m["age"]) + seconds
		if float(m["age"]) >= fade:
			forget_marker(id)
		else:
			(m["sprite"] as Sprite3D).modulate.a = 0.8 * (1.0 - float(m["age"]) / fade)


func _on_recorded(record: Dictionary) -> void:
	var kind: StringName = record["kind"]
	var level: StringName = AlertService.level_of(kind)
	var cell: Vector2i = record["cell"]
	var color := Color(_config.ping_color(level)) if level != &"" else Color.WHITE
	var node := Node3D.new()
	node.position = Vector3(cell.x + 0.5, _floor_top + LIFT, cell.y + 0.5)
	var ring := MeshInstance3D.new()
	ring.mesh = _ring_mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = color
	ring.material_override = mat
	node.add_child(ring)
	var sprite := _billboard(String(KIND_MARKERS.get(kind, "")), color, 1.3)
	node.add_child(sprite)
	add_child(node)
	_pings.append({"node": node, "ring": ring, "mat": mat, "sprite": sprite, "age": 0.0})


func _add_last_known(id: int, cell: Vector2i) -> void:
	forget_marker(id)
	var node := Node3D.new()
	node.position = Vector3(cell.x + 0.5, _floor_top + LIFT, cell.y + 0.5)
	var sprite := _billboard("intruder_sighted", Color(0.8, 0.8, 0.85), 1.0)
	sprite.modulate.a = 0.8
	node.add_child(sprite)
	add_child(node)
	_last_known[id] = {"node": node, "sprite": sprite, "age": 0.0, "cell": cell}


func _billboard(marker: String, color: Color, height: float) -> Sprite3D:
	var sprite := Sprite3D.new()
	var path: String = "%s%s.png" % [MARKER_DIR, marker]
	if marker != "" and ResourceLoader.exists(path):
		sprite.texture = load(path) as Texture2D
		sprite.pixel_size = 0.9 / 128.0
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded = false
	sprite.no_depth_test = true
	sprite.modulate = color
	sprite.position = Vector3(0.0, height, 0.0)
	return sprite

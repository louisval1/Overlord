class_name CommandMarkers
extends Node3D
## Ground markers for crew command (M45-S12 subset): a ring under every
## selected unit and a disc at each Move target that fades once reached.
## Procedural meshes (no asset load can fail). Reads CommandController and
## StaffController getters only.

const RING_COLOR := Color(0.25, 0.9, 0.85)
const MARKER_COLOR := Color(1.0, 0.8, 0.2)
const LIFT := 0.03

var _command: CommandController
var _staff: StaffController
var _floor_top: float = 0.0
var _fade_seconds: float = 1.0
var _rings: Dictionary = {} # unit id -> MeshInstance3D
var _markers: Dictionary = {} # Order -> {"node": MeshInstance3D, "fade": float, "mat": StandardMaterial3D}
var _ring_mesh: TorusMesh
var _disc_mesh: CylinderMesh


func bind(command: CommandController, staff: StaffController, floor_top: float, config: CommandConfig) -> void:
	_command = command
	_staff = staff
	_floor_top = floor_top
	_fade_seconds = maxf(config.marker_fade_seconds, 0.01)
	_ring_mesh = TorusMesh.new()
	_ring_mesh.inner_radius = 0.36
	_ring_mesh.outer_radius = 0.46
	_ring_mesh.rings = 24
	_ring_mesh.ring_segments = 6
	_disc_mesh = CylinderMesh.new()
	_disc_mesh.top_radius = 0.2
	_disc_mesh.bottom_radius = 0.2
	_disc_mesh.height = 0.02


## Number of selection rings showing (for tests).
func ring_count() -> int:
	return _rings.size()


## Number of order markers alive, fading ones included (for tests).
func marker_count() -> int:
	return _markers.size()


func _process(delta: float) -> void:
	if _command == null:
		return
	_update_rings()
	_update_markers(delta)


func _update_rings() -> void:
	var wanted: Array[int] = _command.selection.ids()
	for id: int in _rings.keys():
		if not wanted.has(id):
			(_rings[id] as Node).queue_free()
			_rings.erase(id)
	for id: int in wanted:
		var ring: MeshInstance3D = _rings.get(id, null)
		if ring == null:
			ring = MeshInstance3D.new()
			ring.mesh = _ring_mesh
			ring.material_override = _material(RING_COLOR, 1.0)
			ring.name = "Ring_%d" % id
			add_child(ring)
			_rings[id] = ring
		var at: Vector2 = _staff.position_of(id)
		ring.position = Vector3(at.x + 0.5, _floor_top + LIFT, at.y + 0.5)


func _update_markers(delta: float) -> void:
	var live: Dictionary = {}
	var runner: OrderRunner = _staff.orders()
	if runner != null:
		for id: int in runner.ordered_ids():
			for order: Order in runner.queue_of(id).orders:
				if order.type == Order.Type.MOVE:
					live[order] = true
	for order: Order in live:
		if not _markers.has(order):
			var node := MeshInstance3D.new()
			node.mesh = _disc_mesh
			var mat: StandardMaterial3D = _material(MARKER_COLOR, 1.0)
			node.material_override = mat
			node.position = Vector3(order.cell.x + 0.5, _floor_top + LIFT, order.cell.y + 0.5)
			add_child(node)
			_markers[order] = {"node": node, "fade": 0.0, "mat": mat}
	for order: Order in _markers.keys():
		var entry: Dictionary = _markers[order]
		if live.has(order):
			continue
		entry["fade"] = float(entry["fade"]) + delta
		var left: float = 1.0 - float(entry["fade"]) / _fade_seconds
		if left <= 0.0:
			(entry["node"] as Node).queue_free()
			_markers.erase(order)
		else:
			((entry["mat"]) as StandardMaterial3D).albedo_color.a = left


func _material(color: Color, alpha: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color.r, color.g, color.b, alpha)
	return mat

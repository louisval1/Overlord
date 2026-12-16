class_name CommandMarkers
extends Node3D
## Ground markers for crew command (M45-S12 subset): a ring under every
## selected unit and a disc at each Move target that fades once reached.
## Procedural meshes (no asset load can fail). Reads CommandController and
## StaffController getters only.

const RING_COLOR := Color(0.25, 0.9, 0.85)
const MARKER_COLOR := Color(1.0, 0.8, 0.2)
const LIFT := 0.03
const ICON_DIR := "res://assets/ui/command/"
const BADGE_PIXEL := 0.01
const GROUPS_MAX := 5

var _command: CommandController
var _staff: StaffController
var _floor_top: float = 0.0
var _fade_seconds: float = 1.0
var _rings: Dictionary = {} # unit id -> MeshInstance3D
var _markers: Dictionary = {} # Order -> {"node": MeshInstance3D, "fade": float, "mat": StandardMaterial3D}
var _ring_mesh: TorusMesh
var _disc_mesh: CylinderMesh
var _post_registry: PostRegistry
var _post_mode: CommandMode
var _post_nodes: Node3D # rebuilt whenever a post or the route being drawn changes
var _posts_dirty: bool = true
var _badges: Dictionary = {} # unit id -> Sprite3D (group badge above a saved-group member)
var _dots: Array[Sprite3D] = [] # queued-order dots, pooled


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


## Draws guard flags and numbered patrol waypoints from the registry, plus the route the
## player is drawing right now. Call once after bind().
func bind_posts(posts: PostRegistry, mode: CommandMode) -> void:
	_post_registry = posts
	_post_mode = mode
	_post_nodes = Node3D.new()
	_post_nodes.name = "Posts"
	add_child(_post_nodes)
	posts.changed.connect(func() -> void: _posts_dirty = true)
	mode.changed.connect(func() -> void: _posts_dirty = true)


## Number of post parts showing: one per flag and one per waypoint (for tests).
func post_marker_count() -> int:
	_rebuild_posts()
	return _post_nodes.get_child_count() if _post_nodes != null else 0


func _rebuild_posts() -> void:
	if _post_nodes == null or not _posts_dirty:
		return
	_posts_dirty = false
	for child: Node in _post_nodes.get_children():
		_post_nodes.remove_child(child)
		child.queue_free()
	for id: int in _post_registry.ids():
		var manned: bool = not _post_registry.units_of(id).is_empty()
		var color: Color = RING_COLOR if manned else MARKER_COLOR
		var cells: Array[Vector2i] = _post_registry.cells_of(id)
		if _post_registry.kind_of(id) == PostRegistry.GUARD:
			_add_flag(cells[0], color)
		else:
			for i: int in cells.size():
				_add_waypoint(cells[i], i + 1, color)
	var drawing: Array[Vector2i] = _post_mode.waypoints()
	for i: int in drawing.size():
		_add_waypoint(drawing[i], i + 1, Color(1.0, 1.0, 1.0))


func _add_flag(cell: Vector2i, color: Color) -> void:
	var group := Node3D.new()
	group.position = Vector3(cell.x + 0.5, _floor_top + LIFT, cell.y + 0.5)
	var pole := MeshInstance3D.new()
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.03
	pole_mesh.bottom_radius = 0.03
	pole_mesh.height = 1.1
	pole.mesh = pole_mesh
	pole.position = Vector3(0, 0.55, 0)
	pole.material_override = _material(Color(0.8, 0.8, 0.8), 1.0)
	group.add_child(pole)
	var flag := MeshInstance3D.new()
	var flag_mesh := BoxMesh.new()
	flag_mesh.size = Vector3(0.45, 0.28, 0.03)
	flag.mesh = flag_mesh
	flag.position = Vector3(0.24, 0.95, 0)
	flag.material_override = _material(color, 1.0)
	group.add_child(flag)
	_post_nodes.add_child(group)


func _add_waypoint(cell: Vector2i, number: int, color: Color) -> void:
	var group := Node3D.new()
	group.position = Vector3(cell.x + 0.5, _floor_top + LIFT, cell.y + 0.5)
	var disc := MeshInstance3D.new()
	disc.mesh = _disc_mesh
	disc.scale = Vector3(1.6, 1.0, 1.6)
	disc.material_override = _material(color, 0.9)
	group.add_child(disc)
	var label := Label3D.new()
	label.text = str(number)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.pixel_size = 0.012
	label.font_size = 48
	label.outline_size = 12
	label.modulate = color
	label.position = Vector3(0, 0.5, 0)
	group.add_child(label)
	_post_nodes.add_child(group)


## Number of selection rings showing (for tests).
func ring_count() -> int:
	return _rings.size()


## Number of order markers alive, fading ones included (for tests).
func marker_count() -> int:
	return _markers.size()


func _process(delta: float) -> void:
	if _command == null:
		return
	_update_badges()
	_update_queue_dots()
	_update_rings()
	_update_markers(delta)
	_rebuild_posts()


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


## Number of group badges showing (for tests).
func badge_count() -> int:
	return _badges.size()


## Number of queued-order dots showing (for tests).
func queue_dot_count() -> int:
	var shown: int = 0
	for dot: Sprite3D in _dots:
		shown += 1 if dot.visible else 0
	return shown


## A small billboard badge (group_badge_N.png) above each member of a saved group.
func _update_badges() -> void:
	var wanted: Dictionary = {}
	for n: int in range(1, GROUPS_MAX + 1):
		for id: int in _command.group_ids(n):
			if not wanted.has(id):
				wanted[id] = n
	for id: int in _badges.keys():
		var badge: Sprite3D = _badges[id]
		if not wanted.has(id) or badge.get_meta("group") != wanted[id]:
			badge.queue_free()
			_badges.erase(id)
	for id: int in wanted:
		if not _badges.has(id):
			var badge := _billboard(ICON_DIR + "group_badge_%d.png" % int(wanted[id]), BADGE_PIXEL)
			badge.set_meta("group", wanted[id])
			add_child(badge)
			_badges[id] = badge
		var at: Vector2 = _staff.position_of(id)
		(_badges[id] as Sprite3D).position = Vector3(at.x + 0.5, _floor_top + 1.5, at.y + 0.5)


## A dot at the target of every queued order behind the front one (Shift-appended).
func _update_queue_dots() -> void:
	var cells: Array[Vector2i] = []
	var runner: OrderRunner = _staff.orders()
	if runner != null:
		for id: int in runner.ordered_ids():
			var orders: Array[Order] = runner.queue_of(id).orders
			for i: int in range(1, orders.size()):
				if orders[i].cell != GridMath.INVALID_CELL:
					cells.append(orders[i].cell)
	while _dots.size() < cells.size():
		var dot: Sprite3D = _billboard(ICON_DIR + "queue_dot.png", BADGE_PIXEL)
		add_child(dot)
		_dots.append(dot)
	for i: int in _dots.size():
		_dots[i].visible = i < cells.size()
		if i < cells.size():
			_dots[i].position = Vector3(cells[i].x + 0.5, _floor_top + 0.35, cells[i].y + 0.5)


func _billboard(path: String, pixel: float) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = load(path) as Texture2D
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.no_depth_test = true
	sprite.pixel_size = pixel
	sprite.shaded = false
	return sprite

class_name BarrierView
extends Node3D
## Draws every BarrierRecord on its cell edge (design/walls-and-doors.md 1, 3.7).
## Uses the real glb per tier and state where one exists, else a grey box tinted
## by tier. Foundations are translucent ghost slabs. A Locked door carries an
## "L" badge, a Sealed door a dark bar. Pieces turn to the edge axis (models
## run along X). Wall height in the view comes from defences.json
## `view_wall_height` (the models are 2.6 m tall and are scaled down to it).

const MODEL_WALL_HEIGHT := 2.6
const THICK := 0.14
const WALL_MODELS := {
	&"timber_partition": "timber", &"brick_wall": "brick",
	&"reinforced_stone": "reinforced", &"vault_wall": "vault",
}
const WALL_TINT := {
	&"timber_partition": Color(0.55, 0.4, 0.25), &"brick_wall": Color(0.55, 0.3, 0.25),
	&"reinforced_stone": Color(0.45, 0.5, 0.58), &"vault_wall": Color(0.25, 0.4, 0.35),
}
const DOOR_TINT := {
	&"normal": Color(0.45, 0.3, 0.15), &"secure": Color(0.5, 0.52, 0.56),
	&"vault": Color(0.2, 0.5, 0.3), &"double": Color(0.5, 0.35, 0.2), &"hidden": Color(0.4, 0.4, 0.45),
}
const GHOST_OK := Color(0.2, 0.8, 0.8, 0.45)
const GHOST_BAD := Color(0.9, 0.2, 0.2, 0.45)

var _registry: BarrierRegistry
var _catalog: BarrierCatalog
var _floor_top: float = 0.0
var _badges: Dictionary = {"locked": "L", "sealed": "X"}
var _nodes: Dictionary = {} # barrier id -> Node3D
var _preview: Node3D


## Binds the registry and draws existing and later barriers.
func bind(registry: BarrierRegistry, catalog: BarrierCatalog, floor_top: float, badges: Dictionary = {}) -> void:
	_registry = registry
	_catalog = catalog
	_floor_top = floor_top
	for key: String in badges:
		_badges[key] = String(badges[key])
	registry.barrier_added.connect(_redraw)
	registry.barrier_removed.connect(_on_removed)
	registry.barrier_state_changed.connect(func(id: int, _o: StringName, _n: StringName) -> void: _redraw(id))
	registry.door_mode_changed.connect(func(id: int, _o: StringName, _n: StringName, _s: StringName) -> void: _redraw(id))
	for rec: BarrierRecord in registry.all():
		_redraw(rec.id)


## Node drawing a barrier, or null (tests).
func piece_node(id: int) -> Node3D:
	return _nodes.get(id)


## Number of barrier nodes (tests).
func piece_count() -> int:
	return _nodes.size()


## Glb path for a record, or "" when the art does not exist (placeholder box then).
static func model_path(rec: BarrierRecord) -> String:
	var path: String = ""
	if rec.state == BarrierRecord.STATE_FOUNDATION:
		return ""
	if not rec.is_door():
		var stem: String = String(WALL_MODELS.get(rec.tier, ""))
		var shape: String = "rubble" if rec.state == BarrierRecord.STATE_RUBBLE else "straight"
		path = "res://assets/models/walls/wall_%s_%s.glb" % [stem, shape]
	else:
		var variant: String = "closed"
		if rec.state == BarrierRecord.STATE_BROKEN:
			variant = "broken"
		elif rec.mode == BarrierRecord.MODE_SEALED:
			variant = "sealed"
		elif rec.state == BarrierRecord.STATE_OPEN:
			variant = "open"
		match rec.tier:
			&"normal":
				path = "res://assets/models/doors/door_%s.glb" % variant if variant in ["closed", "open", "sealed"] else "res://assets/models/doors/door_normal_broken.glb"
			&"secure", &"vault":
				path = "res://assets/models/doors/door_%s_%s.glb" % [rec.tier, variant]
			&"double":
				path = "res://assets/models/doors/door_double_leaf_%s.glb" % variant
			&"hidden":
				path = "res://assets/models/doors/hidden_door_frame_%s.glb" % ("open" if variant == "open" else "closed")
	return path if ResourceLoader.exists(path) else ""


## Ghost boxes for the placement preview (edges as EdgeMath edges).
func show_preview(edges: Array[Vector3i], ok: bool) -> void:
	hide_preview()
	_preview = Node3D.new()
	_preview.name = "BarrierPreview"
	add_child(_preview)
	for e: Vector3i in edges:
		var a: Vector2i = EdgeMath.cell_a(e)
		var b: Vector2i = EdgeMath.cell_b(e)
		var node: Node3D = _slab(a, b, 0.5, GHOST_OK if ok else GHOST_BAD)
		_preview.add_child(node)


func hide_preview() -> void:
	if _preview != null:
		remove_child(_preview)
		_preview.queue_free()
		_preview = null


func _on_removed(id: int) -> void:
	var node: Node3D = _nodes.get(id)
	if node != null:
		_nodes.erase(id)
		remove_child(node)
		node.queue_free()


func _redraw(id: int) -> void:
	_on_removed(id)
	var rec: BarrierRecord = _registry.get_record(id)
	if rec == null:
		return
	var root: Node3D = _build(rec)
	_nodes[id] = root
	add_child(root)


func _wall_height() -> float:
	return _catalog.view_wall_height


func _build(rec: BarrierRecord) -> Node3D:
	var height: float = _wall_height()
	var root: Node3D
	if rec.state == BarrierRecord.STATE_FOUNDATION:
		root = _slab(rec.cell_a, rec.cell_b, 0.12, Color(0.3, 0.75, 0.75, 0.5))
		root.set_meta("ghost", true)
	else:
		root = Node3D.new()
		_place(root, rec.cell_a, rec.cell_b)
		var path: String = model_path(rec)
		var scene: PackedScene = load(path) as PackedScene if path != "" else null
		if scene != null:
			var model: Node3D = scene.instantiate() as Node3D
			model.scale = Vector3(1.0, height / MODEL_WALL_HEIGHT, 1.0)
			root.add_child(model)
		else:
			root.add_child(_placeholder(rec, height))
		if rec.is_door():
			_add_badges(root, rec, height)
	root.name = "Barrier%d" % rec.id
	root.set_meta("tier", rec.tier)
	return root


func _place(node: Node3D, a: Vector2i, b: Vector2i) -> void:
	var mid := Vector2((a.x + b.x) * 0.5 + 0.5, (a.y + b.y) * 0.5 + 0.5)
	node.position = Vector3(mid.x, _floor_top, mid.y)
	node.rotation.y = PI * 0.5 if a.x != b.x else 0.0


func _slab(a: Vector2i, b: Vector2i, h: float, color: Color) -> Node3D:
	var root := Node3D.new()
	_place(root, a, b)
	root.add_child(_box(Vector3(1.0, h, THICK * 1.5), Vector3(0.0, h * 0.5, 0.0), color))
	return root


func _placeholder(rec: BarrierRecord, height: float) -> Node3D:
	var holder := Node3D.new()
	var tint: Color = DOOR_TINT.get(rec.tier, Color.GRAY) if rec.is_door() else WALL_TINT.get(rec.tier, Color.GRAY)
	if rec.state == BarrierRecord.STATE_RUBBLE or rec.state == BarrierRecord.STATE_BROKEN:
		holder.add_child(_box(Vector3(1.0, 0.25, THICK * 1.5), Vector3(0.0, 0.125, 0.0), tint.darkened(0.4)))
	elif rec.is_door() and rec.state == BarrierRecord.STATE_OPEN:
		holder.add_child(_box(Vector3(0.15, height, THICK), Vector3(0.42, height * 0.5, 0.0), tint))
	else:
		holder.add_child(_box(Vector3(1.0, height, THICK), Vector3(0.0, height * 0.5, 0.0), tint))
	return holder


func _add_badges(root: Node3D, rec: BarrierRecord, height: float) -> void:
	if rec.mode == BarrierRecord.MODE_SEALED:
		root.add_child(_box(Vector3(1.05, 0.12, THICK * 2.0), Vector3(0.0, height * 0.5, 0.0), Color(0.12, 0.1, 0.1)))
		root.add_child(_label(String(_badges["sealed"]), height + 0.25))
	elif rec.mode == BarrierRecord.MODE_LOCKED:
		root.add_child(_label(String(_badges["locked"]), height + 0.25))


func _label(text: String, y: float) -> Label3D:
	var label := Label3D.new()
	label.name = "Badge"
	label.text = text
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(0.0, y, 0.0)
	label.pixel_size = 0.01
	label.font_size = 48
	label.modulate = Color(0.95, 0.7, 0.2)
	return label


func _box(size: Vector3, offset: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = offset
	return instance

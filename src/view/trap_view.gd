class_name TrapView
extends Node3D
## Draws every trap on its cell (design/m45-intruders-and-command.md section 5,
## story M45-S04): trap_<kind>_armed.glb, or trap_<kind>_sprung.glb for a sprung
## net. A foundation (not yet built) shows the armed model semi-transparent.
## A bell that rang stays drawn as armed. Also draws the green/red placement
## ghost for the TRAP tool. Updates on the registry signals only.

const MODEL_PATH := "res://assets/models/traps/trap_%s_%s.glb"
const GHOST_OK := Color(0.2, 0.85, 0.3, 0.5)
const GHOST_BAD := Color(0.9, 0.2, 0.2, 0.5)
const FOUNDATION_ALPHA := 0.45

var _registry: TrapRegistry
var _floor_top: float = 0.0
var _nodes: Dictionary = {} # Vector2i -> Node3D
var _preview: Node3D


## Binds the registry and draws existing and later traps.
func bind(registry: TrapRegistry, floor_top: float) -> void:
	_registry = registry
	_floor_top = floor_top
	registry.trap_added.connect(func(cell: Vector2i, _k: StringName) -> void: _redraw(cell))
	registry.trap_removed.connect(_erase)
	registry.trap_built.connect(_redraw)
	registry.trap_sprung.connect(_redraw)
	registry.trap_reset.connect(_redraw)
	for cell: Vector2i in registry.cells():
		_redraw(cell)


## Number of trap nodes (tests).
func trap_count() -> int:
	return _nodes.size()


## Node drawing the trap on a cell, or null (tests).
func trap_node(cell: Vector2i) -> Node3D:
	return _nodes.get(cell)


## Model variant shown for a trap: "armed" or "sprung".
func variant_at(cell: Vector2i) -> String:
	return "sprung" if _registry.is_sprung(cell) else "armed"


## Green or red ghost of a trap of `kind` on `cell` (TrapController preview signal).
func show_preview(kind: StringName, cell: Vector2i, ok: bool, _text: String = "") -> void:
	hide_preview()
	_preview = _model(kind, "armed", GHOST_OK if ok else GHOST_BAD)
	_preview.name = "TrapPreview"
	_place(_preview, cell)
	add_child(_preview)


func hide_preview() -> void:
	if _preview != null:
		remove_child(_preview)
		_preview.queue_free()
		_preview = null


func _erase(cell: Vector2i) -> void:
	var node: Node3D = _nodes.get(cell)
	if node != null:
		_nodes.erase(cell)
		remove_child(node)
		node.queue_free()


func _redraw(cell: Vector2i) -> void:
	_erase(cell)
	if not _registry.has_trap(cell):
		return
	var kind: StringName = _registry.kind_at(cell)
	var tint: Color = Color(1, 1, 1, FOUNDATION_ALPHA) if not _registry.is_built(cell) else Color(0, 0, 0, 0)
	var node: Node3D = _model(kind, variant_at(cell), tint)
	node.name = "Trap_%d_%d" % [cell.x, cell.y]
	node.set_meta("kind", kind)
	node.set_meta("built", _registry.is_built(cell))
	_place(node, cell)
	_nodes[cell] = node
	add_child(node)


func _place(node: Node3D, cell: Vector2i) -> void:
	node.position = Vector3(cell.x + 0.5, _floor_top, cell.y + 0.5)


## The glb (or a flat placeholder box) for a kind and variant. A tint with alpha > 0
## overrides every surface with a translucent colour (ghosts and foundations).
func _model(kind: StringName, variant: String, tint: Color) -> Node3D:
	var root := Node3D.new()
	var path: String = MODEL_PATH % [kind, variant]
	var scene: PackedScene = load(path) as PackedScene if ResourceLoader.exists(path) else null
	if scene != null:
		root.add_child(scene.instantiate())
	else:
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.7, 0.1, 0.7)
		var box := MeshInstance3D.new()
		box.mesh = mesh
		box.position.y = 0.05
		root.add_child(box)
	if tint.a > 0.0:
		var material := StandardMaterial3D.new()
		material.albedo_color = tint
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_override(root, material)
	return root


func _override(node: Node, material: Material) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).material_override = material
	for child: Node in node.get_children():
		_override(child, material)

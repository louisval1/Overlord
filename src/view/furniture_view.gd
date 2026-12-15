class_name FurnitureView
extends Node3D
## Draws every PlacedFurniture from its piece glb and the placement ghost
## (design/zones-and-furniture.md sections 2-3).
##
## Each glb is authored centred on its footprint with the ground at y = 0, so a
## piece sits at the footprint centre with scale 1 (no stretching: a glb that is
## a little smaller or larger than its footprint is left as authored).
## Rotation r (0-3) turns the model r quarter turns clockwise seen from above
## (-90 degrees about Y each); the footprint w x d swaps on odd r.
## Unbuilt pieces are a translucent tinted ghost; built pieces are solid.

var _registry: FurnitureRegistry
var _catalog: FurnitureCatalog
var _floor_top: float = 0.0
## Callable(room_id: int) -> Material (soot overlay) or null.
var _overlay_for: Callable
var _look: Dictionary = {}
## Item id -> its Node3D.
var _nodes: Dictionary = {}
var _preview: Node3D
var _preview_piece: StringName = &""
var _preview_ok: bool = true


## Binds the registry and starts drawing: existing items now, later ones by signal.
func bind(registry: FurnitureRegistry, catalog: FurnitureCatalog, floor_top: float, overlay_for: Callable) -> void:
	_registry = registry
	_catalog = catalog
	_floor_top = floor_top
	_overlay_for = overlay_for
	registry.furniture_added.connect(_on_added)
	registry.furniture_removed.connect(_on_removed)
	registry.furniture_built.connect(_on_built)
	for item: PlacedFurniture in registry.all():
		_on_added(item)


## Sets the ghost and preview look (keys of construction_look.json, parsed).
func set_look(look: Dictionary) -> void:
	_look = look
	for id: int in _nodes:
		var item: PlacedFurniture = _registry.get_item(id)
		if item != null:
			_apply_state(_nodes[id], item.built)


## Centre of a footprint rect in world space, resting on the floor.
func footprint_centre(rect: Rect2i) -> Vector3:
	return Vector3(rect.position.x + rect.size.x * 0.5, _floor_top, rect.position.y + rect.size.y * 0.5)


## The Node3D drawing an item, or null (for tests).
func item_node(item_id: int) -> Node3D:
	return _nodes.get(item_id)


## Number of pieces drawn (for tests).
func item_count() -> int:
	return _nodes.size()


## Whether an item is drawn as a ghost (for tests).
func item_is_ghost(item_id: int) -> bool:
	var node: Node3D = _nodes.get(item_id)
	return node != null and bool(node.get_meta("ghost", false))


## Whether every mesh of an item carries the dark overlay (for tests).
func item_has_dark_overlay(item_id: int) -> bool:
	var node: Node3D = _nodes.get(item_id)
	if node == null:
		return false
	var meshes: Array[MeshInstance3D] = _meshes_under(node)
	for m: MeshInstance3D in meshes:
		if m.material_overlay == null:
			return false
	return not meshes.is_empty()


## Shows the placement ghost; green when ok, red when not.
func show_preview(piece_id: StringName, origin: Vector2i, rotation: int, ok: bool) -> void:
	var piece: FurniturePiece = _catalog.get_piece(piece_id) if _catalog != null else null
	if piece == null:
		hide_preview()
		return
	if _preview == null or _preview_piece != piece_id:
		if _preview != null:
			remove_child(_preview)
			_preview.queue_free()
			_preview = null
		_preview = _instantiate(piece)
		if _preview == null:
			return
		_preview.name = "PlacementGhost"
		_preview_piece = piece_id
		_preview_ok = not ok
		add_child(_preview)
	var rect := Rect2i(origin, FurnitureFootprint.size_for(piece.size, rotation))
	_preview.position = footprint_centre(rect)
	_preview.rotation = Vector3(0.0, _yaw(rotation), 0.0)
	if ok != _preview_ok:
		_preview_ok = ok
		var key: String = "preview_ok_tint" if ok else "preview_bad_tint"
		_tint(_preview, _look.get(key, Color.RED), float(_look.get("preview_alpha", 0.55)))
	_preview.visible = true


## Hides the placement ghost.
func hide_preview() -> void:
	if _preview != null:
		_preview.visible = false


## Whether the placement ghost shows (for tests).
func is_preview_visible() -> bool:
	return _preview != null and _preview.visible


## The placement ghost node (for tests), or null.
func preview_node() -> Node3D:
	return _preview


## Whether the placement ghost is tinted as allowed (for tests).
func preview_is_ok() -> bool:
	return _preview_ok


## The tint colour currently on the ghost's first surface (for tests).
func preview_color() -> Color:
	if _preview == null:
		return Color(0, 0, 0, 0)
	for m: MeshInstance3D in _meshes_under(_preview):
		var mat := m.material_override as StandardMaterial3D
		if mat != null:
			return mat.albedo_color
	return Color(0, 0, 0, 0)


## Sets (or clears, with null) the soot overlay on every piece in a room.
func set_room_overlay(room_id: int, overlay: Material) -> void:
	for id: int in _nodes:
		var item: PlacedFurniture = _registry.get_item(id)
		if item != null and item.room_id == room_id:
			for m: MeshInstance3D in _meshes_under(_nodes[id]):
				m.material_overlay = overlay


static func _yaw(rotation: int) -> float:
	return -float(FurnitureFootprint.norm(rotation)) * PI * 0.5


func _instantiate(piece: FurniturePiece) -> Node3D:
	if piece.glb.is_empty() or not ResourceLoader.exists(piece.glb):
		return null
	var scene := load(piece.glb) as PackedScene
	return scene.instantiate() as Node3D if scene != null else null


func _on_added(item: PlacedFurniture) -> void:
	if _nodes.has(item.id):
		return
	var piece: FurniturePiece = _catalog.get_piece(item.piece_id)
	if piece == null:
		return
	var node: Node3D = _instantiate(piece)
	if node == null:
		return
	node.name = "Furniture_%d" % item.id
	node.position = footprint_centre(item.rect())
	node.rotation = Vector3(0.0, _yaw(item.rotation), 0.0)
	add_child(node)
	_nodes[item.id] = node
	_apply_state(node, item.built)
	if _overlay_for.is_valid():
		var overlay: Material = _overlay_for.call(item.room_id)
		if overlay != null:
			for m: MeshInstance3D in _meshes_under(node):
				m.material_overlay = overlay


func _on_removed(item: PlacedFurniture) -> void:
	var node: Node3D = _nodes.get(item.id)
	if node == null:
		return
	_nodes.erase(item.id)
	remove_child(node)
	node.queue_free()


func _on_built(item: PlacedFurniture) -> void:
	var node: Node3D = _nodes.get(item.id)
	if node != null:
		_apply_state(node, true)


## Ghost (translucent tint) while unbuilt, solid glb materials once built.
func _apply_state(node: Node3D, built: bool) -> void:
	node.set_meta("ghost", not built)
	if built:
		for m: MeshInstance3D in _meshes_under(node):
			m.material_override = null
	else:
		_tint(node, _look.get("ghost_tint", Color(0.79, 0.65, 0.42)), float(_look.get("ghost_alpha", 0.45)))


func _tint(node: Node3D, color: Color, alpha: float) -> void:
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(color, alpha)
	material.roughness = 0.9
	for m: MeshInstance3D in _meshes_under(node):
		m.material_override = material


func _meshes_under(root: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if root is MeshInstance3D:
		out.append(root as MeshInstance3D)
	for child: Node in root.get_children():
		out.append_array(_meshes_under(child))
	return out

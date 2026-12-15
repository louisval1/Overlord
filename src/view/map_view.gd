class_name MapView
extends Node3D
## Draws a MapData as placeholder blocks: one MultiMesh per tile kind, so the
## whole 64x64 map costs one draw call per kind. Also owns the hover and
## selection markers.

## Gap left between floor tiles so the grid reads (metres).
const FLOOR_INSET: float = 0.04
## Smaller gap between rock blocks: dark seams show individual tiles.
const ROCK_INSET: float = 0.03
## Lift of markers above a block's top face to avoid z-fighting (metres).
const MARKER_LIFT: float = 0.02
## Opacity of the drag rectangle preview.
const DRAG_ALPHA: float = 0.4

## Kind id -> its MultiMeshInstance3D layer (absent when no cell has the kind).
var _layers: Dictionary = {}
var _map: MapData
var _catalog: TileCatalog
var _hover_marker: MeshInstance3D
var _select_marker: MeshInstance3D
var _drag_preview: MeshInstance3D
var _hover_cell := GridMath.INVALID_CELL
var _selected_cell := GridMath.INVALID_CELL


## Builds the meshes for a map and follows its cell_changed signal so later
## edits redraw only the layers of the two kinds involved.
func build(map: MapData, catalog: TileCatalog, hover_color: Color, select_color: Color) -> void:
	if _map != null and _map.cell_changed.is_connected(_on_cell_changed):
		_map.cell_changed.disconnect(_on_cell_changed)
	_map = map
	_catalog = catalog
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_layers.clear()
	for kind: StringName in catalog.kind_ids():
		_rebuild_layer(kind)
	_hover_marker = _make_marker(hover_color, 0.35)
	_select_marker = _make_marker(select_color, 0.55)
	_drag_preview = _make_marker(UiPalette.AMBER, DRAG_ALPHA)
	_map.cell_changed.connect(_on_cell_changed)


## Number of block instances currently drawn for a kind (0 if none).
func layer_instance_count(kind: StringName) -> int:
	var layer: MultiMeshInstance3D = _layers.get(kind)
	return 0 if layer == null else layer.multimesh.instance_count


## The MultiMeshInstance3D drawing a kind, or null (for tests).
func layer_node(kind: StringName) -> MultiMeshInstance3D:
	return _layers.get(kind)


## Moves the hover marker to a cell, or hides it for GridMath.INVALID_CELL.
## The hover marker hides over the selected cell so the selection colour reads.
func show_hover(cell: Vector2i) -> void:
	_hover_cell = cell
	_place_marker(_hover_marker, GridMath.INVALID_CELL if cell == _selected_cell else cell)


## Moves the selection marker to a cell, or hides it for GridMath.INVALID_CELL.
func show_selection(cell: Vector2i) -> void:
	_selected_cell = cell
	_place_marker(_select_marker, cell)
	show_hover(_hover_cell)


## Shows the translucent drag rectangle at rock-top height: amber when at
## least one cell can be dug, red when none can. Never takes mouse input.
func show_drag_preview(rect: Rect2i, has_diggable: bool) -> void:
	if _drag_preview == null or rect.size.x <= 0 or rect.size.y <= 0:
		hide_drag_preview()
		return
	var mesh := _drag_preview.mesh as BoxMesh
	mesh.size = Vector3(rect.size.x, 0.04, rect.size.y)
	(mesh.material as StandardMaterial3D).albedo_color = Color(UiPalette.AMBER if has_diggable else UiPalette.SIGNAL_RED, DRAG_ALPHA)
	_drag_preview.position = Vector3(rect.position.x + rect.size.x * 0.5, _rock_top() + MARKER_LIFT * 2.0, rect.position.y + rect.size.y * 0.5)
	_drag_preview.visible = true


## Hides the drag rectangle.
func hide_drag_preview() -> void:
	if _drag_preview != null:
		_drag_preview.visible = false


## Whether the drag preview is showing (for tests).
func is_drag_preview_visible() -> bool:
	return _drag_preview != null and _drag_preview.visible


## The drag preview node (for tests).
func drag_preview_node() -> MeshInstance3D:
	return _drag_preview


## Height of the tallest solid block in the catalog.
func _rock_top() -> float:
	var top: float = 0.0
	for kind: StringName in _catalog.kind_ids():
		if _catalog.is_solid(kind):
			top = maxf(top, _catalog.height_of(kind))
	return top


func _on_cell_changed(cell: Vector2i, old_kind: StringName, new_kind: StringName) -> void:
	_rebuild_layer(old_kind)
	_rebuild_layer(new_kind)
	if cell == _hover_cell:
		_place_marker(_hover_marker, GridMath.INVALID_CELL if cell == _selected_cell else cell)
	if cell == _selected_cell:
		_place_marker(_select_marker, cell)


## Replaces one kind's layer: the old node leaves the tree at once (so the
## new one keeps the clean name) and is freed afterwards.
func _rebuild_layer(kind: StringName) -> void:
	var old: MultiMeshInstance3D = _layers.get(kind)
	if old != null:
		remove_child(old)
		old.queue_free()
		_layers.erase(kind)
	_add_kind_layer(kind)


func _add_kind_layer(kind: StringName) -> void:
	var cells: Array[Vector2i] = []
	for y: int in _map.height:
		for x: int in _map.width:
			if _map.get_kind(Vector2i(x, y)) == kind:
				cells.append(Vector2i(x, y))
	if cells.is_empty():
		return
	var block_height: float = _catalog.height_of(kind)
	var footprint: float = 1.0 - (ROCK_INSET if _catalog.is_solid(kind) else FLOOR_INSET)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(footprint, block_height, footprint)
	var material := StandardMaterial3D.new()
	material.albedo_color = _catalog.color_of(kind)
	material.roughness = 0.9
	mesh.material = material
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = cells.size()
	for i: int in cells.size():
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, GridMath.cell_to_world(cells[i], block_height * 0.5)))
	var instance := MultiMeshInstance3D.new()
	instance.name = "Layer_%s" % kind
	instance.multimesh = multimesh
	add_child(instance)
	_layers[kind] = instance


func _make_marker(color: Color, alpha: float) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.02, 0.04, 1.02)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(color, alpha)
	mesh.material = material
	var marker := MeshInstance3D.new()
	marker.mesh = mesh
	marker.visible = false
	add_child(marker)
	return marker


func _place_marker(marker: MeshInstance3D, cell: Vector2i) -> void:
	if marker == null:
		return
	if cell == GridMath.INVALID_CELL or not _map.in_bounds(cell):
		marker.visible = false
		return
	var top: float = _catalog.height_of(_map.get_kind(cell))
	marker.position = GridMath.cell_to_world(cell, top + MARKER_LIFT)
	marker.visible = true

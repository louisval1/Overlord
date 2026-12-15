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
## Room placeholder slab: thickness and edge gap (metres).
const ROOM_SLAB_HEIGHT: float = 0.06
const ROOM_INSET: float = 0.06
## Opacity of the room placement preview and of its bad-cell overlay.
const PLACE_ALPHA: float = 0.45
const BAD_CELL_ALPHA: float = 0.7

## Kind id -> its MultiMeshInstance3D layer (absent when no cell has the kind).
var _layers: Dictionary = {}
var _map: MapData
var _catalog: TileCatalog
var _hover_marker: MeshInstance3D
var _select_marker: MeshInstance3D
var _drag_preview: MeshInstance3D
var _place_preview: MeshInstance3D
var _bad_cells: MultiMeshInstance3D
var _room_catalog: RoomCatalog
var _registry: RoomRegistry
## Room id -> its Node3D (slab + name label).
var _room_nodes: Dictionary = {}
var _lamp_oil: LampOil
var _dark_tint: float = 0.85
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
	_place_preview = _make_marker(UiPalette.TEAL, PLACE_ALPHA)
	_place_preview.name = "PlacePreview"
	_bad_cells = _make_bad_cells()
	_room_nodes.clear()
	_map.cell_changed.connect(_on_cell_changed)
	if _registry != null:
		_draw_existing_rooms()


## Draws every room in the registry as a coloured slab with its name, and
## follows the registry so later placements and removals update the view.
## Call after build(); rebuilding the map re-draws the rooms.
func bind_rooms(registry: RoomRegistry, room_catalog: RoomCatalog) -> void:
	if _registry != null:
		_registry.room_added.disconnect(_on_room_added)
		_registry.room_removed.disconnect(_on_room_removed)
	_registry = registry
	_room_catalog = room_catalog
	_registry.room_added.connect(_on_room_added)
	_registry.room_removed.connect(_on_room_removed)
	_draw_existing_rooms()


## Number of room placeholders currently drawn (for tests).
func room_node_count() -> int:
	return _room_nodes.size()


## The Node3D drawing a room, or null (for tests).
func room_node(room_id: int) -> Node3D:
	return _room_nodes.get(room_id)


## Shows the translucent placement rectangle: teal when the result is ok,
## red when not, with the offending cells (undug / occupied) in stronger red.
## Never takes mouse input.
func show_place_preview(rect: Rect2i, result: PlacementResult) -> void:
	if _place_preview == null or rect.size.x <= 0 or rect.size.y <= 0:
		hide_place_preview()
		return
	var top: float = 0.0
	for y: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			if _map.in_bounds(Vector2i(x, y)):
				top = maxf(top, _catalog.height_of(_map.get_kind(Vector2i(x, y))))
	var mesh := _place_preview.mesh as BoxMesh
	mesh.size = Vector3(rect.size.x, 0.04, rect.size.y)
	(mesh.material as StandardMaterial3D).albedo_color = Color(UiPalette.TEAL if result.ok else UiPalette.SIGNAL_RED, PLACE_ALPHA)
	_place_preview.position = Vector3(rect.position.x + rect.size.x * 0.5, top + MARKER_LIFT * 3.0, rect.position.y + rect.size.y * 0.5)
	_place_preview.visible = true
	var cells: Array[Vector2i] = []
	for cell: Vector2i in result.bad_cells:
		if _map.in_bounds(cell):
			cells.append(cell)
	var multimesh: MultiMesh = _bad_cells.multimesh
	multimesh.instance_count = cells.size()
	for i: int in cells.size():
		var cell_top: float = _catalog.height_of(_map.get_kind(cells[i]))
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, GridMath.cell_to_world(cells[i], cell_top + MARKER_LIFT * 4.0)))
	_bad_cells.visible = not cells.is_empty()


## Hides the placement preview and its bad-cell overlay.
func hide_place_preview() -> void:
	if _place_preview != null:
		_place_preview.visible = false
	if _bad_cells != null:
		_bad_cells.visible = false


## Whether the placement preview is showing (for tests).
func is_place_preview_visible() -> bool:
	return _place_preview != null and _place_preview.visible


## The placement preview node (for tests).
func place_preview_node() -> MeshInstance3D:
	return _place_preview


## Number of bad cells currently highlighted (for tests).
func bad_cell_count() -> int:
	return _bad_cells.multimesh.instance_count if _bad_cells != null and _bad_cells.visible else 0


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


## Shows the drag rectangle as the clear variant: red-tinted, same node and
## height as the dig preview. Never takes mouse input.
func show_clear_preview(rect: Rect2i) -> void:
	show_drag_preview(rect, false)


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


func _make_bad_cells() -> MultiMeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.9, 0.04, 0.9)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(UiPalette.SIGNAL_RED, BAD_CELL_ALPHA)
	mesh.material = material
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = 0
	var instance := MultiMeshInstance3D.new()
	instance.name = "PlaceBadCells"
	instance.multimesh = multimesh
	instance.visible = false
	add_child(instance)
	return instance


func _draw_existing_rooms() -> void:
	for room: PlacedRoom in _registry.rooms():
		_on_room_added(room)


func _on_room_added(room: PlacedRoom) -> void:
	if _room_nodes.has(room.id):
		return
	var node := Node3D.new()
	node.name = "Room_%d" % room.id
	var area: Rect2i = room.rect
	var centre := Vector3(area.position.x + area.size.x * 0.5, 0.0, area.position.y + area.size.y * 0.5)
	var floor_top: float = _floor_top()
	var slab := MeshInstance3D.new()
	slab.name = "Slab"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(area.size.x - ROOM_INSET, ROOM_SLAB_HEIGHT, area.size.y - ROOM_INSET)
	var material := StandardMaterial3D.new()
	# Unshaded so the colours read as authored in rooms.json; the teal work
	# light otherwise washes the slabs out.
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = _room_catalog.color_of(room.type_id)
	mesh.material = material
	slab.mesh = mesh
	slab.position = centre + Vector3(0.0, floor_top + ROOM_SLAB_HEIGHT * 0.5, 0.0)
	node.add_child(slab)
	var label := Label3D.new()
	label.name = "Name"
	label.text = _room_catalog.display_name(room.type_id)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.008
	label.font_size = 48
	label.outline_size = 12
	label.outline_modulate = UiPalette.CHARCOAL
	label.modulate = UiPalette.TEXT
	label.position = centre + Vector3(0.0, floor_top + 0.45, 0.0)
	node.add_child(label)
	add_child(node)
	_room_nodes[room.id] = node
	if _lamp_oil != null:
		_apply_tint(room)


## Tints dark rooms toward soot black (`amount` 0-1) and restores them when
## relit. Call after bind_rooms().
func bind_dark(lamp_oil: LampOil, amount: float) -> void:
	_lamp_oil = lamp_oil
	_dark_tint = clampf(amount, 0.0, 1.0)
	lamp_oil.room_darkened.connect(_on_room_dark_changed)
	lamp_oil.room_relit.connect(_on_room_dark_changed)
	for room: PlacedRoom in _registry.rooms():
		_apply_tint(room)


## Current slab colour of a room (for tests); transparent black if none.
func room_slab_color(room_id: int) -> Color:
	var node: Node3D = _room_nodes.get(room_id)
	if node == null:
		return Color(0, 0, 0, 0)
	var slab := node.get_node("Slab") as MeshInstance3D
	return ((slab.mesh as BoxMesh).material as StandardMaterial3D).albedo_color


func _on_room_dark_changed(room: PlacedRoom) -> void:
	_apply_tint(room)


func _apply_tint(room: PlacedRoom) -> void:
	var node: Node3D = _room_nodes.get(room.id)
	if node == null:
		return
	var base: Color = _room_catalog.color_of(room.type_id)
	var slab := node.get_node("Slab") as MeshInstance3D
	((slab.mesh as BoxMesh).material as StandardMaterial3D).albedo_color = base.lerp(UiPalette.SOOT, _dark_tint) if room.is_dark else base


func _on_room_removed(room: PlacedRoom) -> void:
	var node: Node3D = _room_nodes.get(room.id)
	if node == null:
		return
	_room_nodes.erase(room.id)
	remove_child(node)
	node.queue_free()


## Top height of the floor kind (the first non-solid kind in the catalog).
func _floor_top() -> float:
	for kind: StringName in _catalog.kind_ids():
		if not _catalog.is_solid(kind):
			return _catalog.height_of(kind)
	return 0.0

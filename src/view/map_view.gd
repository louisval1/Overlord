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
## Foundation look (assets/data/construction_look.json).
var _look: Dictionary = {}
var _selected_cell := GridMath.INVALID_CELL
## Draws placed furniture and the placement ghost (null until bind_furniture).
var _furniture_view: FurnitureView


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
		_registry.room_completed.disconnect(_on_room_completed)
		_registry.room_added.disconnect(_on_room_added)
		_registry.room_removed.disconnect(_on_room_removed)
	_registry = registry
	_room_catalog = room_catalog
	_registry.room_added.connect(_on_room_added)
	_registry.room_removed.connect(_on_room_removed)
	_registry.room_completed.connect(_on_room_completed)
	if _look.is_empty():
		load_look()
	_draw_existing_rooms()


## Draws every placed piece from its glb and follows the registry; the
## placement ghost is driven by show_furniture_preview(). Call after
## bind_rooms() (it needs the room registry for dark zones).
func bind_furniture(furniture: FurnitureRegistry, furniture_catalog: FurnitureCatalog) -> void:
	if _furniture_view != null:
		remove_child(_furniture_view)
		_furniture_view.queue_free()
	if _look.is_empty():
		load_look()
	_furniture_view = FurnitureView.new()
	_furniture_view.name = "Furniture"
	add_child(_furniture_view)
	_furniture_view.bind(furniture, furniture_catalog, _floor_top(), _overlay_for_room)
	_furniture_view.set_look(_look)


## The furniture view (for tests), or null.
func furniture_view() -> FurnitureView:
	return _furniture_view


## Shows the piece ghost at an origin cell: green when result.ok, red when not.
func show_furniture_preview(piece_id: StringName, origin: Vector2i, rotation: int, result: FurnitureResult) -> void:
	if _furniture_view != null:
		_furniture_view.show_preview(piece_id, origin, rotation, result.ok)


## Hides the piece ghost.
func hide_furniture_preview() -> void:
	if _furniture_view != null:
		_furniture_view.hide_preview()


## Loads the foundation look from a JSON file (alpha, tint, label). Missing or
## malformed files fall back to built-in defaults so a foundation still reads.
func load_look(path: String = "res://assets/data/construction_look.json") -> void:
	var parsed: Variant = null
	if FileAccess.file_exists(path):
		parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	var d: Dictionary = parsed if parsed is Dictionary else {}
	_look = {
		"tint": Color.from_string(String(d.get("scaffold_tint", "#C9A66B")), Color(0.79, 0.65, 0.42)),
		"alpha": clampf(float(d.get("scaffold_alpha", 0.4)), 0.0, 1.0),
		"format": String(d.get("label_format", "Building %d/%d")),
		"height": float(d.get("label_height", 0.9)),
		"color": Color.from_string(String(d.get("label_color", "#F2E3B8")), Color.WHITE),
		"ghost_tint": Color.from_string(String(d.get("ghost_tint", "#C9A66B")), Color(0.79, 0.65, 0.42)),
		"ghost_alpha": clampf(float(d.get("ghost_alpha", 0.45)), 0.0, 1.0),
		"preview_ok_tint": Color.from_string(String(d.get("preview_ok_tint", "#4FBF6A")), Color(0.31, 0.75, 0.42)),
		"preview_bad_tint": Color.from_string(String(d.get("preview_bad_tint", "#D9453B")), Color(0.85, 0.27, 0.23)),
		"preview_alpha": clampf(float(d.get("preview_alpha", 0.55)), 0.0, 1.0),
	}
	if _furniture_view != null:
		_furniture_view.set_look(_look)


## Whether a room is currently drawn as a foundation (for tests).
func room_is_foundation(room_id: int) -> bool:
	var node: Node3D = _room_nodes.get(room_id)
	return node != null and node.has_node("Foundation")


## Text of a foundation's progress label, or "" (for tests).
func room_build_label(room_id: int) -> String:
	var node: Node3D = _room_nodes.get(room_id)
	if node == null or not node.has_node("BuildLabel"):
		return ""
	return (node.get_node("BuildLabel") as Label3D).text


## Alpha of a foundation's floor, or -1 (for tests).
func foundation_alpha(room_id: int) -> float:
	var node: Node3D = _room_nodes.get(room_id)
	if node == null or not node.has_node("Foundation"):
		return -1.0
	return (((node.get_node("Foundation") as MeshInstance3D).mesh as BoxMesh).material as StandardMaterial3D).albedo_color.a


## Keeps foundation labels in step with built_tiles (core has no per-tile signal).
func _process(_delta: float) -> void:
	if _registry == null:
		return
	for id: int in _room_nodes:
		var node: Node3D = _room_nodes[id]
		if node.has_node("BuildLabel"):
			var room: PlacedRoom = _registry.get_room(id) if _registry.has_method("get_room") else null
			if room != null:
				_update_build_label(node, room)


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
	_add_body(node, room, centre, floor_top)
	var label := Label3D.new()
	label.name = "Name"
	label.text = _room_catalog.display_name(room.type_id)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.008
	label.font_size = 48
	label.outline_size = 12
	label.outline_modulate = UiPalette.CHARCOAL
	label.modulate = UiPalette.TEXT
	label.position = centre + Vector3(0.0, floor_top + 1.3, 0.0)
	node.add_child(label)
	add_child(node)
	_room_nodes[room.id] = node
	if _lamp_oil != null:
		_apply_tint(room)
	else:
		node.set_meta("tint_color", _room_catalog.color_of(room.type_id))


## Foundation (incomplete) or finished body: art, or slab fallback.
func _add_body(node: Node3D, room: PlacedRoom, centre: Vector3, floor_top: float) -> void:
	if not room.is_complete():
		node.add_child(_make_foundation(room, centre, floor_top))
		var build := Label3D.new()
		build.name = "BuildLabel"
		build.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		build.pixel_size = 0.008
		build.font_size = 40
		build.outline_size = 12
		build.outline_modulate = UiPalette.CHARCOAL
		build.modulate = _look["color"]
		build.position = centre + Vector3(0.0, floor_top + float(_look["height"]), 0.0)
		node.add_child(build)
		_update_build_label(node, room)
	elif not _add_art(node, room, centre, floor_top):
		node.add_child(_make_slab(room, centre, floor_top))


func _make_foundation(room: PlacedRoom, centre: Vector3, floor_top: float) -> MeshInstance3D:
	var area: Rect2i = room.rect
	var slab := MeshInstance3D.new()
	slab.name = "Foundation"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(area.size.x - ROOM_INSET, ROOM_SLAB_HEIGHT, area.size.y - ROOM_INSET)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(_look["tint"], float(_look["alpha"]))
	mesh.material = material
	slab.mesh = mesh
	slab.position = centre + Vector3(0.0, floor_top + ROOM_SLAB_HEIGHT * 0.5, 0.0)
	return slab


func _update_build_label(node: Node3D, room: PlacedRoom) -> void:
	var label := node.get_node("BuildLabel") as Label3D
	var text: String = String(_look["format"]) % [room.built_tiles, room.total_tiles()]
	if label.text != text:
		label.text = text


## Swaps a finished room's foundation for its real floor.
func _on_room_completed(room: PlacedRoom) -> void:
	var node: Node3D = _room_nodes.get(room.id)
	if node == null or not node.has_node("Foundation"):
		return
	for child_name: String in ["Foundation", "BuildLabel"]:
		var child: Node = node.get_node(child_name)
		node.remove_child(child)
		child.queue_free()
	var area: Rect2i = room.rect
	var centre := Vector3(area.position.x + area.size.x * 0.5, 0.0, area.position.y + area.size.y * 0.5)
	_add_body(node, room, centre, _floor_top())
	if _lamp_oil != null:
		_apply_tint(room)
	else:
		node.set_meta("tint_color", _room_catalog.color_of(room.type_id))


## Builds the room's glTF floor under `node` (stretched to the rect). Returns
## false (adding nothing) when the type has no art block or the model fails to load.
func _add_art(node: Node3D, room: PlacedRoom, centre: Vector3, floor_top: float) -> bool:
	var art: Dictionary = _room_catalog.art_of(room.type_id)
	if art.is_empty():
		return false
	var floor_scene := _load_scene(art["floor"])
	if floor_scene == null:
		return false
	var area: Rect2i = room.rect
	var fp: Vector2 = art["footprint"]
	var rotated: bool = (area.size.y > area.size.x) != (fp.y > fp.x)
	var art_root := Node3D.new()
	art_root.name = "Art"
	art_root.position = centre + Vector3(0.0, floor_top, 0.0)
	node.add_child(art_root)
	var floor_node: Node3D = floor_scene.instantiate()
	floor_node.name = "Floor"
	if rotated:
		floor_node.basis = Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(area.size.y / fp.x, 1.0, area.size.x / fp.y))
	else:
		floor_node.basis = Basis.from_scale(Vector3(area.size.x / fp.x, 1.0, area.size.y / fp.y))
	art_root.add_child(floor_node)
	return true


func _load_scene(path: String) -> PackedScene:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return load(path) as PackedScene


func _make_slab(room: PlacedRoom, centre: Vector3, floor_top: float) -> MeshInstance3D:
	var area: Rect2i = room.rect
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
	return slab


## Tints dark rooms toward soot black (`amount` 0-1) and restores them when
## relit. Call after bind_rooms().
func bind_dark(lamp_oil: LampOil, amount: float) -> void:
	_lamp_oil = lamp_oil
	_dark_tint = clampf(amount, 0.0, 1.0)
	lamp_oil.room_darkened.connect(_on_room_dark_changed)
	lamp_oil.room_relit.connect(_on_room_dark_changed)
	for room: PlacedRoom in _registry.rooms():
		_apply_tint(room)


## Current tint colour of a room (for tests): the slab colour, or for glTF art
## the base colour lerped toward soot when dark; transparent black if none.
func room_slab_color(room_id: int) -> Color:
	var node: Node3D = _room_nodes.get(room_id)
	if node == null:
		return Color(0, 0, 0, 0)
	return node.get_meta("tint_color", Color(0, 0, 0, 0))


## Whether a room is drawn with glTF art rather than the slab (for tests).
func room_has_art(room_id: int) -> bool:
	var node: Node3D = _room_nodes.get(room_id)
	return node != null and node.has_node("Art")


## Whether the room's art carries the dark overlay on every mesh (for tests).
func room_art_dark_overlay(room_id: int) -> bool:
	var node: Node3D = _room_nodes.get(room_id)
	if node == null or not node.has_node("Art"):
		return false
	var meshes: Array[MeshInstance3D] = _meshes_under(node.get_node("Art"))
	for m: MeshInstance3D in meshes:
		if m.material_overlay == null:
			return false
	return not meshes.is_empty()


func _meshes_under(root: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if root is MeshInstance3D:
		out.append(root as MeshInstance3D)
	for child: Node in root.get_children():
		out.append_array(_meshes_under(child))
	return out


## The soot overlay for a room's furniture: a material when the room is dark, else null.
func _overlay_for_room(room_id: int) -> Material:
	var room: PlacedRoom = _registry.get_room(room_id) if _registry != null else null
	if room == null or not room.is_dark:
		return null
	return _make_dark_overlay()


func _make_dark_overlay() -> StandardMaterial3D:
	var overlay := StandardMaterial3D.new()
	overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	overlay.albedo_color = Color(UiPalette.SOOT, _dark_tint)
	return overlay


func _on_room_dark_changed(room: PlacedRoom) -> void:
	_apply_tint(room)


func _apply_tint(room: PlacedRoom) -> void:
	if _furniture_view != null:
		_furniture_view.set_room_overlay(room.id, _overlay_for_room(room.id))
	var node: Node3D = _room_nodes.get(room.id)
	if node == null:
		return
	var base: Color = _room_catalog.color_of(room.type_id)
	var tint: Color = base.lerp(UiPalette.SOOT, _dark_tint) if room.is_dark else base
	node.set_meta("tint_color", tint)
	if node.has_node("Foundation"):
		var f: Color = _look["tint"]
		if room.is_dark:
			f = f.lerp(UiPalette.SOOT, _dark_tint)
		(((node.get_node("Foundation") as MeshInstance3D).mesh as BoxMesh).material as StandardMaterial3D).albedo_color = Color(f, float(_look["alpha"]))
		return
	if node.has_node("Slab"):
		var slab := node.get_node("Slab") as MeshInstance3D
		((slab.mesh as BoxMesh).material as StandardMaterial3D).albedo_color = tint
		return
	var overlay: StandardMaterial3D = _make_dark_overlay() if room.is_dark else null
	for m: MeshInstance3D in _meshes_under(node.get_node("Art")):
		m.material_overlay = overlay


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

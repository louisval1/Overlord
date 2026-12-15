extends GdUnitTestSuite
## Furniture drawing: node per registry item, ghost vs built, rotation, dark overlay, placement ghost.

var _rooms: RoomRegistry
var _furniture: FurnitureRegistry
var _catalog: FurnitureCatalog
var _view: MapView


func before_test() -> void:
	_rooms = RoomRegistry.new()
	_furniture = FurnitureRegistry.new()
	_catalog = FurnitureCatalog.load_file()
	var tiles := TileCatalog.load_file("res://assets/data/tiles.json")
	_view = auto_free(MapView.new())
	add_child(_view)
	_view.build(MapLoader.parse("bbbbbbbbbb\nbbbbbbbbbb\nbbbbbbbbbb\nbbbbbbbbbb\n", tiles)["map"], tiles, UiPalette.TEAL, UiPalette.AMBER)
	_view.bind_rooms(_rooms, RoomCatalog.load_file())
	_view.bind_furniture(_furniture, _catalog)


func _add(piece: StringName, room: PlacedRoom, origin: Vector2i, rot: int, built: bool) -> PlacedFurniture:
	return _furniture.add(_catalog.get_piece(piece), room.id, origin, rot, built)


func test_node_count_matches_registry_through_add_and_remove() -> void:
	var room := _rooms.add_room(&"bone_bunks", Rect2i(0, 0, 4, 3), 0)
	var a := _add(&"bunk", room, Vector2i(0, 0), 0, true)
	_add(&"footlocker", room, Vector2i(2, 0), 0, false)
	var fv := _view.furniture_view()
	assert_int(fv.item_count()).is_equal(_furniture.all().size())
	_furniture.remove(a.id)
	assert_int(fv.item_count()).is_equal(1)
	assert_object(fv.item_node(a.id)).is_null()


func test_existing_items_drawn_on_bind() -> void:
	var room := _rooms.add_room(&"bone_bunks", Rect2i(0, 0, 4, 3), 0)
	_add(&"bunk", room, Vector2i(0, 0), 0, true)
	_view.bind_furniture(_furniture, _catalog)
	assert_int(_view.furniture_view().item_count()).is_equal(1)


func test_ghost_until_built() -> void:
	var room := _rooms.add_room(&"bone_bunks", Rect2i(0, 0, 4, 3), 0)
	var item := _add(&"bunk", room, Vector2i(0, 0), 0, false)
	var fv := _view.furniture_view()
	assert_bool(fv.item_is_ghost(item.id)).is_true()
	var mesh: MeshInstance3D = fv._meshes_under(fv.item_node(item.id))[0]
	assert_float((mesh.material_override as StandardMaterial3D).albedo_color.a).is_between(0.01, 0.99)
	_furniture.mark_built(item.id)
	assert_bool(fv.item_is_ghost(item.id)).is_false()
	assert_object(mesh.material_override).is_null()


func test_position_and_rotation_transform() -> void:
	var room := _rooms.add_room(&"bone_bunks", Rect2i(0, 0, 4, 4), 0)
	var fv := _view.furniture_view()
	var flat := _add(&"bunk", room, Vector2i(1, 1), 0, true) # 1x2
	var turned := _add(&"bunk", room, Vector2i(2, 1), 1, true) # 2x1
	var n0 := fv.item_node(flat.id)
	var n1 := fv.item_node(turned.id)
	assert_float(n0.position.x).is_equal_approx(1.5, 0.001)
	assert_float(n0.position.z).is_equal_approx(2.0, 0.001)
	assert_float(n0.rotation.y).is_equal_approx(0.0, 0.001)
	assert_float(n1.position.x).is_equal_approx(3.0, 0.001)
	assert_float(n1.position.z).is_equal_approx(1.5, 0.001)
	assert_float(absf(n1.rotation.y)).is_equal_approx(PI * 0.5, 0.001)
	assert_vector(n1.scale).is_equal_approx(Vector3.ONE, Vector3.ONE * 0.001)
	# The model's long axis (local Z) lies along world X after one turn.
	assert_float(absf((n1.basis * Vector3(0, 0, 1)).x)).is_equal_approx(1.0, 0.001)


func test_dark_zone_overlay_on_furniture() -> void:
	var catalog := RoomCatalog.load_file()
	var room := _rooms.add_room(&"bone_bunks", Rect2i(0, 0, 4, 3), 0)
	var item := _add(&"bunk", room, Vector2i(0, 0), 0, true)
	var config: EconomyConfig = EconomyConfig.load_file()
	var lamp := LampOil.new(config, _rooms, catalog, OilStore.new(config, _rooms), Wallet.new(100, 5))
	_view.bind_dark(lamp, 0.85)
	var fv := _view.furniture_view()
	assert_bool(fv.item_has_dark_overlay(item.id)).is_false()
	room.is_dark = true
	lamp.room_darkened.emit(room)
	assert_bool(fv.item_has_dark_overlay(item.id)).is_true()
	var late := _add(&"footlocker", room, Vector2i(2, 0), 0, true)
	assert_bool(fv.item_has_dark_overlay(late.id)).is_true()
	room.is_dark = false
	lamp.room_relit.emit(room)
	assert_bool(fv.item_has_dark_overlay(item.id)).is_false()


func test_preview_shown_tinted_and_hidden() -> void:
	var fv := _view.furniture_view()
	assert_bool(fv.is_preview_visible()).is_false()
	var ok := FurnitureResult.new()
	ok.ok = true
	_view.show_furniture_preview(&"bunk", Vector2i(2, 1), 1, ok)
	assert_bool(fv.is_preview_visible()).is_true()
	assert_bool(fv.preview_is_ok()).is_true()
	var green: Color = fv.preview_color()
	assert_float(green.g).is_greater(green.r)
	assert_float(fv.preview_node().position.x).is_equal_approx(3.0, 0.001)
	var bad := FurnitureResult.new()
	_view.show_furniture_preview(&"bunk", Vector2i(2, 1), 1, bad)
	var red: Color = fv.preview_color()
	assert_float(red.r).is_greater(red.g)
	_view.hide_furniture_preview()
	assert_bool(fv.is_preview_visible()).is_false()
	assert_int(fv.item_count()).is_equal(0)

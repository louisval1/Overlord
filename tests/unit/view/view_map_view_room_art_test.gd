extends GdUnitTestSuite
## Room glTF art: catalog art block parsing, slab fallback, prop, dark tint.

const BROKEN := '{"types":{"a":{"color":"#FF0000","art":{"floor":"res://nope.glb","footprint":[2,2]}},"b":{"color":"#00FF00"},"c":{"art":{"floor":"x","footprint":[0,2]}}}}'

var _registry: RoomRegistry
var _tiles: TileCatalog
var _furniture: FurnitureRegistry
var _furniture_catalog: FurnitureCatalog


func before_test() -> void:
	_registry = RoomRegistry.new()
	_furniture = FurnitureRegistry.new()
	_furniture_catalog = FurnitureCatalog.load_file()
	_tiles = TileCatalog.load_file("res://assets/data/tiles.json")


func _view(catalog: RoomCatalog) -> MapView:
	var view: MapView = auto_free(MapView.new())
	add_child(view)
	view.build(MapLoader.parse("bbbbbbbbbb\nbbbbbbbbbb\nbbbbbbbbbb\nbbbbbbbbbb\n", _tiles)["map"], _tiles, UiPalette.TEAL, UiPalette.AMBER)
	view.bind_rooms(_registry, catalog)
	return view


func test_art_block_parsing() -> void:
	var catalog := RoomCatalog.load_file()
	var art: Dictionary = catalog.art_of(&"bone_bunks")
	assert_str(art["floor"]).is_equal("res://assets/models/rooms/bone_bunks/floor_2x3.glb")
	assert_object(art["footprint"]).is_equal(Vector2(2, 3))
	assert_bool(art.has("prop")).is_false()
	assert_bool(art.has("prop_per_slot")).is_false()
	for id: StringName in [&"guildmasters_table", &"cellar_kitchen", &"lamp_cistern", &"fences_hoard"]:
		assert_bool(catalog.art_of(id).is_empty()).is_false()
	assert_bool(catalog.art_of(&"long_table").is_empty()).is_true()
	assert_bool(catalog.art_of(&"nonexistent").is_empty()).is_true()
	var bad := RoomCatalog.from_json_text(BROKEN)
	assert_bool(bad.art_of(&"b").is_empty()).is_true()
	assert_bool(bad.art_of(&"c").is_empty()).is_true()


func test_missing_model_or_art_falls_back_to_slab() -> void:
	var view := _view(RoomCatalog.from_json_text(BROKEN))
	var missing := _registry.add_room(&"a", Rect2i(0, 0, 2, 2), 0)
	var no_art := _registry.add_room(&"b", Rect2i(3, 0, 2, 2), 0)
	for room: PlacedRoom in [missing, no_art]:
		assert_bool(view.room_has_art(room.id)).is_false()
		assert_object(view.room_node(room.id).get_node("Slab")).is_not_null()
		assert_object(view.room_node(room.id).get_node("Name")).is_not_null()


func test_placed_room_is_floor_and_label_only() -> void:
	var view := _view(RoomCatalog.load_file())
	var room := _registry.add_room(&"fences_hoard", Rect2i(0, 0, 3, 2), 0)
	assert_bool(view.room_has_art(room.id)).is_true()
	var node := view.room_node(room.id)
	assert_bool(node.has_node("Slab")).is_false()
	assert_object(node.get_node("Art/Floor")).is_not_null()
	assert_bool(node.has_node("Art/Prop")).is_false()
	assert_int(node.get_node("Art").get_child_count()).is_equal(1)
	assert_object(node.get_node("Name")).is_not_null()
	assert_float((node.get_node("Art/Floor") as Node3D).basis.get_scale().x).is_equal_approx(1.5, 0.001)


func test_portrait_rect_rotates_floor() -> void:
	var view := _view(RoomCatalog.load_file())
	var room := _registry.add_room(&"bone_bunks", Rect2i(0, 0, 3, 2), 0)
	var floor_node := view.room_node(room.id).get_node("Art/Floor") as Node3D
	assert_float(absf(floor_node.basis.x.z)).is_equal_approx(1.0, 0.001)


func test_dark_tint_applies_to_art_and_clears() -> void:
	var catalog := RoomCatalog.load_file()
	var view := _view(catalog)
	var room := _registry.add_room(&"cellar_kitchen", Rect2i(0, 0, 3, 3), 0)
	var config: EconomyConfig = EconomyConfig.load_file()
	var lamp := LampOil.new(config, _registry, catalog, OilStore.new(config, _registry), Wallet.new(100, 5))
	view.bind_dark(lamp, 0.85)
	assert_bool(view.room_art_dark_overlay(room.id)).is_false()
	room.is_dark = true
	lamp.room_darkened.emit(room)
	assert_bool(view.room_art_dark_overlay(room.id)).is_true()
	room.is_dark = false
	lamp.room_relit.emit(room)
	assert_bool(view.room_art_dark_overlay(room.id)).is_false()


func test_foundation_has_no_art_and_label_updates() -> void:
	var view := _view(RoomCatalog.load_file())
	var room := _registry.add_room(&"bone_bunks", Rect2i(0, 0, 2, 3), 0, false)
	var node := view.room_node(room.id)
	assert_bool(view.room_is_foundation(room.id)).is_true()
	assert_bool(view.room_has_art(room.id)).is_false()
	assert_bool(node.has_node("Art/Prop")).is_false()
	assert_str(view.room_build_label(room.id)).is_equal("Building 0/6")
	assert_float(view.foundation_alpha(room.id)).is_between(0.01, 0.99)
	room.build_tile()
	room.build_tile()
	view._process(0.0)
	assert_str(view.room_build_label(room.id)).is_equal("Building 2/6")


func test_completion_swaps_in_floor() -> void:
	var catalog := RoomCatalog.load_file()
	catalog.bind_furniture(_furniture, _furniture_catalog)
	var view := _view(catalog)
	var room := _registry.add_room(&"bone_bunks", Rect2i(0, 0, 2, 3), 0, false)
	_furniture.add(_furniture_catalog.get_piece(&"bunk"), room.id, Vector2i(0, 0), 0, true)
	room.build_all()
	assert_bool(view.room_is_foundation(room.id)).is_false()
	assert_str(view.room_build_label(room.id)).is_equal("")
	assert_bool(view.room_has_art(room.id)).is_true()
	assert_object(view.room_node(room.id).get_node("Art/Floor")).is_not_null()
	assert_object(view.room_node(room.id).get_node("Name")).is_not_null()


func test_dark_tint_works_on_foundation_and_after_completion() -> void:
	var catalog := RoomCatalog.load_file()
	var view := _view(catalog)
	var room := _registry.add_room(&"cellar_kitchen", Rect2i(0, 0, 3, 3), 0, false)
	var config: EconomyConfig = EconomyConfig.load_file()
	var lamp := LampOil.new(config, _registry, catalog, OilStore.new(config, _registry), Wallet.new(100, 5))
	view.bind_dark(lamp, 0.85)
	var lit: Color = ((view.room_node(room.id).get_node("Foundation") as MeshInstance3D).mesh as BoxMesh).material.albedo_color
	room.is_dark = true
	lamp.room_darkened.emit(room)
	var dark: Color = ((view.room_node(room.id).get_node("Foundation") as MeshInstance3D).mesh as BoxMesh).material.albedo_color
	assert_float(dark.r).is_less(lit.r)
	assert_float(dark.a).is_equal_approx(lit.a, 0.001)
	room.build_all()
	assert_bool(view.room_art_dark_overlay(room.id)).is_true()

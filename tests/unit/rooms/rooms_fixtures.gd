class_name RoomsFixtures
extends RefCounted
## Shared fixtures for room tests.

const OPEN_MAP := "............\n............\n............\n............\n............\n............\n"
## Left dug area and right dug area split by a rock column (x=6).
const SPLIT_MAP := "......s.....\n......s.....\n......s.....\n......s.....\n......s.....\n......s.....\n"
## Dug area joined to the right area by a corridor on row 2.
const CORRIDOR_MAP := "......s.....\n......s.....\n............\n......s.....\n......s.....\n......s.....\n"
const CC_RECT := Rect2i(0, 0, 3, 3)


static func tiles() -> TileCatalog:
	return GridFixtures.catalog()


static func rooms() -> RoomCatalog:
	return RoomCatalog.load_file()


static func map_of(text: String) -> MapData:
	return MapLoader.parse(text, tiles())["map"]


## Finishes a foundation (GT-03): rooms placed through ConstructionService start
## unbuilt; tests that need a working room call this first.
static func complete(room: PlacedRoom) -> PlacedRoom:
	room.build_all()
	return room


## Registry holding a Guildmaster's Office at CC_RECT.
static func registry_with_cc() -> RoomRegistry:
	var registry := RoomRegistry.new()
	registry.add_room(&"guildmasters_table", CC_RECT, 270)
	return registry


static func validate(type_id: StringName, rect: Rect2i, map: MapData, registry: RoomRegistry, funds: int = 100000, supplies: int = 100000) -> PlacementResult:
	return PlacementValidator.validate(type_id, rect, map, tiles(), rooms(), registry, Wallet.new(funds, supplies))


## Room catalog bound to a furniture registry, with a helper to place built
## (or ghost) furniture straight into it (no purchase). Z5 tests.
class FurnitureKit extends RefCounted:
	var rooms: RoomCatalog = RoomCatalog.load_file()
	var furniture := FurnitureRegistry.new()
	var pieces := FurnitureCatalog.load_file()

	func _init() -> void:
		rooms.bind_furniture(furniture, pieces)

	func place(room: PlacedRoom, piece_id: StringName, origin: Vector2i, built: bool = true) -> PlacedFurniture:
		return furniture.add(pieces.get_piece(piece_id), room.id, origin, 0, built)

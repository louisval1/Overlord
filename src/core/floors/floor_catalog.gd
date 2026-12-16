class_name FloorCatalog
extends RefCounted
## Floor types (assets/data/floors.json, design/floors-and-hallways.md section 1).

const PATH := "res://assets/data/floors.json"

var _floors: Dictionary = {}
var _order: Array[StringName] = []
var _hear_per_point: int = 2


## The ghost shown on tiles that are paid for but not yet painted.
const GHOST_PATH := "res://assets/models/floors/floor_ghost.glb"


static func load_file(path: String = PATH) -> FloorCatalog:
	var catalog := FloorCatalog.new()
	var data: Dictionary = DataFile.load_dict(path)
	catalog._floors = data.get("floors", {})
	catalog._hear_per_point = int(data.get("step_noise_hear_cells_per_point", 2))
	for id: String in catalog._floors:
		catalog._order.append(StringName(id))
	return catalog


func ids() -> Array[StringName]:
	return _order


func has_floor(id: StringName) -> bool:
	return _floors.has(String(id))


func display_name(id: StringName) -> String:
	return String(_def(id).get("display_name", String(id)))


func coin_per_tile(id: StringName) -> int:
	return int(_def(id).get("coin_per_tile", 0))


func supplies_per_tile(id: StringName) -> float:
	return float(_def(id).get("supplies_per_tile", 0.0))


func rest_mult(id: StringName) -> float:
	return float(_def(id).get("rest_mult", 1.0))


## Cells of hearing distance per point of step noise.
func hear_cells_per_point() -> int:
	return _hear_per_point


func step_noise(id: StringName) -> int:
	return int(_def(id).get("step_noise", 0))


func tint(id: StringName) -> Color:
	return Color.from_string(String(_def(id).get("tint", "#808080")), Color.GRAY)


## The art variant (glb path) for a cell: one of three, picked by the cell's hash so it never flickers.
func tile_path(id: StringName, cell: Vector2i) -> String:
	var tiles: Array = _def(id).get("tiles", [])
	if tiles.is_empty():
		return ""
	return String(tiles[absi(cell.x * 73856093 ^ cell.y * 19349663) % tiles.size()])


## Price of changing `tiles` tiles to this floor: {coin, supplies}; supplies round up for the whole action.
func price(id: StringName, tiles: int) -> Dictionary:
	return {"coin": coin_per_tile(id) * tiles, "supplies": ceili(supplies_per_tile(id) * float(tiles) - 1e-6)}


## Runner work seconds to paint one tile of this floor.
func build_seconds(id: StringName) -> float:
	return float(_def(id).get("build_seconds_per_tile", 0.5))


func _def(id: StringName) -> Dictionary:
	return _floors.get(String(id), {})

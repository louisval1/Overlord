class_name CellInfo
extends RefCounted
## What the HUD shows about one cell.

## The cell.
var cell := Vector2i.ZERO
## Player-facing tile name.
var display_name: String = "?"
## True if the tile blocks movement.
var solid: bool = true
## True if workers can dig it.
var diggable: bool = false
## The worker standing on the cell, or null (set by the scene, not by from_map).
var worker: WorkerInfo = null
## The room covering the cell, or null (set by the scene, not by from_map).
var room: PlacedRoom = null


## Builds the info for a cell from the map and catalog.
static func from_map(cell_pos: Vector2i, map: MapData, catalog: TileCatalog) -> CellInfo:
	var info := CellInfo.new()
	var kind: StringName = map.get_kind(cell_pos)
	info.cell = cell_pos
	info.display_name = catalog.display_name(kind)
	info.solid = catalog.is_solid(kind)
	info.diggable = catalog.is_diggable(kind)
	return info

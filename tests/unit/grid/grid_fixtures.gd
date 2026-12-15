class_name GridFixtures
extends RefCounted
## Shared fixtures for grid tests: a small tile catalog and map text.

const TILES_JSON := """{"kinds": {
	"floor": {"symbol": ".", "display_name": "Floor", "height": 0.1, "color": "#16213A", "solid": false, "diggable": false},
	"soft_rock": {"symbol": "s", "display_name": "Soft rock", "height": 1.5, "color": "#3A3D44", "solid": true, "diggable": true},
	"bedrock": {"symbol": "b", "display_name": "Bedrock", "height": 1.5, "color": "#121316", "solid": true, "diggable": false}
}}"""

## 4 wide, 3 deep: a bedrock border row, then rock and floor.
const SMALL_MAP := "bbbb\ns..s\nss.s\n"


static func catalog() -> TileCatalog:
	return TileCatalog.from_json_text(TILES_JSON)


static func small_map() -> MapData:
	return MapLoader.parse(SMALL_MAP, catalog())["map"]

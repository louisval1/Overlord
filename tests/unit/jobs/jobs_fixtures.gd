class_name JobsFixtures
extends RefCounted
## Shared fixtures for job tests.

const JOBS_JSON := """{
	"levels": {"High": 3, "Normal": 2, "Low": 1, "Off": 0},
	"default_level": "Normal",
	"types": {
		"dig": {"display_name": "Dig", "kinds": {"soft_rock": 4.0, "hard_rock": 12.0}, "supplies_yield": 0},
		"mine": {"display_name": "Mine", "kinds": {"ore_vein": 6.0}, "supplies_yield": 10}
	}
}"""

const TILES_JSON := """{"kinds": {
	"floor": {"symbol": ".", "display_name": "Floor", "height": 0.1, "color": "#16213A", "solid": false, "diggable": false},
	"soft_rock": {"symbol": "s", "display_name": "Soft rock", "height": 1.5, "color": "#3A3D44", "solid": true, "diggable": true},
	"hard_rock": {"symbol": "h", "display_name": "Hard rock", "height": 1.5, "color": "#262B3A", "solid": true, "diggable": true},
	"ore_vein": {"symbol": "o", "display_name": "Ore", "height": 1.5, "color": "#8A5A22", "solid": true, "diggable": true},
	"gem": {"symbol": "g", "display_name": "Gem", "height": 1.5, "color": "#8A5A22", "solid": true, "diggable": true},
	"bedrock": {"symbol": "b", "display_name": "Bedrock", "height": 1.5, "color": "#121316", "solid": true, "diggable": false}
}}"""

## Row 0 bedrock; row 1: soft, hard, ore, floor, gem(diggable, no job type).
const MAP := "bbbbb\nsho.g\n"


## Same as JOBS_JSON plus the GT-04 build type (used by StaffWorld).
static func config_with_build() -> JobsConfig:
	var data: Dictionary = JSON.parse_string(JOBS_JSON)
	(data["types"] as Dictionary)["build"] = {"display_name": "Build", "kinds": {}, "supplies_yield": 0}
	(data["types"] as Dictionary)["tend_cistern"] = {"display_name": "Tend Cistern", "default_level": "Low", "kinds": {}, "supplies_yield": 0}
	(data["types"] as Dictionary)["sort_hoard"] = {"display_name": "Sort Hoard", "default_level": "Low", "kinds": {}, "supplies_yield": 0}
	return JobsConfig.from_dict(data, "fixture")


static func config() -> JobsConfig:
	return JobsConfig.from_json_text(JOBS_JSON)


static func tiles() -> TileCatalog:
	return TileCatalog.from_json_text(TILES_JSON)


static func map() -> MapData:
	return MapLoader.parse(MAP, tiles())["map"]

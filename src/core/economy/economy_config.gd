class_name EconomyConfig
extends RefCounted
## Typed view of assets/data/economy.json.

const PATH := "res://assets/data/economy.json"

## Funds the player starts with.
var start_funds: int = 0
## Fraction of a room's cost refunded on removal (0..1).
var refund_rate: float = 0.0
## Supplies the player starts with (optional key, default 0).
var start_supplies: int = 0


## Loads the config; missing keys keep their zero defaults (and error).
static func load_file(path: String = PATH) -> EconomyConfig:
	var data: Dictionary = DataFile.load_dict(path)
	var config := EconomyConfig.new()
	for key: String in ["start_funds", "refund_rate"]:
		if not data.has(key):
			push_error("EconomyConfig: %s is missing '%s'" % [path, key])
	config.start_funds = int(data.get("start_funds", 0))
	config.start_supplies = maxi(int(data.get("start_supplies", 0)), 0)
	config.refund_rate = clampf(float(data.get("refund_rate", 0.0)), 0.0, 1.0)
	return config

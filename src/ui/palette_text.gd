class_name PaletteText
extends RefCounted
## Pure text builder for furniture palette rows. Strings come from hud.json "texts"
## (piece_cost, piece_cost_supplies, piece_required, piece_row).

## Cost text: "5 Coin" or "60 Coin + 6 Supplies" (Supplies part omitted when 0).
static func cost_text(row: Dictionary, texts: Dictionary) -> String:
	var supplies: int = int(row.get("supplies", 0))
	if supplies > 0:
		return String(texts.get("piece_cost_supplies", "%d / %d")) % [int(row["coin"]), supplies]
	return String(texts.get("piece_cost", "%d")) % int(row["coin"])


## Row button text: name, cost, required marker; a disabled row adds its reason on a second line.
static func row_text(row: Dictionary, texts: Dictionary) -> String:
	var tag: String = ""
	if bool(row.get("required", false)):
		tag = "  [%s]" % String(texts.get("piece_required", "required"))
	var text: String = String(texts.get("piece_row", "%s %s%s")) % [row["display_name"], cost_text(row, texts), tag]
	if bool(row.get("disabled", false)):
		text += "\n" + String(row.get("reason", ""))
	return text

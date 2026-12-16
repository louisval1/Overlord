class_name CursorSkin
extends Node
## Swaps the mouse cursor for the chrome art that matches the active tool
## (assets/ui/chrome/cursor_*.png). A missing PNG leaves the system cursor.

const DIR := "res://assets/ui/chrome/"
## tool -> [file stem, hotspot]
const BY_TOOL: Dictionary = {
	ToolController.Tool.SELECT: ["select", Vector2(3, 2)],
	ToolController.Tool.DIG: ["dig", Vector2(4, 4)],
	ToolController.Tool.REMOVE: ["forbidden", Vector2(16, 16)],
}
const BUILD_HOTSPOT := Vector2(4, 4)

var _tools: ToolController
var _current: String = ""


func bind(tools: ToolController) -> void:
	name = "CursorSkin"
	_tools = tools
	_tools.tool_changed.connect(func(_t: ToolController.Tool) -> void: apply())
	apply()


## Sets the cursor for the current tool; returns the stem used ("" = system cursor).
func apply() -> String:
	var tool: ToolController.Tool = _tools.current_tool()
	var entry: Array = BY_TOOL.get(tool, ["build", BUILD_HOTSPOT])
	var stem: String = String(entry[0])
	var path: String = DIR + "cursor_%s.png" % stem
	if not ResourceLoader.exists(path):
		Input.set_custom_mouse_cursor(null)
		_current = ""
		return ""
	Input.set_custom_mouse_cursor(load(path) as Texture2D, Input.CURSOR_ARROW, entry[1])
	_current = stem
	return stem


func current() -> String:
	return _current

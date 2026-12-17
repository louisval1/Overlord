class_name CursorSkin
extends Node
## Swaps the mouse cursor for the chrome art that matches the active tool
## (assets/ui/chrome/cursor_*.png). A missing PNG leaves the system cursor.

const DIR := "res://assets/ui/chrome/"
## tool -> [file stem, hotspot, fallback stems tried when the art is not delivered yet]
## Ids follow design/ux/cursor-set-proposal.md; art arrives by file name (AR-116).
const BY_TOOL: Dictionary = {
	ToolController.Tool.SELECT: ["select", Vector2(3, 2), []],
	ToolController.Tool.DIG: ["dig", Vector2(4, 4), []],
	ToolController.Tool.REMOVE: ["remove", Vector2(6, 6), ["forbidden"]],
	ToolController.Tool.PLACE_ROOM: ["place_room", Vector2(16, 16), ["build"]],
	ToolController.Tool.FLOOR: ["floor", Vector2(5, 27), ["build"]],
	ToolController.Tool.WALL: ["wall", Vector2(5, 27), ["build"]],
	ToolController.Tool.DOOR: ["door", Vector2(16, 16), ["build"]],
	ToolController.Tool.FURNITURE: ["furniture", Vector2(16, 16), ["build"]],
	ToolController.Tool.TRAP: ["trap", Vector2(16, 16), ["build"]],
	ToolController.Tool.RESIZE: ["resize", Vector2(16, 16), ["build"]],
}
## armed command -> same shape of entry (an armed command beats the active tool).
const BY_COMMAND: Dictionary = {
	CommandMode.Kind.MOVE: ["move", Vector2(16, 16), []],
	CommandMode.Kind.ATTACK: ["attack", Vector2(16, 16), []],
	CommandMode.Kind.GUARD: ["guard", Vector2(8, 26), ["move"]],
	CommandMode.Kind.PATROL: ["patrol", Vector2(8, 26), ["move"]],
}
const BUILD_HOTSPOT := Vector2(4, 4)

var _tools: ToolController
var _command_mode: CommandMode
var _current: String = ""
## False while a placement tool hovers a cell where the click would be refused: the cursor
## then swaps to the circle-slash ("forbidden"), a shape cue that does not rely on colour.
var _placement_ok: bool = true
const PLACEMENT_TOOLS: Array = [ToolController.Tool.PLACE_ROOM, ToolController.Tool.FURNITURE,
	ToolController.Tool.WALL, ToolController.Tool.DOOR, ToolController.Tool.TRAP, ToolController.Tool.RESIZE]


func bind(tools: ToolController) -> void:
	name = "CursorSkin"
	_tools = tools
	_tools.tool_changed.connect(func(_t: ToolController.Tool) -> void:
		_placement_ok = true
		apply())
	_tools.place_preview.connect(func(_r: Rect2i, res: PlacementResult) -> void: set_placement_ok(res.ok))
	_tools.resize_preview.connect(func(_r: Rect2i, res: PlacementResult) -> void: set_placement_ok(res.ok))
	_tools.furniture_preview.connect(func(_p: StringName, _o: Vector2i, _rot: int, res: FurnitureResult) -> void: set_placement_ok(res.ok))
	_tools.barrier_preview.connect(func(_e: Array[Vector3i], ok: bool) -> void: set_placement_ok(ok))
	_tools.trap_preview.connect(func(_k: StringName, _c: Vector2i, ok: bool, _t: String) -> void: set_placement_ok(ok))
	for cleared: Signal in [_tools.furniture_preview_cleared, _tools.barrier_preview_cleared, _tools.trap_preview_cleared, _tools.drag_ended]:
		cleared.connect(func() -> void: set_placement_ok(true))
	apply()


## Called with each placement preview's verdict; swaps to the forbidden cursor when refused.
func set_placement_ok(ok: bool) -> void:
	if ok == _placement_ok:
		return
	_placement_ok = ok
	apply()


## Lets an armed command (Move, Attack, Guard, Patrol) override the tool cursor.
func set_command_mode(command_mode: CommandMode) -> void:
	_command_mode = command_mode
	_command_mode.changed.connect(apply)
	apply()


## Sets the cursor for the armed command, else the current tool; returns the stem used
## ("" = system cursor). Missing art falls back along the entry's fallback list.
func apply() -> String:
	var entry: Array = ["build", BUILD_HOTSPOT, []]
	if _command_mode != null and _command_mode.is_armed() and BY_COMMAND.has(_command_mode.kind()):
		entry = BY_COMMAND[_command_mode.kind()]
	elif not _placement_ok and PLACEMENT_TOOLS.has(_tools.current_tool()):
		entry = ["forbidden", Vector2(16, 16), []]
	else:
		entry = BY_TOOL.get(_tools.current_tool(), entry)
	var stems: Array = [String(entry[0])]
	stems.append_array(entry[2])
	for stem: Variant in stems:
		var path: String = DIR + "cursor_%s.png" % String(stem)
		if ResourceLoader.exists(path):
			Input.set_custom_mouse_cursor(load(path) as Texture2D, Input.CURSOR_ARROW, entry[1])
			_current = String(stem)
			return _current
	Input.set_custom_mouse_cursor(null)
	_current = ""
	return ""


func current() -> String:
	return _current

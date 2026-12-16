class_name InputSetup
extends RefCounted
## Registers the game's input actions at startup (kept in code so bindings
## are readable in one place; settings-screen rebinding arrives in Milestone 8).

## Action name -> list of default bindings. Keys are Key constants; mouse
## buttons are given as {"mouse": MouseButton}.
const DEFAULT_BINDINGS: Dictionary = {
	&"cam_pan_up": [KEY_W, KEY_UP],
	&"cam_pan_down": [KEY_S, KEY_DOWN],
	&"cam_pan_left": [KEY_A, KEY_LEFT],
	&"cam_pan_right": [KEY_D, KEY_RIGHT],
	&"cam_rotate_left": [KEY_Q],
	&"cam_rotate_right": [KEY_E],
	&"cam_top_down": [KEY_V],
	&"cam_zoom_in": [{"mouse": MOUSE_BUTTON_WHEEL_UP}, KEY_EQUAL, KEY_KP_ADD],
	&"cam_zoom_out": [{"mouse": MOUSE_BUTTON_WHEEL_DOWN}, KEY_MINUS, KEY_KP_SUBTRACT],
	&"select": [{"mouse": MOUSE_BUTTON_LEFT}],
	&"tool_select": [KEY_Z],
	&"tool_dig": [KEY_X],
	&"tool_place": [KEY_T],
	&"tool_furniture": [KEY_F],
	&"rotate_piece": [KEY_R],
	&"tool_resize": [KEY_G],
	&"zone_delete": [KEY_DELETE], # selected zone: delete it (two presses); nothing selected: Remove tool
	&"tool_wall": [KEY_B],
	&"tool_door": [KEY_N],
	&"tool_trap": [KEY_I],
	&"tool_floor": [KEY_O],
	&"door_auto": [KEY_U],
	&"sim_pause": [KEY_SPACE],
	&"sim_speed_1": [KEY_F1],
	&"sim_speed_2": [KEY_F2],
	&"sim_speed_3": [KEY_F3],
	&"debug_spawn_f5": [KEY_F5],
	&"debug_spawn_f6": [KEY_F6],
	&"debug_spawn_f7": [KEY_F7],
	&"open_research": [KEY_J],
	&"order_guard": [KEY_Y], # arms the Guard order for the selected crew
	&"alert_next": [KEY_TAB], # jump the camera to the next recent alert
	&"help_toggle": [KEY_SLASH, KEY_QUESTION], # the controls and icon legend panel
	&"group_save_1": [KEY_1 | KEY_MASK_CTRL], &"group_save_2": [KEY_2 | KEY_MASK_CTRL], &"group_save_3": [KEY_3 | KEY_MASK_CTRL],
	&"group_save_4": [KEY_4 | KEY_MASK_CTRL], &"group_save_5": [KEY_5 | KEY_MASK_CTRL],
	&"group_recall_1": [KEY_1], &"group_recall_2": [KEY_2], &"group_recall_3": [KEY_3], &"group_recall_4": [KEY_4], &"group_recall_5": [KEY_5],
	&"cmd_move": [KEY_M], &"cmd_attack": [KEY_K], &"cmd_guard": [KEY_G], &"cmd_patrol": [KEY_P],
	&"cmd_hold": [KEY_H], &"cmd_stance": [KEY_C],
	# Dock categories: Alt+1..5. Bare 1..5 stay the crew control-group recall (Ctrl+1..5 saves).
	&"dock_dig": [KEY_1 | KEY_MASK_ALT], &"dock_zones": [KEY_2 | KEY_MASK_ALT], &"dock_defence": [KEY_3 | KEY_MASK_ALT],
	&"dock_crew": [KEY_4 | KEY_MASK_ALT], &"dock_research": [KEY_5 | KEY_MASK_ALT],
	&"cancel": [KEY_ESCAPE, {"mouse": MOUSE_BUTTON_RIGHT}],
}


## Adds every action in DEFAULT_BINDINGS that the InputMap does not have yet.
static func ensure_actions() -> void:
	for action: StringName in DEFAULT_BINDINGS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for binding: Variant in DEFAULT_BINDINGS[action]:
			InputMap.action_add_event(action, _event_for(binding))


static func _event_for(binding: Variant) -> InputEvent:
	if binding is Dictionary:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = (binding as Dictionary)["mouse"]
		return mouse
	var key := InputEventKey.new()
	key.physical_keycode = ((binding as int) & KEY_CODE_MASK) as Key
	key.ctrl_pressed = ((binding as int) & KEY_MASK_CTRL) != 0
	key.alt_pressed = ((binding as int) & KEY_MASK_ALT) != 0
	return key


## Actions the player may rebind in Settings, with their on-screen names.
const REBINDABLE: Dictionary = {
	&"cam_pan_up": "Camera up", &"cam_pan_down": "Camera down", &"cam_pan_left": "Camera left",
	&"cam_pan_right": "Camera right", &"cam_rotate_left": "Rotate left", &"cam_rotate_right": "Rotate right",
	&"cam_top_down": "Top-down view", &"tool_select": "Select", &"tool_dig": "Dig", &"tool_place": "Zone",
	&"tool_furniture": "Furniture", &"tool_resize": "Resize zone", &"zone_delete": "Delete / Remove",
	&"tool_wall": "Wall", &"tool_door": "Door", &"tool_trap": "Trap", &"tool_floor": "Floor", &"rotate_piece": "Rotate piece",
	&"sim_pause": "Pause", &"open_research": "Research", &"cmd_move": "Order: Move", &"cmd_attack": "Order: Attack",
	&"cmd_guard": "Order: Guard", &"cmd_patrol": "Order: Patrol", &"cmd_hold": "Order: Hold",
	&"cmd_stance": "Order: Stance",
	&"dock_dig": "Dock: Dig", &"dock_zones": "Dock: Zones", &"dock_defence": "Dock: Defence",
	&"dock_crew": "Dock: Crew", &"dock_research": "Dock: Research",
}


## Replaces the keyboard binding of `action` with a single key (mouse bindings stay).
static func rebind(action: StringName, keycode: int) -> void:
	if not InputMap.has_action(action):
		return
	for ev: InputEvent in InputMap.action_get_events(action):
		if ev is InputEventKey:
			InputMap.action_erase_event(action, ev)
	var key := InputEventKey.new()
	key.physical_keycode = keycode as Key
	InputMap.action_add_event(action, key)


## Applies the saved key choices {action: keycode}.
static func apply_overrides(overrides: Dictionary) -> void:
	for action: StringName in overrides:
		rebind(action, int(overrides[action]))


## The first key bound to `action` as text, e.g. "Z".
static func key_text(action: StringName) -> String:
	for ev: InputEvent in InputMap.action_get_events(action):
		if ev is InputEventKey:
			var key := ev as InputEventKey
			var text: String = OS.get_keycode_string(key.physical_keycode)
			return ("Alt+" + text) if key.alt_pressed else text
	return "-"


## Restores the default keys of every rebindable action.
static func reset_bindings() -> void:
	for action: StringName in REBINDABLE:
		InputMap.action_erase_events(action)
		for binding: Variant in DEFAULT_BINDINGS[action]:
			InputMap.action_add_event(action, _event_for(binding))

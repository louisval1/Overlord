class_name GameSettings
extends RefCounted
## Player settings (master volume, camera pan speed, fullscreen), persisted to
## user:// with ConfigFile. Static so any scene can read the current values
## without an autoload. Presentation/accessibility values, not gameplay data.

const DEFAULT_PATH := "user://settings.cfg"
const SECTION := "settings"
const VOLUME_MIN := 0.0
const VOLUME_MAX := 1.0
const PAN_MIN := 0.5
const PAN_MAX := 2.0
const SCALE_MIN := 0.8
const SCALE_MAX := 1.5
const BASE_FONT := 16
const BINDINGS_SECTION := "keys"

static var master_volume: float = 1.0
static var pan_speed_mult: float = 1.0
static var fullscreen: bool = false
## Text size multiplier for the whole interface.
static var ui_scale: float = 1.0
## Accessibility: when true every UI transition snaps (UiMotion durations become 0).
static var reduce_motion: bool = false
## Player key choices: action name -> physical keycode (only the changed ones).
static var key_overrides: Dictionary = {}


## Restores the built-in defaults (does not save or apply).
static func reset_defaults() -> void:
	master_volume = 1.0
	pan_speed_mult = 1.0
	fullscreen = false
	ui_scale = 1.0
	reduce_motion = false
	key_overrides = {}


## Loads settings from `path`. A missing or unreadable file leaves defaults.
## Returns true when a file was read. Values are clamped to their ranges.
static func load_from(path: String = DEFAULT_PATH) -> bool:
	reset_defaults()
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return false
	master_volume = clampf(float(cfg.get_value(SECTION, "master_volume", 1.0)), VOLUME_MIN, VOLUME_MAX)
	pan_speed_mult = clampf(float(cfg.get_value(SECTION, "pan_speed_mult", 1.0)), PAN_MIN, PAN_MAX)
	fullscreen = bool(cfg.get_value(SECTION, "fullscreen", false))
	ui_scale = clampf(float(cfg.get_value(SECTION, "ui_scale", 1.0)), SCALE_MIN, SCALE_MAX)
	reduce_motion = bool(cfg.get_value(SECTION, "reduce_motion", false))
	if cfg.has_section(BINDINGS_SECTION):
		for action: String in cfg.get_section_keys(BINDINGS_SECTION):
			key_overrides[StringName(action)] = int(cfg.get_value(BINDINGS_SECTION, action))
	return true


## Writes the current settings to `path`. Returns true on success.
static func save_to(path: String = DEFAULT_PATH) -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value(SECTION, "master_volume", master_volume)
	cfg.set_value(SECTION, "pan_speed_mult", pan_speed_mult)
	cfg.set_value(SECTION, "fullscreen", fullscreen)
	cfg.set_value(SECTION, "ui_scale", ui_scale)
	cfg.set_value(SECTION, "reduce_motion", reduce_motion)
	for action: StringName in key_overrides:
		cfg.set_value(BINDINGS_SECTION, String(action), int(key_overrides[action]))
	return cfg.save(path) == OK


## Pushes the current values to the engine (audio bus and window mode).
static func apply() -> void:
	AudioServer.set_bus_mute(0, master_volume <= 0.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(master_volume, 0.0001)))
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)
	var theme: Theme = ThemeDB.get_default_theme()
	if theme != null:
		theme.default_font_size = roundi(BASE_FONT * ui_scale)
	InputSetup.apply_overrides(key_overrides)

class_name ScreenCalibrationStore
## Per-machine persistence of physical-screen calibration (feature 008).
##
## Calibration is a property of a physical screen, not of a project, so it is
## stored globally in `user://calibration.cfg` (a ConfigFile) instead of the
## .yavtt project file. Each screen gets one section keyed by a composite of
## its resolution + virtual-desktop position + index — Godot exposes no stable
## per-monitor hardware id cross-platform, and in a fixed play setup those
## attributes are stable across runs.
##
## All methods are static — no instance is needed.

const CONFIG_PATH := "user://calibration.cfg"
const KEY_PPCM := "pixels_per_cm"
const KEY_CALIBRATED := "calibrated"

## Build the stable-ish identity string for a screen (see class comment).
static func screen_key(screen_index: int) -> String:
	var size := DisplayServer.screen_get_size(screen_index)
	var pos := DisplayServer.screen_get_position(screen_index)
	return "screen_%dx%d_at_%d_%d_idx%d" % [size.x, size.y, pos.x, pos.y, screen_index]

## Load every stored calibration as { screen_key: { pixels_per_cm, calibrated } }.
## Returns an empty dictionary if the file is absent or unreadable.
static func load_all() -> Dictionary:
	var result := {}
	var config := ConfigFile.new()
	var err := config.load(CONFIG_PATH)
	if err == ERR_FILE_NOT_FOUND:
		return result
	if err != OK:
		push_warning("ScreenCalibrationStore: could not read '%s': %s" % [CONFIG_PATH, error_string(err)])
		return result
	for key in config.get_sections():
		result[key] = {
			KEY_PPCM: float(config.get_value(key, KEY_PPCM, 0.0)),
			KEY_CALIBRATED: bool(config.get_value(key, KEY_CALIBRATED, false)),
		}
	return result

## Calibration for one screen, or {} if that screen has none stored.
static func get_for(key: String) -> Dictionary:
	return load_all().get(key, {})

## Persist a calibrated value for one screen (calibrated flag = true).
static func save_for(key: String, ppcm: float) -> void:
	var config := ConfigFile.new()
	# Preserve other screens' sections; a missing file is fine here.
	var err := config.load(CONFIG_PATH)
	if err != OK and err != ERR_FILE_NOT_FOUND:
		push_warning("ScreenCalibrationStore: could not read '%s' before save: %s" % [CONFIG_PATH, error_string(err)])
	config.set_value(key, KEY_PPCM, ppcm)
	config.set_value(key, KEY_CALIBRATED, true)
	var save_err := config.save(CONFIG_PATH)
	if save_err != OK:
		push_error("ScreenCalibrationStore: could not write '%s': %s" % [CONFIG_PATH, error_string(save_err)])

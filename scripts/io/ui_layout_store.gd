class_name UILayoutStore
## Per-machine persistence of the master window's UI layout (feature 016).
##
## Like ScreenCalibrationStore, this is machine-local (user://), never part of a
## project: it remembers panel divider positions, the active side-panel tab, and
## the master window size/position between sessions.
##
## All methods are static.

const CONFIG_PATH := "user://ui_layout.cfg"
const SECTION := "layout"

## Load the saved layout as a dictionary; empty if absent/unreadable. Keys present
## only when they were saved: left_split:int, inner_split:int, active_tab:int,
## window_size:Vector2i, window_position:Vector2i, window_maximized:bool, and
## Map Forge's side panels (feature 027): forge_left_split:int, forge_inner_split:int, forge_grid:bool.
static func load_layout() -> Dictionary:
	var config := ConfigFile.new()
	var err := config.load(CONFIG_PATH)
	if err == ERR_FILE_NOT_FOUND:
		return {}
	if err != OK:
		push_warning("UILayoutStore: could not read '%s': %s" % [CONFIG_PATH, error_string(err)])
		return {}
	var result := {}
	for key in ["left_split", "inner_split", "active_tab", "window_size", "window_position",
			"window_maximized", "forge_left_split", "forge_inner_split", "forge_grid"]:
		if config.has_section_key(SECTION, key):
			result[key] = config.get_value(SECTION, key)
	return result

## Persist the given layout keys (only the ones present in `data`).
static func save_layout(data: Dictionary) -> void:
	var config := ConfigFile.new()
	# Preserve any existing values; a missing file is fine.
	var err := config.load(CONFIG_PATH)
	if err != OK and err != ERR_FILE_NOT_FOUND:
		push_warning("UILayoutStore: could not read '%s' before save: %s" % [CONFIG_PATH, error_string(err)])
	for key in data:
		config.set_value(SECTION, key, data[key])
	var save_err := config.save(CONFIG_PATH)
	if save_err != OK:
		push_error("UILayoutStore: could not write '%s': %s" % [CONFIG_PATH, error_string(save_err)])

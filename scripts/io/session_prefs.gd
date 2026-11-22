class_name SessionPrefs
## How this computer handles projects (feature 029): which project to reopen at
## start-up, and whether projects save themselves.
##
## Per machine, like the language and the window layout - it belongs to whoever
## sits at this computer, not to a project. Kept in the same preferences file
## as the language, in a section of its own. `path` exists for the tests, which
## must not touch the real preferences.
##
## All methods are static.

const CONFIG_PATH := "user://preferences.cfg"
const SECTION := "projects"
## How often a modified project saves itself, in seconds.
const AUTOSAVE_SECONDS := 60.0

## The project last opened or saved, "" for none.
static func last_project(path := CONFIG_PATH) -> String:
	return str(_read(path, "last_project", ""))

static func set_last_project(project: String, path := CONFIG_PATH) -> void:
	_write(path, "last_project", project)

## Whether a modified project saves itself. On unless turned off.
static func autosave(path := CONFIG_PATH) -> bool:
	return bool(_read(path, "autosave", true))

static func set_autosave(on: bool, path := CONFIG_PATH) -> void:
	_write(path, "autosave", on)

static func _read(path: String, key: String, fallback: Variant) -> Variant:
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return fallback
	return config.get_value(SECTION, key, fallback)

static func _write(path: String, key: String, value: Variant) -> void:
	var config := ConfigFile.new()
	# Keep whatever else the file holds (the language lives here too).
	var err := config.load(path)
	if err != OK and err != ERR_FILE_NOT_FOUND:
		push_warning("SessionPrefs: could not read '%s': %s" % [path, error_string(err)])
	config.set_value(SECTION, key, value)
	var save_err := config.save(path)
	if save_err != OK:
		push_error("SessionPrefs: could not write '%s': %s" % [path, error_string(save_err)])

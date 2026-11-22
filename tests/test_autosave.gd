extends VttTestCase
## Auto-save and reopening the last project (feature 029).

func _prefs_path() -> String:
	return work_path("prefs_test.cfg")

func test_the_last_project_is_remembered() -> void:
	var path := _prefs_path()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	check_eq(SessionPrefs.last_project(path), "", "di partenza nessuno")
	SessionPrefs.set_last_project("C:/giochi/campagna.yavtt", path)
	check_eq(SessionPrefs.last_project(path), "C:/giochi/campagna.yavtt", "ricordato")
	SessionPrefs.set_last_project("", path)
	check_eq(SessionPrefs.last_project(path), "", "e dimenticato")

func test_auto_save_is_on_unless_turned_off() -> void:
	var path := _prefs_path()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	check(SessionPrefs.autosave(path), "acceso di partenza")
	SessionPrefs.set_autosave(false, path)
	check(not SessionPrefs.autosave(path), "spento")
	SessionPrefs.set_autosave(true, path)

func test_auto_save_writes_a_changed_project() -> void:
	Session.add_map(MapData.new())
	var file := work_path("autosave.yavtt")
	check_eq(Session.save_project(file), "", "salvato una prima volta")
	Session.maps[0].name = "Cripta"
	Session.mark_dirty()
	check_eq(Session.autosave(), "", "salvataggio automatico")
	check(not Session.is_dirty, "niente piu' da salvare")
	var reopened := load_detached(file)
	check_eq(reopened.maps[0].name, "Cripta", "la modifica e' nel file")

func test_auto_save_leaves_untitled_and_unchanged_projects_alone() -> void:
	Session.add_map(MapData.new())
	check(Session.is_dirty and Session.project_path == "", "un progetto mai salvato")
	check_eq(Session.autosave(), "", "non e' un errore")
	check(Session.is_dirty, "ma non ha un file dove andare: resta da salvare")
	var file := work_path("autosave_clean.yavtt")
	Session.save_project(file)
	var before := FileAccess.get_modified_time(file)
	check_eq(Session.autosave(), "", "niente da fare")
	check_eq(FileAccess.get_modified_time(file), before, "il file non viene riscritto")

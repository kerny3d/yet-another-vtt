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
	check(Session.autosave(), "salvataggio automatico")
	check_eq(Session.finish_autosave(), "", "riuscito")
	check(not Session.is_dirty, "niente piu' da salvare")
	var reopened := load_detached(file)
	check_eq(reopened.maps[0].name, "Cripta", "la modifica e' nel file")

func test_auto_save_leaves_untitled_and_unchanged_projects_alone() -> void:
	Session.add_map(MapData.new())
	check(Session.is_dirty and Session.project_path == "", "un progetto mai salvato")
	check(not Session.autosave(), "non parte niente")
	check(Session.is_dirty, "ma non ha un file dove andare: resta da salvare")
	var file := work_path("autosave_clean.yavtt")
	Session.save_project(file)
	var before := FileAccess.get_modified_time(file)
	check(not Session.autosave(), "niente da fare")
	check_eq(FileAccess.get_modified_time(file), before, "il file non viene riscritto")

# --- In the background (feature 054) ----------------------------------------

## The fixture saved to `file_name`, with one change left to save.
func _changed_project(file_name: String) -> String:
	load_fixture()
	var file := work_path(file_name)
	check_eq(Session.save_project(file), "", "precondizione")
	Session.maps[0].name = "Crypt"
	Session.mark_dirty()
	return file

func test_auto_save_ends_by_itself_and_says_so() -> void:
	var file := _changed_project("bg.yavtt")
	var said: Array = []
	var record := func(err: String) -> void: said.append(err)
	Session.autosave_finished.connect(record)
	Session.autosave()
	check(Session.is_dirty, "finche' scrive c'e' ancora da salvare")
	var start := Time.get_ticks_msec()
	while said.is_empty() and Time.get_ticks_msec() - start < 10000:
		await frame()
	Session.autosave_finished.disconnect(record)
	check_eq(said, [""], "finito, una volta sola, senza errori")
	check(not Session.is_dirty, "niente piu' da salvare")
	check_eq(load_detached(file).maps[0].name, "Crypt", "la modifica e' nel file")
	check(not FileAccess.file_exists(file + ".tmp") and not FileAccess.file_exists(file + ".bak"), "nessun resto")

func test_what_changes_while_saving_is_still_to_save() -> void:
	var file := _changed_project("bg_edit.yavtt")
	Session.autosave()
	Session.maps[0].name = "Tower"
	Session.mark_dirty()
	Session.paint_fog(0, Vector2i(40, 40), true)
	check_eq(Session.finish_autosave(), "", "riuscito")
	var saved := load_detached(file)
	check_eq(saved.maps[0].name, "Crypt", "il file ha il progetto di quando e' partito")
	check(not saved.maps[0].fog.is_hidden(Vector2i(40, 40)), "nebbia compresa")
	check(Session.is_dirty, "il resto e' ancora da salvare")
	Session.autosave()
	Session.finish_autosave()
	check_eq(load_detached(file).maps[0].name, "Tower", "e il salvataggio dopo lo prende")

func test_framing_moved_while_saving_is_still_to_keep() -> void:
	_changed_project("bg_framing.yavtt")
	Session.autosave()
	Session.set_player_zoom(3.0)
	Session.finish_autosave()
	check(Session.framing_moved, "l'inquadratura nuova resta da tenere")

func test_only_one_auto_save_at_a_time() -> void:
	_changed_project("bg_one.yavtt")
	check(Session.autosave(), "parte")
	check(not Session.autosave(), "il secondo aspetta il suo turno")
	Session.finish_autosave()

func test_a_failed_auto_save_changes_nothing() -> void:
	var file := _changed_project("bg_fail.yavtt")
	var md5 := FileAccess.get_md5(file)
	Session.maps[1].image_path = work_path("vanished.png")
	Session.set_player_zoom(3.0)
	Session.autosave()
	check(Session.finish_autosave() != "", "si sa che e' fallito")
	check(Session.is_dirty and Session.framing_moved, "resta tutto da salvare")
	check_eq(FileAccess.get_md5(file), md5, "il file di prima e' intatto")

func test_saving_by_hand_waits_for_the_auto_save() -> void:
	var file := _changed_project("bg_hand.yavtt")
	Session.autosave()
	Session.maps[0].name = "Tower"
	check_eq(Session.save_project(file), "", "a mano riesce")
	check(not Session.is_dirty, "tutto salvato")
	check_eq(load_detached(file).maps[0].name, "Tower", "vince l'ultimo")

func test_opening_a_project_waits_for_the_auto_save() -> void:
	var file := _changed_project("bg_open.yavtt")
	Session.autosave()
	check_eq(Session.load_project(file), "", "lo stesso file si riapre")
	check_eq(Session.maps[0].name, "Crypt", "gia' salvato")
	Session.maps[0].name = "Tower"
	Session.mark_dirty()
	Session.autosave()
	Session.new_project()
	check(Session.project_path == "" and not Session.is_dirty, "il progetto nuovo non eredita niente")
	check_eq(load_detached(file).maps[0].name, "Tower", "e quello di prima e' salvato")

extends VttTestCase
## Opening and saving when something is wrong (feature 051): a file made to do
## harm, damaged, incomplete, or a disk that stops taking data.

const IMAGE := "res://assets/forge/tile_grass.png"

## An archive with `project` as its project.json (any value, not only a
## dictionary) and `files` (key -> bytes) next to it.
func _archive(file_name: String, project: Variant, files := {}) -> String:
	var path := work_path(file_name)
	var zip := ZIPPacker.new()
	zip.open(path)
	for key in files:
		zip.start_file(key)
		zip.write_file(files[key])
		zip.close_file()
	zip.start_file("project.json")
	zip.write_file(JSON.stringify(project).to_utf8_buffer())
	zip.close_file()
	zip.close()
	return path

func _project(image_key: String) -> Dictionary:
	return {"version": "1", "player_map_index": 0,
		"maps": [{"id": "m1", "name": "Forest", "image": image_key}], "players": [], "audio": []}

func _image() -> PackedByteArray:
	return FileAccess.get_file_as_bytes(IMAGE)

# --- Nothing is written outside the assets folder ---------------------------

func test_an_asset_never_lands_outside_the_assets_folder() -> void:
	var root := ProjectSettings.globalize_path(ProjectFile.TMP_DIR).simplify_path() + "/"
	var escaped := ProjectSettings.globalize_path("user://escaped_051.png")
	DirAccess.remove_absolute(escaped)
	for key in ["maps/../../escaped_051.png", "../escaped_051.png", "maps\\..\\..\\escaped_051.png",
			"/escaped_051.png", "maps/.. /.. /escaped_051.png", "maps/x.png:stream", "maps/CON.png"]:
		var path := _archive("evil.yavtt", _project(key), {key: _image()})
		check_eq(ProjectFile.load_file(path, Session), "", "'%s': il progetto si apre lo stesso" % key)
		var image_path := Session.maps[0].image_path
		check(image_path.simplify_path().begins_with(root), "'%s' e' finito in '%s'" % [key, image_path])
		check_eq(FileAccess.get_md5(image_path), FileAccess.get_md5(IMAGE), "'%s': l'immagine e' la sua" % key)
		check(not FileAccess.file_exists(escaped), "'%s' e' uscito dalla cartella" % key)
		DirAccess.remove_absolute(escaped)

# --- A damaged project.json is refused, the open project stays --------------

func test_a_malformed_project_is_refused_and_the_open_one_stays() -> void:
	var copy := fixture_copy()
	check_eq(Session.load_project(copy), "", "precondizione")
	var before := snapshot(Session)
	var good := _project("")
	var cases := {
		"una lista": [],
		"un testo": "ciao",
		"niente": null,
		"mappe che non sono una lista": good.merged({"maps": 3}, true),
		"una mappa che non e' un dizionario": good.merged({"maps": [1]}, true),
		"nome della mappa sbagliato": good.merged({"maps": [{"name": []}]}, true),
		"nebbia a meta'": good.merged({"maps": [{"fog": [[1]]}]}, true),
		"casella del nemico sbagliata": good.merged({"maps": [{"enemies": [{"cell": ["a", {}]}]}]}, true),
		"allineamento sbagliato": good.merged({"maps": [{"align": []}]}, true),
		"giocatore sbagliato": good.merged({"players": ["x"]}, true),
		"posizioni sbagliate": good.merged({"players": [{"positions": {"m1": 4}}]}, true),
		"volume sbagliato": good.merged({"audio": [{"volume": []}]}, true),
		"inquadratura sbagliata": good.merged({"player_view": {"zoom": {}}}, true),
		"disegno sbagliato": good.merged({"maps": [{"forge": {"features": 5}}]}, true),
		"versione futura": good.merged({"version": "99"}, true),
	}
	for label in cases:
		var err := Session.load_project(_archive("malformed.yavtt", cases[label]))
		check(err != "", "%s: deve essere rifiutato" % label)
		check_eq(Session.project_path, copy, "%s: resta aperto il progetto di prima" % label)
		check_eq(snapshot(Session), before, "%s: il progetto aperto non cambia" % label)

# --- Missing assets are said, and never dropped by an automatic save --------

func test_missing_assets_are_listed() -> void:
	var project := _project("maps/gone.png")
	project["players"] = [{"id": "p1", "name": "Rowan", "token": "tokens/gone.png"}]
	project["audio"] = [{"label": "Rain", "file": "audio/gone.ogg"}]
	check_eq(Session.load_project(_archive("missing.yavtt", project)), "", "si apre lo stesso")
	check_eq(Array(Session.missing_assets), ["Forest", "Rowan", "Rain"], "si sa che cosa manca")
	Session.new_project()
	check(Session.missing_assets.is_empty(), "un progetto nuovo non ha niente di mancante")

func test_a_complete_project_misses_nothing() -> void:
	load_fixture()
	check(Session.missing_assets.is_empty(), "il fixture e' completo")

func test_automatic_saves_wait_when_assets_are_missing() -> void:
	var path := _archive("missing_auto.yavtt", _project("maps/gone.png"))
	Session.load_project(path)
	var md5 := FileAccess.get_md5(path)
	Session.set_master_view(0, 2.0, Vector2(5, 5))
	check_eq(Session.keep_framing(), "", "chiudere non e' un errore")
	check_eq(FileAccess.get_md5(path), md5, "chiudendo il file resta com'era")
	Session.mark_dirty()
	check(not Session.autosave(), "l'auto-save aspetta")
	check_eq(FileAccess.get_md5(path), md5, "l'auto-save non tocca il file")
	check(Session.is_dirty, "le modifiche restano da salvare")
	# Saving by hand is the master's decision: from there on all is normal.
	check_eq(Session.save_project(path), "", "a mano si salva")
	check(Session.missing_assets.is_empty(), "da qui il progetto e' completo")
	Session.maps[0].name = "Wood"
	Session.mark_dirty()
	Session.autosave()
	Session.finish_autosave()
	check_eq(load_detached(path).maps[0].name, "Wood", "l'auto-save riprende")

func test_the_warning_names_the_file_and_what_is_missing() -> void:
	# Without the master window: it would write this computer's preferences.
	var text := ProjectFile.missing_message("C:/games/missing.yavtt", ["Forest", "Rain"])
	check(text.contains("'missing.yavtt'") and text.contains("Forest\nRain"), "dice file e nomi (%s)" % text)

# --- An incomplete archive never replaces a good one ------------------------

func test_a_truncated_archive_is_recognised() -> void:
	load_fixture()
	var path := work_path("whole.yavtt")
	check_eq(ProjectFile.save(path, Session), "", "salvato")
	var reader := ZIPReader.new()
	reader.open(path)
	var sizes := {}
	for key in reader.get_files():
		sizes[key] = reader.read_file(key).size()
	reader.close()
	check_eq(ProjectFile.archive_problem(path, sizes), "", "un archivio intero va bene")
	var bytes := FileAccess.get_file_as_bytes(path)
	for keep in [0, 100, bytes.size() / 2, bytes.size() - 10]:
		var cut := work_path("cut.yavtt")
		var f := FileAccess.open(cut, FileAccess.WRITE)
		f.store_buffer(bytes.slice(0, keep))
		f.close()
		check(ProjectFile.archive_problem(cut, sizes) != "", "troncato a %d byte va riconosciuto" % keep)
	sizes["maps/never_written.png"] = 10
	check(ProjectFile.archive_problem(path, sizes) != "", "un file che manca va riconosciuto")

func test_an_entry_shorter_than_expected_is_recognised() -> void:
	var path := _archive("short.yavtt", {}, {"maps/a.png": PackedByteArray([1, 2, 3])})
	check(ProjectFile.archive_problem(path, {"maps/a.png": 4}) != "", "un file piu' corto va riconosciuto")
	check_eq(ProjectFile.archive_problem(path, {"maps/a.png": 3}), "", "uno intero va bene")

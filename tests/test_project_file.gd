extends VttTestCase
## The .yavtt project file, exercised on the fixture (tests/fixtures/sample.yavtt).
##
## The first group pins down what already works - a project survives a save and
## a reopen intact - so the fixes below cannot quietly break it. The rest are
## regression tests for the data-loss bugs found in the review (C2-C5), written
## before the fixes and expected to fail until they land.

# --- What already works ----------------------------------------------------

func test_fixture_loads_completely() -> void:
	load_fixture()
	check(Session.maps.size() >= 3, "il fixture deve avere almeno 3 mappe (ne ha %d)" % Session.maps.size())
	check(not Session.players.is_empty(), "il fixture deve avere dei giocatori")
	for map in Session.maps:
		check(Image.load_from_file(map.image_path) != null,
			"l'immagine della mappa '%s' deve essere leggibile" % map.name)
	for track in Session.audio_tracks:
		check(AudioTrackData.load_stream(track.audio_path) != null,
			"la traccia '%s' deve essere decodificabile" % track.label)
	for player in Session.players:
		check(player.icon == "" or TokenLibrary.has(player.icon),
			"l'icona '%s' di %s deve esistere nella libreria" % [player.icon, player.player_name])

func test_round_trip_preserves_the_whole_project() -> void:
	load_fixture()
	var before := snapshot(Session)
	var out := work_path("round_trip.yavtt")
	check_eq(ProjectFile.save(out, Session), "", "il salvataggio deve riuscire")
	check_eq(snapshot(load_detached(out)), before,
		"riaprendo il progetto salvato tutto deve essere identico")

func test_round_trip_is_stable_when_repeated() -> void:
	load_fixture()
	var first := work_path("first.yavtt")
	ProjectFile.save(first, Session)
	var reopened := load_detached(first)
	var second := work_path("second.yavtt")
	ProjectFile.save(second, reopened)
	check_eq(snapshot(load_detached(second)), snapshot(reopened),
		"salvare un progetto riaperto non deve alterarlo")

func test_enemies_survive_a_round_trip() -> void:
	load_fixture()
	var goblin := Session.add_enemy(0, "Goblin", Color(0.7, 0.2, 0.2), 1, "goblin")
	Session.move_enemy(goblin, Vector2i(4, 5))
	var dragon := Session.add_enemy(1, "Drago", Color(0.2, 0.6, 0.3), 3, "dragon")
	Session.set_enemy_dead(dragon, true)
	Session.clone_enemy(0, goblin)
	var before := snapshot(Session)
	var out := work_path("enemies.yavtt")
	ProjectFile.save(out, Session)
	check_eq(snapshot(load_detached(out)), before, "nemici, icone, taglie e morti devono sopravvivere")

# --- C2: assets with the same file name -------------------------------------

func test_c2_maps_with_the_same_file_name_keep_their_own_image() -> void:
	load_fixture()
	# Two different images that happen to share a name, as two "map.jpg" taken
	# from two different folders would.
	var a := work_path("a/map.jpg")
	var b := work_path("b/map.jpg")
	DirAccess.make_dir_recursive_absolute(a.get_base_dir())
	DirAccess.make_dir_recursive_absolute(b.get_base_dir())
	DirAccess.copy_absolute(Session.maps[0].image_path, a)
	DirAccess.copy_absolute(Session.maps[1].image_path, b)
	check(FileAccess.get_md5(a) != FileAccess.get_md5(b), "precondizione: le due immagini devono essere diverse")
	Session.maps[0].image_path = a
	Session.maps[1].image_path = b
	var out := work_path("same_name.yavtt")
	ProjectFile.save(out, Session)
	var reopened := load_detached(out)
	check_eq(FileAccess.get_md5(reopened.maps[0].image_path), FileAccess.get_md5(a),
		"la prima mappa deve riavere la sua immagine")
	check_eq(FileAccess.get_md5(reopened.maps[1].image_path), FileAccess.get_md5(b),
		"la seconda mappa deve riavere la sua immagine, non quella della prima")

# --- C3: a failed save must not destroy the previous file -------------------

func test_c3_failed_save_leaves_the_previous_file_intact() -> void:
	load_fixture()
	var out := work_path("keep_me.yavtt")
	check_eq(ProjectFile.save(out, Session), "", "il primo salvataggio deve riuscire")
	var good := snapshot(load_detached(out))
	var md5_before := FileAccess.get_md5(out)
	Session.maps[1].image_path = work_path("sparito.png")
	var err := ProjectFile.save(out, Session)
	check(err != "", "salvare con un'immagine mancante deve fallire")
	check_eq(FileAccess.get_md5(out), md5_before, "il file salvato in precedenza deve restare identico")
	check_eq(snapshot(load_detached(out)), good, "il progetto precedente deve ancora riaprirsi intero")

# --- C4 / C5: failures must be reported -------------------------------------
# Called dynamically: today these methods return nothing, and a static call to a
# void method's result would not even compile.

func test_c4_save_failure_is_reported_even_for_an_unmodified_project() -> void:
	load_fixture()
	Session.is_dirty = false
	Session.maps[0].image_path = work_path("sparito.png")
	var result: Variant = Session.call("save_project", work_path("c4.yavtt"))
	check(result is String and result != "",
		"save_project deve restituire il motivo del fallimento (restituisce %s)" % [result])

func test_c4_successful_save_reports_no_error() -> void:
	load_fixture()
	var result: Variant = Session.call("save_project", work_path("c4_ok.yavtt"))
	check_eq(result, "", "un salvataggio riuscito deve restituire una stringa vuota")

func test_c5_failed_open_is_reported_and_keeps_the_current_project() -> void:
	var copy := fixture_copy()
	Session.call("load_project", copy)
	var before := snapshot(Session)
	var corrupt := work_path("corrotto.yavtt")
	var f := FileAccess.open(corrupt, FileAccess.WRITE)
	f.store_string("questo non e' uno zip")
	f.close()
	var result: Variant = Session.call("load_project", corrupt)
	check(result is String and result != "",
		"load_project deve restituire il motivo del fallimento (restituisce %s)" % [result])
	check_eq(Session.project_path, copy, "il progetto corrente deve restare quello aperto")
	check_eq(snapshot(Session), before, "il progetto corrente non deve essere toccato")

# --- Minor: the master's map is remembered ----------------------------------

func test_master_map_is_remembered_on_reopen() -> void:
	load_fixture()
	Session.switch_master_map(1)
	var out := work_path("master_map.yavtt")
	ProjectFile.save(out, Session)
	Session.new_project()
	ProjectFile.load_file(out, Session)
	check_eq(Session.master_map_index, 1, "il progetto deve riaprirsi sulla mappa che il master stava usando")

func test_c3_saving_over_an_existing_file_replaces_it_cleanly() -> void:
	# The everyday Ctrl+S: the atomic save must still replace the file, and must
	# not leave its temporary or backup copy behind.
	load_fixture()
	var out := work_path("ctrl_s.yavtt")
	check_eq(ProjectFile.save(out, Session), "", "il primo salvataggio deve riuscire")
	Session.maps[0].name = "Rinominata"
	check_eq(ProjectFile.save(out, Session), "", "salvare sopra il file esistente deve riuscire")
	check_eq(load_detached(out).maps[0].name, "Rinominata", "il file deve contenere la versione nuova")
	check(not FileAccess.file_exists(out + ".tmp"), "non deve restare il file .tmp")
	check(not FileAccess.file_exists(out + ".bak"), "non deve restare il file .bak")

extends VttTestCase
## Projects saved by older versions must keep opening.
##
## The first play-testing project used to cover this by being old itself; once saved
## in the current format it no longer can. This builds a small archive the way
## the app wrote them before the 2026-11 fixes - assets named after their file
## name, no master_map_index - so that path stays tested on its own.

func _legacy_archive() -> String:
	var path := work_path("legacy.yavtt")
	var image := FileAccess.get_file_as_bytes("res://assets/forge/tile_grass.png")
	var token := FileAccess.get_file_as_bytes("res://assets/tokens/goblin.png")
	var project := {
		"version": "1",
		"player_map_index": 0,
		"maps": [{
			"id": "legacy_map", "name": "Vecchia", "map_type": 0, "rotation": 0,
			"image": "maps/mappa.png",
			# Pre-017 grid block: alignment is migrated from it.
			"grid": {"cell_size_px": 64, "offset_x": 0, "offset_y": 0},
			"fog": [[1, 1], [2, 1]], "enemies": [],
		}],
		"players": [{
			"id": "legacy_player", "name": "Vecchio", "token": "tokens/mappa.png",
			"always_visible": true, "token_color": [1, 0, 0],
			"positions": {"legacy_map": [3, 3]},
		}],
		"audio": [],
	}
	var zip := ZIPPacker.new()
	zip.open(path)
	# Same file name in two folders: an older archive can hold exactly this.
	for entry in [["maps/mappa.png", image], ["tokens/mappa.png", token]]:
		zip.start_file(entry[0])
		zip.write_file(entry[1])
		zip.close_file()
	zip.start_file("project.json")
	zip.write_file(JSON.stringify(project).to_utf8_buffer())
	zip.close_file()
	zip.close()
	return path

func test_an_archive_in_the_old_format_still_opens() -> void:
	var path := _legacy_archive()
	check_eq(ProjectFile.load_file(path, Session), "", "un progetto nel formato vecchio deve aprirsi")
	check_eq(Session.maps.size(), 1, "la mappa deve esserci")
	var map := Session.maps[0]
	check_eq(FileAccess.get_md5(map.image_path), FileAccess.get_md5("res://assets/forge/tile_grass.png"),
		"l'immagine della mappa deve essere la sua")
	check_eq(FileAccess.get_md5(Session.players[0].token_path), FileAccess.get_md5("res://assets/tokens/goblin.png"),
		"il token, che nell'archivio ha lo stesso nome file della mappa, deve restare il suo")
	check_eq(snappedf(map.map_scale, 0.0001), snappedf(MapData.GRID_CELL_UNIT / 64.0, 0.0001),
		"l'allineamento deve essere migrato dal vecchio blocco griglia")
	check(map.fog.is_hidden(Vector2i(2, 1)), "la fog deve esserci")
	check_eq(Session.master_map_index, 0, "senza master_map_index si apre sulla prima mappa")

func test_an_old_archive_saved_again_uses_the_current_format() -> void:
	ProjectFile.load_file(_legacy_archive(), Session)
	var out := work_path("legacy_resaved.yavtt")
	check_eq(ProjectFile.save(out, Session), "", "risalvarlo deve riuscire")
	var reader := ZIPReader.new()
	reader.open(out)
	var files := reader.get_files()
	var data: Dictionary = JSON.parse_string(reader.read_file("project.json").get_string_from_utf8())
	reader.close()
	check(files.has("maps/legacy_map.png"), "l'immagine deve essere salvata sotto l'id della mappa (%s)" % str(files))
	check(files.has("tokens/legacy_player.png"), "il token sotto l'id del giocatore (%s)" % str(files))
	check(data.has("master_map_index"), "il formato attuale registra la mappa del master")
	check(not data["maps"][0].has("grid"), "il vecchio blocco griglia non deve essere riscritto")

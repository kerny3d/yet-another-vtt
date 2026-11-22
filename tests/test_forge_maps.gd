extends VttTestCase
## Maps drawn in Map Forge live in the project (feature 025): the drawing is
## saved with it and comes back editable, and the map sits on the grid without
## being aligned by hand.

func _sample_document() -> ForgeDocument:
	var doc := ForgeDocument.new()
	var forest := ForgeFeature.make("area", "forest",
		PackedVector2Array([Vector2(100, 100), Vector2(400, 120), Vector2(300, 380)]), 42)
	forest.density = 1.5
	forest.name = "Bosco Vecchio"
	doc.features.append(forest)
	var river := ForgeFeature.make("path", "river",
		PackedVector2Array([Vector2(0, 500), Vector2(700, 450), Vector2(1400, 520)]), 7)
	river.name = "Fiume"
	river.visible = false
	doc.features.append(river)
	return doc

func _same_features(a: ForgeDocument, b: ForgeDocument) -> bool:
	return JSON.stringify(a.to_dict()) == JSON.stringify(b.to_dict())

func test_a_document_survives_a_round_trip() -> void:
	var doc := _sample_document()
	var copy := ForgeDocument.from_dict(JSON.parse_string(JSON.stringify(doc.to_dict())))
	check(_same_features(doc, copy), "il documento torna uguale dal JSON")
	check_eq(copy.features[0].density, 1.5, "la densita'")
	check_eq(copy.features[1].mode, "path", "il tipo")
	check_eq(copy.canvas_size(), Vector2i(1400, 1000), "la tela di sempre: 28 x 20 celle da 50 px")

func test_a_copy_shares_nothing() -> void:
	var doc := _sample_document()
	var copy := doc.duplicate_document()
	copy.features[0].anchors[0] = Vector2(9, 9)
	copy.features.pop_back()
	check_eq(doc.features.size(), 2, "togliere dalla copia non tocca l'originale")
	check_eq(doc.features[0].anchors[0], Vector2(100, 100), "spostare un'ancora nella copia non tocca l'originale")

func test_broken_entries_are_skipped() -> void:
	var doc := ForgeDocument.from_dict({"features": [
		"rubbish", {"mode": "area", "key": "grass", "anchors": [[0, 0], [10, 0]]},
		{"mode": "path", "key": "road", "anchors": [[0, 0], [10, 0]]}]})
	check_eq(doc.features.size(), 1, "un'area con due ancore non e' un'area; una strada si'")

func test_a_forge_map_is_on_the_grid() -> void:
	var map := ForgeMaps.make_map(_sample_document(), "user://x.png", "Bosco")
	check_eq(map.map_scale, MapData.GRID_CELL_UNIT / 50.0, "una cella della tela e' una cella della griglia")
	check_eq(map.map_offset, Vector2.ZERO, "dall'angolo in alto a sinistra")
	check(map.forge != null, "la mappa porta con se' il disegno")
	check_eq(map.name, "Bosco", "il nome")

func test_the_drawing_is_saved_with_the_project() -> void:
	var image := Image.create(1400, 1000, false, Image.FORMAT_RGB8)
	image.fill(Color.DARK_GREEN)
	var image_path := work_path("forge_map.png")
	image.save_png(image_path)
	Session.add_map(ForgeMaps.make_map(_sample_document(), image_path, "Bosco"))
	var out := work_path("forge_project.yavtt")
	check_eq(Session.save_project(out), "", "il progetto si salva")
	var reopened := load_detached(out)
	var map: MapData = reopened.maps[0]
	check(map.forge != null, "riaperto, il disegno c'e' ancora")
	if map.forge != null:
		check(_same_features(map.forge, _sample_document()), "ed e' lo stesso")
	check(map.image_path != "" and FileAccess.file_exists(map.image_path), "e anche l'immagine")

func test_ordinary_maps_carry_no_drawing() -> void:
	var map := MapData.new()
	map.image_path = "res://icon.svg"
	Session.add_map(map)
	var out := work_path("plain_project.yavtt")
	Session.save_project(out)
	check(load_detached(out).maps[0].forge == null, "una mappa da immagine resta una mappa da immagine")

func test_updating_a_forge_map_keeps_what_is_on_it() -> void:
	var image_path := work_path("forge_v1.png")
	Image.create(1400, 1000, false, Image.FORMAT_RGB8).save_png(image_path)
	Session.add_map(ForgeMaps.make_map(_sample_document(), image_path, "Bosco"))
	var map := Session.maps[0]
	map.fog.set_cell(Vector2i(3, 4), true)
	var goblin := Session.add_enemy(0, "Goblin", Color.RED)
	var changed := [-1]
	Session.map_image_changed.connect(func(index: int) -> void: changed[0] = index)
	var edited := _sample_document()
	edited.features.pop_back()
	var image_v2 := work_path("forge_v2.png")
	Image.create(1400, 1000, false, Image.FORMAT_RGB8).save_png(image_v2)
	Session.update_forge_map(0, edited, image_v2)
	check_eq(map.forge.features.size(), 1, "il disegno nuovo")
	check_eq(map.image_path, image_v2, "l'immagine nuova")
	check(map.fog.is_hidden(Vector2i(3, 4)), "la nebbia resta")
	check(map.enemies.has(goblin), "i nemici restano")
	check_eq(changed[0], 0, "le viste vengono avvisate")
	check(Session.is_dirty, "il progetto va salvato")

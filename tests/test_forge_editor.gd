extends VttTestCase
## The Map Forge editor (feature 027): named, hideable elements in a list,
## painted with a brush and confirmed with Enter, in the app's own look.

func _doc(features: Array) -> ForgeDocument:
	return ForgeDocument.from_dict({"format": 1, "size_cells": [28, 20], "features": features})

const SQUARE := [[100, 100], [400, 100], [400, 400], [100, 400]]

# --- Names and visibility ------------------------------------------------------

func test_names_and_visibility_are_saved() -> void:
	var doc := _doc([{"mode": "area", "key": "forest", "seed": 1, "anchors": SQUARE,
		"name": "Bosco Vecchio", "visible": false}])
	var again := ForgeDocument.from_dict(doc.to_dict())
	check_eq(again.features[0].name, "Bosco Vecchio", "il nome resta")
	check(not again.features[0].visible, "e anche il fatto che sia nascosto")

func test_old_drawings_get_default_names() -> void:
	var doc := _doc([
		{"mode": "area", "key": "forest", "seed": 1, "anchors": SQUARE},
		{"mode": "area", "key": "forest", "seed": 2, "anchors": SQUARE},
		{"mode": "path", "key": "river", "seed": 3, "anchors": [[0, 0], [100, 100]]}])
	var forest := ForgeDocument.type_label("forest")
	check_eq(doc.features[0].name, forest + " 1", "il primo bosco")
	check_eq(doc.features[1].name, forest + " 2", "il secondo")
	check_eq(doc.features[2].name, ForgeDocument.type_label("river") + " 1", "ogni tipo conta per se'")
	for f in doc.features:
		check(f.visible, "tutto visibile")

func test_a_new_element_takes_a_free_number() -> void:
	var doc := _doc([
		{"mode": "area", "key": "forest", "seed": 1, "anchors": SQUARE, "name": ForgeDocument.type_label("forest") + " 1"},
		{"mode": "area", "key": "forest", "seed": 2, "anchors": SQUARE, "name": ForgeDocument.type_label("forest") + " 3"}])
	check_eq(doc.next_name("forest"), ForgeDocument.type_label("forest") + " 2", "il primo numero libero")
	check_eq(doc.next_name("water"), ForgeDocument.type_label("water") + " 1", "un tipo nuovo parte da 1")

func test_hidden_elements_are_not_drawn() -> void:
	var forge := _open([{"mode": "area", "key": "forest", "seed": 1, "anchors": SQUARE, "visible": false}])
	await frame()
	var board: Node2D = forge.find_child("Board", true, false)
	var trees := 0
	for node in board.find_children("*", "MultiMeshInstance2D", true, false):
		if (node as MultiMeshInstance2D).texture.resource_path.contains("tree_"):
			trees += 1
	check_eq(trees, 0, "un bosco nascosto non ha alberi sulla mappa")

func _open(features: Array) -> MapForge:
	var forge := preload("res://scenes/forge/map_forge.tscn").instantiate() as MapForge
	host.add_child(forge)
	_views.append(forge)
	forge.open_document(_doc(features))
	return forge

# --- Painting ------------------------------------------------------------------

func _covered(rings: Array, point: Vector2) -> bool:
	for ring in rings:
		if Geometry2D.is_point_in_polygon(point, ring):
			return true
	return false

func test_painted_strokes_become_one_shape() -> void:
	var mask := ForgeMask.new()
	mask.stroke(PackedVector2Array([Vector2(100, 100), Vector2(300, 100)]), 30.0, true)
	mask.stroke(PackedVector2Array([Vector2(300, 100), Vector2(300, 300)]), 30.0, true)
	var rings := mask.rings()
	check_eq(rings.size(), 1, "due pennellate che si toccano fanno una forma")
	check(_covered(rings, Vector2(200, 100)) and _covered(rings, Vector2(300, 250)), "che copre entrambe")
	check(not _covered(rings, Vector2(150, 250)), "e non il resto")

func test_erasing_takes_a_bite() -> void:
	var mask := ForgeMask.new()
	mask.stroke(PackedVector2Array([Vector2(100, 200), Vector2(500, 200)]), 60.0, true)
	mask.stroke(PackedVector2Array([Vector2(500, 120), Vector2(500, 280)]), 50.0, false)
	var rings := mask.rings()
	check(_covered(rings, Vector2(200, 200)), "il resto c'e'")
	check(not _covered(rings, Vector2(510, 200)), "il morso no")

func test_separate_blobs_are_separate_areas() -> void:
	var mask := ForgeMask.new()
	mask.stroke(PackedVector2Array([Vector2(100, 100)]), 40.0, true)
	mask.stroke(PackedVector2Array([Vector2(600, 600)]), 40.0, true)
	check_eq(mask.rings().size(), 2, "due macchie, due aree")

func test_a_stray_click_is_ignored() -> void:
	var mask := ForgeMask.new()
	mask.stroke(PackedVector2Array([Vector2(100, 100)]), 3.0, true)
	check(mask.rings().is_empty(), "un puntino non e' un'area")
	check(mask.is_empty(), "e la pittura e' vuota")

func test_everything_erased_is_nothing() -> void:
	var mask := ForgeMask.new()
	mask.stroke(PackedVector2Array([Vector2(200, 200)]), 30.0, true)
	mask.stroke(PackedVector2Array([Vector2(200, 200)]), 60.0, false)
	check(mask.rings().is_empty(), "tutto cancellato, niente da aggiungere")

func test_an_existing_area_can_be_repainted() -> void:
	var mask := ForgeMask.new()
	mask.fill(PackedVector2Array([Vector2(100, 100), Vector2(300, 100), Vector2(300, 300), Vector2(100, 300)]))
	mask.stroke(PackedVector2Array([Vector2(300, 200), Vector2(450, 200)]), 30.0, true)
	var rings := mask.rings()
	check_eq(rings.size(), 1, "una forma sola")
	check(_covered(rings, Vector2(150, 150)) and _covered(rings, Vector2(430, 200)), "quella di prima, allungata")

func test_a_hole_is_noticed() -> void:
	var mask := ForgeMask.new()
	mask.fill(PackedVector2Array([Vector2(100, 100), Vector2(500, 100), Vector2(500, 500), Vector2(100, 500)]))
	check(not mask.has_holes(), "nessun buco")
	mask.stroke(PackedVector2Array([Vector2(300, 300)]), 40.0, false)
	check(mask.has_holes(), "un buco in mezzo si nota (le aree non ne hanno)")

# --- The editor ----------------------------------------------------------------

func _blank() -> MapForge:
	return _open([])

func test_paint_and_confirm_makes_an_area() -> void:
	var forge := _blank()
	forge.set_terrain("forest")
	forge.paint(PackedVector2Array([Vector2(200, 200), Vector2(400, 220)]))
	forge.paint(PackedVector2Array([Vector2(400, 220), Vector2(420, 400)]))
	check_eq(forge.elements().size(), 0, "finche' non si conferma, niente cambia")
	forge.confirm()
	check_eq(forge.elements().size(), 1, "Invio: un'area")
	var area := forge.elements()[0]
	check_eq(area.key, "forest", "del terreno scelto")
	check_eq(area.name, ForgeDocument.type_label("forest") + " 1", "con il suo nome")
	check(area.contains(Vector2(300, 210), 0.0) and area.contains(Vector2(415, 330), 0.0), "che copre la pittura")
	check(area.anchors.size() < 60, "con pochi punti modificabili (%d)" % area.anchors.size())
	check_eq(forge.selected_index(), 0, "e selezionata")

func test_escape_throws_the_painting_away() -> void:
	var forge := _blank()
	forge.paint(PackedVector2Array([Vector2(200, 200), Vector2(400, 200)]))
	forge.cancel()
	forge.confirm()
	check(forge.elements().is_empty(), "Esc: niente")

func test_two_blobs_two_areas() -> void:
	var forge := _blank()
	forge.paint(PackedVector2Array([Vector2(200, 200)]))
	forge.paint(PackedVector2Array([Vector2(900, 700)]))
	forge.confirm()
	check_eq(forge.elements().size(), 2, "due macchie, due aree")

func test_changing_tool_confirms_the_painting() -> void:
	var forge := _blank()
	forge.paint(PackedVector2Array([Vector2(200, 200), Vector2(300, 200)]))
	forge.set_tool("select")
	check_eq(forge.elements().size(), 1, "la pittura non va persa")

func test_repainting_the_selection_grows_it() -> void:
	var forge := _open([{"mode": "area", "key": "sand", "seed": 1, "anchors": SQUARE}])
	forge.select_element(0)
	forge.set_tool("brush")
	forge.paint(PackedVector2Array([Vector2(400, 250), Vector2(600, 250)]))
	forge.confirm()
	check_eq(forge.elements().size(), 1, "nessun elemento nuovo")
	check(forge.elements()[0].contains(Vector2(560, 250), 0.0), "l'area si e' allungata")
	check(forge.elements()[0].contains(Vector2(150, 150), 0.0), "e il resto c'e' ancora")

func test_erasing_all_of_the_selection_deletes_it() -> void:
	var forge := _open([{"mode": "area", "key": "sand", "seed": 1, "anchors": SQUARE}])
	forge.select_element(0)
	forge.set_tool("brush")
	forge.set_brush_radius(160.0)
	forge.paint(PackedVector2Array([Vector2(180, 180), Vector2(320, 320), Vector2(180, 320), Vector2(320, 180)]), false)
	forge.confirm()
	check(forge.elements().is_empty(), "cancellata tutta, l'area non c'e' piu'")
	forge.undo()
	check_eq(forge.elements().size(), 1, "e Annulla la riporta")

func test_a_freehand_stroke_becomes_a_few_points() -> void:
	var forge := _blank()
	forge.set_terrain("river")
	check_eq(forge.current_tool(), "stroke", "un fiume si traccia")
	var line := PackedVector2Array()
	for i in 80:
		line.append(Vector2(100 + i * 10, 500 + sin(i * 0.15) * 80))
	forge.draw_stroke(line)
	forge.confirm()
	check_eq(forge.elements().size(), 1, "un fiume")
	var river := forge.elements()[0]
	check_eq(river.mode, "path", "e' un tratto")
	check(river.anchors.size() >= 3 and river.anchors.size() < 20, "con pochi punti (%d)" % river.anchors.size())

func test_the_polygon_tool_clicks_corners() -> void:
	var forge := _blank()
	forge.set_terrain("sand")
	forge.set_tool("polygon")
	forge.add_corner(Vector2(100, 100))
	forge.add_corner(Vector2(300, 100))
	forge.confirm()
	check(forge.elements().is_empty(), "due angoli non bastano")
	for p in [Vector2(100, 100), Vector2(300, 100), Vector2(300, 300), Vector2(100, 300)]:
		forge.add_corner(p)
	forge.confirm()
	check_eq(forge.elements().size(), 1, "quattro si'")
	check_eq(forge.elements()[0].anchors.size(), 4, "con quegli angoli")

func test_the_drawing_order_can_be_changed() -> void:
	var forge := _open([
		{"mode": "area", "key": "forest", "seed": 1, "anchors": SQUARE, "name": "Bosco"},
		{"mode": "area", "key": "grass", "seed": 2, "anchors": SQUARE, "name": "Radura"}])
	forge.select_element(1)
	forge.move_element(0, 1)
	check_eq(forge.elements()[1].name, "Bosco", "il bosco ora sta sopra")
	check_eq(forge.selected_index(), 0, "la selezione segue l'elemento")
	forge.undo()
	check_eq(forge.elements()[1].name, "Radura", "Annulla rimette l'ordine")

func test_rename_hide_and_delete() -> void:
	var forge := _open([{"mode": "area", "key": "forest", "seed": 1, "anchors": SQUARE}])
	forge.rename_element(0, "  Bosco Vecchio ")
	check_eq(forge.elements()[0].name, "Bosco Vecchio", "rinominato")
	forge.rename_element(0, "")
	check_eq(forge.elements()[0].name, ForgeDocument.type_label("forest") + " 1", "un nome vuoto torna quello predefinito")
	forge.set_element_visible(0, false)
	forge.select_element(0)
	check_eq(forge.selected_index(), -1, "un elemento nascosto non si seleziona")
	check(not forge.document().features[0].visible, "e resta nascosto nel disegno salvato")
	forge.delete_element(0)
	check(forge.elements().is_empty(), "eliminato")

func test_properties_change_the_selection() -> void:
	var forge := _open([{"mode": "area", "key": "forest", "seed": 7, "anchors": SQUARE}])
	forge.select_element(0)
	forge.set_element_type(0, "water")
	check_eq(forge.elements()[0].key, "water", "il bosco diventa un lago")
	forge.set_element_type(0, "river")
	check_eq(forge.elements()[0].key, "water", "ma un'area non diventa un tratto")
	forge.reroll_seed()
	check(forge.elements()[0].seed != 7, "un seme nuovo")

func test_map_forge_wears_the_app_theme() -> void:
	var forge := _blank()
	check(forge.theme != null, "lo stesso tema dell'app")
	check(forge.theme.has_stylebox("panel", "Segment"), "con le sue varianti (gruppi di strumenti)")

# --- Grid and map size ---------------------------------------------------------

func test_the_grid_is_shown_and_can_be_hidden() -> void:
	var forge := _blank()
	check(forge.grid_visible(), "la griglia si vede: un quadretto per casella")
	forge.set_grid_visible(false)
	check(not forge.grid_visible(), "e si spegne")
	forge.set_grid_visible(true)

func test_a_drawing_keeps_its_size() -> void:
	var forge := preload("res://scenes/forge/map_forge.tscn").instantiate() as MapForge
	host.add_child(forge)
	_views.append(forge)
	forge.open_document(ForgeDocument.from_dict({"format": 1, "size_cells": [20, 15], "features": []}))
	check_eq(forge.map_size(), Vector2i(20, 15), "si apre della sua misura")
	check_eq(forge.document().size_cells, Vector2i(20, 15), "e la conserva salvando")
	var canvas := forge.find_child("Canvas", true, false) as SubViewport
	check_eq(canvas.size, Vector2i(2000, 1500), "renderizzata a 100 px per casella")

func test_the_map_can_be_resized() -> void:
	var forge := _open([{"mode": "area", "key": "forest", "seed": 1, "anchors": SQUARE}])
	forge.set_map_size(Vector2i(36, 24))
	check_eq(forge.document().size_cells, Vector2i(36, 24), "piu' grande")
	check_eq((forge.find_child("Canvas", true, false) as SubViewport).size, Vector2i(3600, 2400), "e la tela con lei")
	check_eq(forge.elements()[0].anchors[0], Vector2(100, 100), "gli elementi restano dove sono")
	forge.set_map_size(Vector2i(2, 500))
	check_eq(forge.map_size(), Vector2i(ForgeDocument.MIN_CELLS, ForgeDocument.MAX_CELLS), "entro i limiti")
	forge.undo()
	forge.undo()
	check_eq(forge.map_size(), Vector2i(28, 20), "Annulla torna alla misura di prima")

func test_a_resized_map_sits_on_the_grid() -> void:
	var doc := ForgeDocument.from_dict({"format": 1, "size_cells": [20, 15], "features": []})
	var map := ForgeMaps.make_map(doc, "user://x.png", "Piccola", 2000)
	check_eq(map.map_scale, MapData.GRID_CELL_UNIT / 100.0, "una casella della mappa e' una casella della griglia")

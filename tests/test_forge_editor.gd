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
	var board: Node2D = forge.get_node("VBox/CanvasScroll/CanvasHolder/CanvasContainer/Canvas/Board")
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

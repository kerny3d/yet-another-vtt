extends VttTestCase
## The props of the Map Forge style (feature 026): trees and boulders made by
## the style itself, lit by its sun, casting their shadow away from it.

const SIZE := 96

func test_woods_and_rocks_have_props() -> void:
	var style := ForgeStyle.current()
	for key in ["forest", "rocks", "grass"]:
		var props: Array = style.look(key).get("props", [])
		check(not props.is_empty(), "'%s' ha i suoi oggetti" % key)
		for file in props:
			check(ResourceLoader.exists(ForgeStyle.PROPS_DIR + str(file)),
				"%s: '%s' esiste" % [key, file])
	check((style.look("water").get("props", []) as Array).is_empty(), "il lago no")

func test_a_shadow_falls_away_from_the_sun() -> void:
	var style := ForgeStyle.current()
	var offset := style.shadow_offset(100.0)
	check(offset.x > 0.0 and offset.y > 0.0, "verso sud-est, col sole a nord-ovest")
	check(offset.is_equal_approx(style.shadow_offset(50.0) * 2.0), "piu' alto, piu' lunga")

func test_a_baked_tree_is_a_round_crown() -> void:
	var tree := ForgeProps.bake_tree(3, SIZE, _light())
	check_eq(tree.get_size(), Vector2i(SIZE, SIZE), "della misura chiesta")
	check(tree.get_pixel(0, 0).a < 0.01, "trasparente negli angoli")
	check(tree.get_pixel(SIZE / 2, SIZE / 2).a > 0.99, "pieno al centro")

func test_baking_is_repeatable() -> void:
	var a := ForgeProps.bake_tree(5, SIZE, _light())
	var b := ForgeProps.bake_tree(5, SIZE, _light())
	var c := ForgeProps.bake_tree(6, SIZE, _light())
	check(a.get_data() == b.get_data(), "lo stesso seme, lo stesso albero")
	check(a.get_data() != c.get_data(), "un altro seme, un altro albero")

func test_props_are_lit_from_the_sun_side() -> void:
	for image in [ForgeProps.bake_tree(4, SIZE, _light()),
			ForgeProps.bake_conifer(4, SIZE, _light()),
			ForgeProps.bake_bush(4, SIZE, _light()),
			ForgeProps.bake_boulder(4, SIZE, _light())]:
		var lit := _brightness(image, Rect2i(0, 0, SIZE / 2, SIZE / 2))
		var dark := _brightness(image, Rect2i(SIZE / 2, SIZE / 2, SIZE / 2, SIZE / 2))
		check(lit > dark * 1.1, "piu' chiaro a nord-ovest (%.3f) che a sud-est (%.3f)" % [lit, dark])

func _light() -> Vector3:
	return ForgeStyle.current().light_direction()

## Mean luminance of the opaque pixels in a rectangle.
func _brightness(image: Image, rect: Rect2i) -> float:
	var total := 0.0
	var count := 0
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var c := image.get_pixel(x, y)
			if c.a > 0.9:
				total += c.get_luminance()
				count += 1
	return total / maxi(count, 1)

func test_trees_leave_room_for_a_road() -> void:
	var road := [[PackedVector2Array([Vector2(0, 100), Vector2(400, 100)]), 10.0]]
	check(not ForgeGeometry.clear_of(Vector2(200, 105), road, 20.0), "non sulla strada")
	check(not ForgeGeometry.clear_of(Vector2(200, 125), road, 20.0), "non a ridosso")
	check(ForgeGeometry.clear_of(Vector2(200, 140), road, 20.0), "piu' in la' si'")
	check(ForgeGeometry.clear_of(Vector2(200, 105), [], 20.0), "senza strade, ovunque")

func test_the_whole_ground_gets_a_scatter_of_stones() -> void:
	var clutter := ForgeStyle.current().clutter
	var props: Array = clutter.get("props", [])
	check(not props.is_empty(), "sassi sparsi sul terreno di base")
	for file in props:
		check(ResourceLoader.exists(ForgeStyle.PROPS_DIR + str(file)), "'%s' esiste" % file)
	check(float(clutter["scale"][1]) < 0.3, "piccoli: sassi, non massi")

func test_reeds_grow_along_the_shore() -> void:
	var look := ForgeStyle.current().look("water")
	var props: Array = look.get("edge_props", [])
	check(not props.is_empty(), "il lago ha le canne lungo la riva")
	for file in props:
		check(ResourceLoader.exists(ForgeStyle.PROPS_DIR + str(file)), "'%s' esiste" % file)
	var ring := PackedVector2Array()
	for i in 64:
		ring.append(Vector2(300, 300) + Vector2.from_angle(TAU * i / 64) * 200.0)
	var noise := FastNoiseLite.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var places := ForgeGeometry.along_edge(ring, 12.0, 15.0, 5.0, [1.0, 1.0], 3, noise, rng)
	check(places.size() > 10, "una fila di ciuffi (%d)" % places.size())
	var near := true
	var some_inside := false
	for place in places:
		var d: float = place.position.distance_to(Vector2(300, 300))
		if d < 200.0 - 15.5 or d > 200.0 + 5.5:
			near = false
		if d < 199.0:
			some_inside = true
	check(near, "tutti a ridosso della riva")
	check(some_inside, "in acqua bassa, dentro il bordo")

func test_mountains_carry_boulders() -> void:
	check(not (ForgeStyle.current().look("mountain").get("props", []) as Array).is_empty(),
		"massi sparsi sulla montagna")

func test_a_clearing_drawn_over_a_wood_clears_its_trees() -> void:
	var forge := preload("res://scenes/forge/map_forge.tscn").instantiate() as MapForge
	host.add_child(forge)
	_views.append(forge)
	await frame()
	var clearing := [[500, 300], [900, 300], [900, 700], [500, 700]]
	forge.open_document(ForgeDocument.from_dict({"format": 1, "size_cells": [28, 20], "features": [
		{"mode": "area", "key": "forest", "seed": 1, "density": 1.0,
			"anchors": [[-40, -40], [1440, -40], [1440, 1040], [-40, 1040]]},
		{"mode": "area", "key": "sand", "seed": 2, "density": 1.0, "anchors": clearing}]}))
	var board: Node2D = forge.get_node("VBox/CanvasScroll/CanvasHolder/CanvasContainer/Canvas/Board")
	var outline := PackedVector2Array([Vector2(500, 300), Vector2(900, 300), Vector2(900, 700), Vector2(500, 700)])
	check(not ForgeGeometry.outside_all(Vector2(700, 500), [outline]), "nella radura niente alberi")
	check(ForgeGeometry.outside_all(Vector2(300, 500), [outline]), "fuori si'")
	check(ForgeGeometry.outside_all(Vector2(700, 500), []), "senza aree sopra, ovunque")
	# Props are drawn over every terrain, so no later ground slices a crown.
	var last_ground := -1
	var first_prop := board.get_child_count()
	for i in board.get_child_count():
		var child := board.get_child(i)
		if child is Polygon2D or child is MeshInstance2D:
			last_ground = i
		elif _holds_trees(child):
			first_prop = mini(first_prop, i)
	check(first_prop < board.get_child_count(), "gli alberi ci sono")
	check(first_prop > last_ground, "gli alberi stanno sopra ogni terreno")

func _holds_trees(node: Node) -> bool:
	var found := node.find_children("*", "MultiMeshInstance2D", true, false)
	if node is MultiMeshInstance2D:
		found.append(node)
	for mmi in found:
		if (mmi as MultiMeshInstance2D).texture.resource_path.contains("tree_"):
			return true
	return false

func test_a_road_crossing_a_river_gets_a_bridge() -> void:
	var road := PackedVector2Array([Vector2(0, 100), Vector2(200, 100), Vector2(400, 100)])
	var river := PackedVector2Array([Vector2(300, 0), Vector2(300, 400)])
	var found := ForgeGeometry.crossings(road, river)
	check_eq(found.size(), 1, "un incrocio")
	if found.size() == 1:
		var crossing: Dictionary = found[0]
		check(crossing["point"].is_equal_approx(Vector2(300, 100)), "dove si incrociano")
		check(absf(crossing["direction"].dot(Vector2.RIGHT)) > 0.99, "il ponte segue la strada")
		check(is_equal_approx(crossing["along"], 0.25), "a un quarto del fiume (che lì è più stretto)")
	check(ForgeGeometry.crossings(road, PackedVector2Array([Vector2(0, 300), Vector2(400, 300)])).is_empty(),
		"strade che non toccano il fiume, nessun ponte")
	check(ForgeStyle.current().bridge.has("wood"), "lo stile sa com'è fatto un ponte")

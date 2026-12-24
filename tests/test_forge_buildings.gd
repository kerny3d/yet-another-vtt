extends VttTestCase
## Buildings in Map Forge (feature 056): roofs drawn on the grid, then moved,
## resized and turned.

const CELL := 50.0
const HOUSE := {"mode": "building", "key": "thatch", "seed": 7, "angle": 0,
	"anchors": [[100, 100], [350, 100], [350, 300], [100, 300]]}
const WOOD := {"mode": "area", "key": "forest", "seed": 3,
	"anchors": [[-100, -100], [900, -100], [900, 900], [-100, 900]]}

func _open(features: Array) -> MapForge:
	var forge := preload("res://scenes/forge/map_forge.tscn").instantiate() as MapForge
	host.add_child(forge)
	_views.append(forge)
	forge.open_document(ForgeDocument.from_dict(
		{"format": 1, "size_cells": [28, 20], "features": features}))
	return forge

func _same(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if a[i].distance_to(b[i]) > 0.05:
			return false
	return true

func _on_grid(points: PackedVector2Array) -> bool:
	for p in points:
		if p.distance_to(p.snapped(Vector2(CELL, CELL))) > 0.05:
			return false
	return true

# --- Document ------------------------------------------------------------------

func test_a_building_is_saved() -> void:
	var data := HOUSE.duplicate(true)
	data["angle"] = 30
	var doc := ForgeDocument.from_dict({"format": 1, "features": [data]})
	var again := ForgeDocument.from_dict(JSON.parse_string(JSON.stringify(doc.to_dict())))
	check_eq(again.features.size(), 1, "l'edificio c'e'")
	check_eq(again.features[0].mode, "building", "e' un edificio")
	check_eq(again.features[0].angle, 30, "con la sua direzione")
	check_eq(again.features[0].name, ForgeDocument.type_label("thatch") + " 1", "e un nome")

func test_a_broken_building_is_left_out() -> void:
	var data := HOUSE.duplicate(true)
	data["anchors"] = [[0, 0], [100, 0], [100, 100]]
	check(ForgeDocument.from_dict({"format": 1, "features": [data]}).features.is_empty(),
		"un edificio ha quattro angoli")

func test_every_roof_has_a_look_in_every_biome() -> void:
	for biome in ForgeStyle.BIOMES:
		for key in ForgePalette.buildings():
			check(ForgeStyle.for_biome(biome).roofs.has(key), "%s in %s" % [key, biome])
	check(ForgeStyle.for_biome("winter").roof_weather["snow"] > 0.5, "d'inverno c'e' neve sui tetti")
	check_eq(ForgeStyle.for_biome("temperate").roof_weather["snow"], 0.0, "altrimenti no")

# --- Drawing -------------------------------------------------------------------

func test_dragging_draws_a_house_on_the_grid() -> void:
	var forge := _open([])
	forge.set_terrain("tiles")
	check_eq(forge.current_tool(), "build", "scegliere un tetto prende lo strumento")
	forge.place_building(Vector2(108, 95), Vector2(340, 312))
	check_eq(forge.elements().size(), 1, "una casa")
	var house := forge.elements()[0]
	check_eq(house.key, "tiles", "col tetto scelto")
	check(_same(house.anchors, PackedVector2Array([Vector2(100, 100), Vector2(350, 100),
		Vector2(350, 300), Vector2(100, 300)])), "sulle linee della griglia: %s" % house.anchors)
	check_eq(forge.selected_index(), 0, "ed e' selezionata")
	forge.undo()
	check(forge.elements().is_empty(), "si annulla")

func test_dragging_backwards_works_too() -> void:
	var forge := _open([])
	forge.set_terrain("slate")
	forge.place_building(Vector2(350, 300), Vector2(100, 100))
	check(_same(forge.elements()[0].anchors, PackedVector2Array([Vector2(100, 100),
		Vector2(350, 100), Vector2(350, 300), Vector2(100, 300)])), "stesso rettangolo")

func test_a_click_draws_nothing() -> void:
	var forge := _open([])
	forge.set_terrain("tiles")
	forge.place_building(Vector2(108, 95), Vector2(112, 99))
	check(forge.elements().is_empty(), "un clic non e' una casa")
	forge.place_building(Vector2(100, 100), Vector2(300, 110))
	check(forge.elements().is_empty(), "nemmeno una linea")

# --- Editing -------------------------------------------------------------------

func test_moving_keeps_shape_and_grid() -> void:
	var forge := _open([HOUSE])
	forge.move_building(0, Vector2(63, -38))
	check(_same(forge.elements()[0].anchors, PackedVector2Array([Vector2(150, 50),
		Vector2(400, 50), Vector2(400, 250), Vector2(150, 250)])), "spostata di una cella")
	forge.move_building(0, Vector2(7, 3), false)
	check(forge.elements()[0].anchors[0].is_equal_approx(Vector2(157, 53)), "libera, senza griglia")
	forge.undo()
	forge.undo()
	check(forge.elements()[0].anchors[0].is_equal_approx(Vector2(100, 100)), "si annulla")

func test_resizing_keeps_the_opposite_corner() -> void:
	var forge := _open([HOUSE])
	forge.resize_building(0, 2, Vector2(459, 210))
	check(_same(forge.elements()[0].anchors, PackedVector2Array([Vector2(100, 100),
		Vector2(450, 100), Vector2(450, 200), Vector2(100, 200)])), "l'angolo opposto e' fermo")
	forge.resize_building(0, 0, Vector2(900, 900))
	var size := ForgeBuilding.size_of(forge.elements()[0].anchors)
	check(size.is_equal_approx(Vector2(CELL, CELL)), "mai sotto una cella (%s)" % size)
	check(forge.elements()[0].anchors[2].is_equal_approx(Vector2(450, 200)), "e non si ribalta")

func test_a_turned_house_resizes_along_its_sides() -> void:
	var forge := _open([HOUSE])
	forge.set_element_angle(0, 30)
	var before := forge.elements()[0].anchors.duplicate()
	forge.resize_building(0, 2, before[2] + Vector2(100, 0).rotated(deg_to_rad(30)))
	var after := forge.elements()[0].anchors
	check(after[0].distance_to(before[0]) < 0.05, "l'angolo opposto e' fermo")
	check(ForgeBuilding.size_of(after).distance_to(Vector2(350, 200)) < 0.05, "due celle piu' lunga")

func test_turning() -> void:
	var forge := _open([HOUSE])
	forge.set_element_angle(0, 40)
	check_eq(forge.elements()[0].angle, 45, "a passi di 15 gradi")
	check(ForgeBuilding.centre_of(forge.elements()[0].anchors).distance_to(Vector2(225, 200)) < 0.05,
		"intorno al centro")
	forge.set_element_angle(0, 0)
	for turn in [90, 180, 270, 360]:
		forge.set_element_angle(0, turn)
		check(_on_grid(forge.elements()[0].anchors), "a %d gradi e' sulla griglia" % turn)
	check(_same(forge.elements()[0].anchors, PackedVector2Array([Vector2(100, 100),
		Vector2(350, 100), Vector2(350, 300), Vector2(100, 300)])), "un giro intero la riporta dov'era")

func test_a_building_only_changes_roof() -> void:
	var forge := _open([HOUSE])
	forge.set_element_type(0, "slate")
	check_eq(forge.elements()[0].key, "slate", "un altro tetto")
	forge.set_element_type(0, "forest")
	check_eq(forge.elements()[0].key, "slate", "ma non un bosco")

func _mouse(forge: MapForge, at: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = at + Vector2(MapForge.CANVAS_MARGIN, MapForge.CANVAS_MARGIN)
	forge._on_canvas_input(event)

func test_a_click_selects_without_changing_anything() -> void:
	var forge := _open([HOUSE])
	forge.set_tool("select")
	_mouse(forge, Vector2(200, 200), true)
	_mouse(forge, Vector2(200, 200), false)
	check_eq(forge.selected_index(), 0, "la casa e' selezionata")
	check(not forge.is_modified(), "e non e' cambiata")
	forge.set_element_angle(0, 90)
	forge.undo()
	check_eq(forge.elements()[0].angle, 0, "un solo passo da annullare")

func test_the_mouse_draws_a_house() -> void:
	var forge := _open([])
	forge.set_terrain("tiles")
	_mouse(forge, Vector2(100, 100), true)
	check(forge.elements().is_empty(), "finche' si trascina non c'e'")
	_mouse(forge, Vector2(300, 250), false)
	check_eq(forge.elements().size(), 1, "al rilascio si'")

# --- Picture -------------------------------------------------------------------

func _roofs(forge: MapForge) -> Array:
	return forge.find_child("Board", true, false).find_children("Roof*", "MeshInstance2D", true, false)

func test_a_hidden_building_is_not_drawn() -> void:
	var forge := _open([HOUSE])
	await frame()
	check_eq(_roofs(forge).size(), 1, "un tetto")
	forge.set_element_visible(0, false)
	await frame()
	check_eq(_roofs(forge).size(), 0, "nascosto non c'e'")

func test_the_sun_does_not_turn_with_the_house() -> void:
	# The shader works in the roof's own frame: turned back into the map's, its
	# sun must always be the style's.
	var forge := _open([HOUSE])
	for angle in [0, 45, 90, 210]:
		forge.set_element_angle(0, angle)
		await frame()
		var roof: MeshInstance2D = _roofs(forge)[0]
		var local: Vector3 = (roof.material as ShaderMaterial).get_shader_parameter("sun")
		var world := Vector2(local.x, local.y).rotated(roof.rotation)
		var sun := ForgeStyle.current().light_direction()
		check(world.distance_to(Vector2(sun.x, sun.y)) < 0.001, "a %d gradi il sole e' lo stesso" % angle)

func test_the_ridge_runs_along_the_longer_side() -> void:
	for turned in [false, true]:
		var size := Vector2(200, 300) if turned else Vector2(300, 200)
		var frame_of := ForgeBuilding.roof_frame(ForgeBuilding.corners(Vector2.ZERO, size, 0), 0)
		check(Vector2(frame_of["size"]).is_equal_approx(Vector2(300, 200)), "il lato lungo per primo")

func test_no_tree_stands_in_a_house() -> void:
	# Whichever comes later in the list.
	for features in [[WOOD, HOUSE], [HOUSE, WOOD]]:
		var forge := _open(features)
		await frame()
		var inside := 0
		var trees := 0
		for node in forge.find_child("Board", true, false).find_children("*", "MultiMeshInstance2D", true, false):
			var many := node as MultiMeshInstance2D
			if many.multimesh.use_colors or not many.texture.resource_path.contains("tree_"):
				continue
			for i in many.multimesh.instance_count:
				trees += 1
				if Rect2(100, 100, 250, 200).has_point(many.multimesh.get_instance_transform_2d(i).origin):
					inside += 1
		check(trees > 20, "il bosco c'e' (%d)" % trees)
		check_eq(inside, 0, "nessun albero nella casa")

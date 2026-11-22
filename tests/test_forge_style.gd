extends VttTestCase
## The Map Forge style (feature 026): one look for every map, kept apart from
## what is drawn, rendered at a resolution of its own.

func test_every_terrain_has_a_look() -> void:
	var style := ForgeStyle.current()
	for key in ForgePalette.regions():
		check(style.terrains.has(key), "lo stile veste l'area '%s'" % key)
	for key in ForgePalette.paths():
		check(style.terrains.has(key), "lo stile veste il tratto '%s'" % key)
	check(style.terrains.has(style.ground), "e il terreno di base")

func test_every_texture_of_the_style_exists() -> void:
	var style := ForgeStyle.current()
	for key in style.terrains:
		var look: Dictionary = style.terrains[key]
		for field in ["albedo", "normal", "variation"]:
			var file := str(look.get(field, ""))
			if file != "":
				check(ResourceLoader.exists(file), "%s.%s: '%s' esiste" % [key, field, file])

func test_the_style_renders_finer_than_the_drawing() -> void:
	var style := ForgeStyle.current()
	check_eq(style.px_per_cell, 100, "100 pixel per casella")
	var doc := ForgeDocument.new()
	check_eq(style.render_size(doc), Vector2i(2800, 2000), "28 x 20 caselle da 100 px")

func test_the_light_comes_from_one_side() -> void:
	var light := ForgeStyle.current().light_direction()
	check(light.z > 0.0, "la luce viene dall'alto")
	check(light.x < 0.0 and light.y < 0.0, "da nord-ovest, come per convenzione")
	check(is_equal_approx(light.length(), 1.0), "normalizzata")

func test_a_map_sits_on_the_grid_whatever_the_resolution() -> void:
	var doc := ForgeDocument.new()
	var fine := ForgeMaps.make_map(doc, "user://x.png", "Bosco", 2800)
	check_eq(fine.map_scale, MapData.GRID_CELL_UNIT / 100.0, "a 100 px per casella")
	var coarse := ForgeMaps.make_map(doc, "user://x.png", "Bosco", 1400)
	check_eq(coarse.map_scale, MapData.GRID_CELL_UNIT / 50.0, "a 50 px per casella")

func test_a_redrawn_map_follows_its_new_resolution() -> void:
	var image_path := work_path("forge_style_v1.png")
	Image.create(1400, 1000, false, Image.FORMAT_RGB8).save_png(image_path)
	Session.add_map(ForgeMaps.make_map(ForgeDocument.new(), image_path, "Bosco", 1400))
	Session.update_forge_map(0, ForgeDocument.new(), image_path, 2800)
	check_eq(Session.maps[0].map_scale, MapData.GRID_CELL_UNIT / 100.0,
		"ridisegnata piu' fine, resta sulla griglia")

func test_a_feather_fades_from_inside_to_outside() -> void:
	var square := PackedVector2Array([Vector2(0, 0), Vector2(200, 0), Vector2(200, 200), Vector2(0, 200)])
	var strip := ForgeGeometry.feather_strip(square, 20.0)
	var points: PackedVector2Array = strip["points"]
	var colors: PackedColorArray = strip["colors"]
	check(points.size() >= 8 and points.size() == colors.size(), "un vertice dentro e uno fuori per punto")
	var inside_ok := true
	var outside_ok := true
	for i in points.size():
		var p := points[i]
		var inside := Geometry2D.is_point_in_polygon(p, square)
		if colors[i].a > 0.5 and not inside:
			inside_ok = false
		if colors[i].a < 0.5 and inside:
			outside_ok = false
	check(inside_ok, "il lato pieno sta dentro l'area")
	check(outside_ok, "il lato trasparente sta fuori")
	check(strip["indices"].size() % 3 == 0 and strip["indices"].size() > 0, "triangoli")

func test_a_feather_works_both_ways_round() -> void:
	var square := PackedVector2Array([Vector2(0, 200), Vector2(200, 200), Vector2(200, 0), Vector2(0, 0)])
	var strip := ForgeGeometry.feather_strip(square, 20.0)
	var points: PackedVector2Array = strip["points"]
	var colors: PackedColorArray = strip["colors"]
	for i in points.size():
		if colors[i].a > 0.5:
			check(Geometry2D.is_point_in_polygon(points[i], square), "anche in senso antiorario")
			return

func test_lakes_and_rivers_are_water() -> void:
	var style := ForgeStyle.current()
	for key in ["water", "river"]:
		var look := style.look(key)
		check(bool(look.get("water", false)), "'%s' e' acqua, non un fondale colorato" % key)
		check(look.get("deep") is Color and look.get("shallow") is Color, "'%s' ha i colori del fondo e della riva" % key)
		check(float(look.get("depth", 0.0)) > 0.0, "'%s' si fa profonda allontanandosi dalla riva" % key)
	check(not bool(style.look("sand").get("water", false)), "la sabbia no")

func test_a_raised_shape_shades_the_ground_away_from_the_sun() -> void:
	var square := PackedVector2Array([Vector2(0, 0), Vector2(100, 0), Vector2(100, 100), Vector2(0, 100)])
	var shade := ForgeGeometry.swept(square, Vector2(30, 30))
	check(Geometry2D.is_point_in_polygon(Vector2(120, 120), shade), "copre il terreno a sud-est")
	check(Geometry2D.is_point_in_polygon(Vector2(50, 50), shade), "e sotto la forma stessa")
	check(not Geometry2D.is_point_in_polygon(Vector2(-10, -10), shade), "non verso il sole")
	check(not Geometry2D.is_point_in_polygon(Vector2(125, 5), shade), "ne' oltre lo spigolo")
	check(float(ForgeStyle.current().look("mountain").get("rise", 0.0)) > 0.0, "le montagne si alzano")
	check(float(ForgeStyle.current().look("grass").get("rise", 0.0)) == 0.0, "l'erba no")

func test_a_feather_knows_which_way_is_out() -> void:
	var square := PackedVector2Array([Vector2(0, 0), Vector2(200, 0), Vector2(200, 200), Vector2(0, 200)])
	var strip := ForgeGeometry.feather_strip(square, 20.0)
	# Vertex 2 belongs to the corner (200, 0): its outward normal points up-right.
	var c: Color = strip["colors"][2]
	check(c.r > 0.5 and c.g < 0.5, "la normale esce dall'area (r %.2f g %.2f)" % [c.r, c.g])

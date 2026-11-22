extends VttTestCase
## Biomes (feature 030): one drawing, several worlds. A biome is a variant of
## the style chosen per map - temperate, autumn, winter, arid, swamp.

const SQUARE := [[100, 100], [400, 100], [400, 400], [100, 400]]

func test_there_are_five_biomes() -> void:
	check_eq(ForgeStyle.BIOMES, ["temperate", "autumn", "winter", "arid", "swamp"], "i cinque biomi")
	for biome in ForgeStyle.BIOMES:
		check(ForgeStyle.biome_label(biome) != "", "'%s' ha un nome" % biome)

func test_every_biome_dresses_every_terrain() -> void:
	for biome in ForgeStyle.BIOMES:
		var style := ForgeStyle.for_biome(biome)
		check_eq(style.biome, biome, "lo stile sa di che bioma e'")
		for key in ForgePalette.regions():
			check(style.terrains.has(key), "%s: l'area '%s' ha un aspetto" % [biome, key])
		for key in ForgePalette.paths():
			check(style.terrains.has(key), "%s: il tratto '%s' ha un aspetto" % [biome, key])

func test_every_picture_of_every_biome_exists() -> void:
	for biome in ForgeStyle.BIOMES:
		var style := ForgeStyle.for_biome(biome)
		for key in style.terrains:
			var look: Dictionary = style.terrains[key]
			for field in ["albedo", "normal", "variation"]:
				var file := str(look.get(field, ""))
				if file != "":
					check(ResourceLoader.exists(file), "%s/%s.%s: '%s'" % [biome, key, field, file])
			for list in ["props", "edge_props"]:
				for prop in look.get(list, []):
					check(ResourceLoader.exists(ForgeStyle.PROPS_DIR + str(prop)), "%s/%s: '%s'" % [biome, key, prop])
		for prop in style.clutter.get("props", []):
			check(ResourceLoader.exists(ForgeStyle.PROPS_DIR + str(prop)), "%s: sassi '%s'" % [biome, prop])

func test_biomes_differ() -> void:
	var temperate := ForgeStyle.for_biome("temperate")
	var autumn := ForgeStyle.for_biome("autumn")
	var winter := ForgeStyle.for_biome("winter")
	check(autumn.look("forest")["props"] != temperate.look("forest")["props"], "in autunno i boschi cambiano colore")
	check(winter.look("grass")["albedo"] != temperate.look("grass")["albedo"], "d'inverno il prato e' neve")
	check(winter.light.is_equal_approx(temperate.light), "ma il sole e' lo stesso: le ombre restano coerenti")

func test_the_temperate_biome_is_todays_style() -> void:
	check_eq(ForgeStyle.current().biome, "temperate", "lo stile di sempre")
	check(ForgeStyle.for_biome("nonsense").biome == "temperate", "un bioma sconosciuto e' temperato")

func test_a_drawing_keeps_its_biome() -> void:
	var doc := ForgeDocument.from_dict({"format": 1, "biome": "winter", "features": []})
	check_eq(doc.biome, "winter", "letto")
	check_eq(ForgeDocument.from_dict(doc.to_dict()).biome, "winter", "e riscritto")
	check_eq(ForgeDocument.from_dict({"features": []}).biome, "temperate", "i disegni vecchi sono temperati")
	check_eq(ForgeDocument.from_dict({"biome": "lava", "features": []}).biome, "temperate", "e quelli strani pure")

func test_map_forge_switches_biome() -> void:
	var forge := preload("res://scenes/forge/map_forge.tscn").instantiate() as MapForge
	host.add_child(forge)
	_views.append(forge)
	forge.open_document(ForgeDocument.from_dict({"format": 1, "features": [
		{"mode": "area", "key": "forest", "seed": 1, "anchors": SQUARE}]}))
	check_eq(forge.biome(), "temperate", "si apre temperato")
	forge.set_biome("winter")
	check_eq(forge.biome(), "winter", "diventa inverno")
	check_eq(forge.document().biome, "winter", "e lo salva")
	var ground: ShaderMaterial = forge._terrain_material("grass")
	check(str(ground.get_shader_parameter("albedo_tex").resource_path).contains("snow"), "il prato e' neve")
	forge.undo()
	check_eq(forge.biome(), "temperate", "Annulla torna indietro")

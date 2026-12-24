extends VttTestCase
## Objects in Map Forge (feature 058).

func _open(features: Array, biome := "temperate") -> MapForge:
	var forge := preload("res://scenes/forge/map_forge.tscn").instantiate() as MapForge
	host.add_child(forge)
	_views.append(forge)
	forge.open_document(ForgeDocument.from_dict(
		{"format": 1, "size_cells": [28, 20], "biome": biome, "features": features}))
	return forge

func _object(key: String, at := [300, 300]) -> Dictionary:
	return {"mode": "object", "key": key, "seed": 4, "angle": 30, "anchors": [at]}

func test_every_object_has_its_pictures() -> void:
	check(ForgePalette.objects().size() >= 11, "una buona scelta")
	for key in ForgePalette.objects():
		var cfg: Dictionary = ForgePalette.objects()[key]
		for variant in range(1, int(cfg["variants"]) + 1):
			for file in ForgeObjects.files(key, variant):
				check(ResourceLoader.exists(file), "%s" % file)
		check(ForgeDocument.type_label(key) != key, "%s ha un nome" % key)

func test_an_object_is_placed_with_a_click() -> void:
	var forge := _open([])
	forge.set_terrain("well")
	check_eq(forge.current_tool(), "place", "lo strumento Posiziona")
	forge.place(Vector2(210, 190))
	var well := forge.elements()[0]
	check_eq([well.mode, well.key], ["object", "well"], "un pozzo")
	check_eq(well.anchors[0], Vector2(210, 190), "dove si e' cliccato")
	check_eq(forge.selected_index(), 0, "selezionato")
	forge.undo()
	check_eq(forge.elements().size(), 0, "Annulla lo toglie")

func test_an_object_turns_and_stays_saved() -> void:
	var forge := _open([_object("cart")])
	forge.set_element_angle(0, 50)
	check_eq(forge.elements()[0].angle, 45, "a passi di 15 gradi")
	var again := ForgeDocument.from_dict(forge.document().to_dict())
	check_eq(again.features.size(), 1, "riletto")
	check_eq(again.features[0].angle, 45, "con la sua direzione")

func test_an_object_is_picked_by_its_shape() -> void:
	var stall := ForgeFeature.make("object", "stall", PackedVector2Array([Vector2(300, 300)]), 1)
	check(stall.contains(Vector2(340, 300), 0.0), "largo due caselle")
	check(not stall.contains(Vector2(300, 345), 0.0), "ma non altrettanto profondo")
	stall.angle = 90
	check(stall.contains(Vector2(300, 340), 0.0), "girato, il contrario")

func test_an_object_becomes_another_object() -> void:
	var forge := _open([_object("cart")])
	forge.set_element_type(0, "crates")
	check_eq(forge.elements()[0].key, "crates", "da carretto a casse")
	forge.set_element_type(0, "campfire")
	check_eq(forge.elements()[0].key, "crates", "ma non un fuoco")

func test_a_lamp_post_is_a_light() -> void:
	var forge := _open([])
	forge.set_terrain("lamp")
	forge.place(Vector2(200, 200))
	check_eq(forge.elements()[0].mode, "light", "una luce")
	check_eq(forge.lighting().light_count(), 1, "accesa")

func test_objects_are_drawn_in_every_biome() -> void:
	for biome in ForgeStyle.BIOMES:
		var features := []
		for key in ForgePalette.objects():
			features.append(_object(key))
		var forge := _open(features, biome)
		await frame()
		var drawn := forge.find_child("Board", true, false).find_children("Object*", "", true, false)
		check_eq(drawn.size(), features.size(), biome)

func test_trees_keep_off_objects() -> void:
	var forge := _open([_object("fountain")])
	await frame()
	check(not forge._off_buildings(Vector2(320, 300), 10.0), "niente alberi nella fontana")
	check(forge._off_buildings(Vector2(450, 300), 10.0), "attorno si'")

func test_an_object_knows_its_height() -> void:
	var images := ForgeObjects.bake("trough", 1, 40)
	check_eq(images[0].get_size(), images[1].get_size(), "colore e rilievo si sovrappongono")
	var middle := images[0].get_size() / 2
	check(images[0].get_pixel(middle.x, middle.y).a > 0.9, "pieno al centro")
	check(images[1].get_pixel(middle.x, middle.y).b > 0.02, "e alto da terra")
	check(images[0].get_pixel(1, 1).a < 0.1, "vuoto negli angoli")

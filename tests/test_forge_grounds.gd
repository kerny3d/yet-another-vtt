extends VttTestCase
## Grounds and boundaries in Map Forge (feature 057).

const ROAD := {"mode": "path", "key": "road", "seed": 5, "anchors": [[400, -50], [400, 700]]}
const WALL := {"mode": "wall", "key": "wall", "seed": 6, "anchors": [[100, 300], [700, 300]]}

func _open(features: Array, biome := "temperate") -> MapForge:
	var forge := preload("res://scenes/forge/map_forge.tscn").instantiate() as MapForge
	host.add_child(forge)
	_views.append(forge)
	forge.open_document(ForgeDocument.from_dict(
		{"format": 1, "size_cells": [28, 20], "biome": biome, "features": features}))
	return forge

func _named(forge: MapForge, pattern: String) -> Array:
	return forge.find_child("Board", true, false).find_children(pattern, "", true, false)

func test_the_new_grounds_can_be_drawn() -> void:
	for key in ["cobbles", "earth", "field", "wheat"]:
		check(ForgePalette.regions().has(key), "l'area '%s'" % key)
	check(ForgePalette.paths().has("street"), "la strada lastricata")

func test_a_field_has_a_direction() -> void:
	var forge := _open([{"mode": "area", "key": "field", "seed": 1,
		"anchors": [[100, 100], [400, 100], [400, 400]]}, ROAD])
	forge.set_element_angle(0, 40)
	check_eq(forge.elements()[0].angle, 45, "a passi di 15 gradi")
	check_eq(ForgeDocument.from_dict(forge.document().to_dict()).features[0].angle, 45, "e resta salvata")
	forge.set_element_angle(1, 40)
	check_eq(forge.elements()[1].angle, 0, "una strada no")

func test_boundaries_are_clicked_on_half_cells() -> void:
	var forge := _open([])
	forge.set_terrain("fence")
	check_eq(forge.current_tool(), "wall", "lo strumento dei confini")
	forge.add_corner(Vector2(103, 98))
	forge.add_corner(Vector2(329, 104))
	forge.confirm()
	check_eq(forge.elements().size(), 1, "due punti bastano")
	var fence := forge.elements()[0]
	check_eq(fence.mode, "wall", "un confine")
	check_eq(fence.anchors, PackedVector2Array([Vector2(100, 100), Vector2(325, 100)]), "sulle mezze caselle")
	forge.set_terrain("fence")
	forge.add_corner(Vector2(100, 100))
	forge.confirm()
	check_eq(forge.elements().size(), 1, "un punto solo no")

func test_a_closed_boundary_stays_closed() -> void:
	var ring := ForgeFeature.make("wall", "wall", PackedVector2Array([Vector2(100, 100),
		Vector2(400, 100), Vector2(400, 400), Vector2(100, 100)]), 1)
	check(ForgeWall.is_closed(ring.anchors), "e' chiuso")
	ring.anchors = ForgeWall.with_point(ring.anchors, 0, Vector2(50, 50))
	check_eq(ring.anchors[3], Vector2(50, 50), "il primo e l'ultimo punto si muovono insieme")
	ring.remove_anchor(0)
	check_eq(ring.anchors, PackedVector2Array([Vector2(400, 100), Vector2(400, 400), Vector2(400, 100)]),
		"togliendo quel punto l'anello si richiude sul successivo")

func test_a_road_opens_a_boundary() -> void:
	var line := PackedVector2Array([Vector2(0, 0), Vector2(600, 0)])
	var road := [PackedVector2Array([Vector2(300, -200), Vector2(300, 200)]), 27.0, "road"]
	var pieces := ForgeWall.pieces(line, [road], 10.0)
	check_eq(pieces.size(), 2, "due pezzi")
	check(pieces[0][1].distance_to(Vector2(263, 0)) < 0.1, "fino alla strada (%s)" % pieces[0][1])
	check(pieces[1][0].distance_to(Vector2(337, 0)) < 0.1, "e da dopo la strada")
	var river := [road[0], 22.0, "river"]
	check_eq(ForgeWall.pieces(line, [river], 10.0).size(), 1, "un fiume non apre porte")

func test_a_town_wall_has_towers() -> void:
	var forge := _open([WALL])
	await frame()
	check_eq(_named(forge, "Tower*").size(), 2, "una torre per punto")
	forge = _open([WALL, ROAD])
	await frame()
	check_eq(_named(forge, "Tower*").size(), 4, "e due ai lati della porta")

func test_a_wood_inside_the_walls_stays() -> void:
	# The rule itself: headless, a MultiMesh does not tell where its props are.
	var forge := _open([{"mode": "wall", "key": "wall", "seed": 6,
		"anchors": [[100, 100], [800, 100], [800, 800], [100, 800], [100, 100]]}])
	await frame()
	check(forge._off_buildings(Vector2(450, 450), 20.0), "dentro le mura gli alberi restano")
	check(not forge._off_buildings(Vector2(105, 450), 20.0), "ma non sulle mura")
	check(not forge._off_buildings(Vector2(135, 450), 20.0), "ne' addosso")

func test_a_gate_beside_a_tower_shares_it() -> void:
	var data := WALL.duplicate(true)
	data["anchors"] = [[100, 300], [480, 300], [700, 300]]
	var forge := _open([data, ROAD])
	await frame()
	check_eq(_named(forge, "Tower*").size(), 4, "niente torri una sull'altra")

func test_the_palette_follows_the_tool() -> void:
	var forge := _open([])
	for pair in [["brush", ForgePalette.regions()], ["stroke", ForgePalette.paths()],
			["build", ForgePalette.buildings()], ["wall", ForgePalette.walls()]]:
		forge.set_tool(pair[0])
		check_eq(forge.palette_keys(), (pair[1] as Dictionary).keys(), "la tavolozza di '%s'" % pair[0])

func test_every_boundary_is_drawn_in_every_biome() -> void:
	for biome in ForgeStyle.BIOMES:
		for key in ForgePalette.walls():
			var data := WALL.duplicate(true)
			data["key"] = key
			var forge := _open([data, ROAD], biome)
			await frame()
			check(_named(forge, "Wall_*").size() > 0, "%s in %s" % [key, biome])

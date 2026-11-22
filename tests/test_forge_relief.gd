extends VttTestCase
## The relief of a Map Forge map (feature 026): one height map, computed from
## the drawing, lighting the slopes and casting the shadows of the terrain.

func test_hills_can_be_drawn() -> void:
	check(ForgePalette.regions().has("hills"), "le colline sono un'area da disegnare")
	var look := ForgeStyle.current().look("hills")
	check(float(look.get("rise", 0.0)) > 0.0, "le colline si alzano")
	check(not bool(look.get("paint", true)), "ma non cambiano il terreno: solo la sua forma")

func test_what_rises_and_what_sinks() -> void:
	var style := ForgeStyle.current()
	check(float(style.look("mountain")["rise"]) > float(style.look("hills")["rise"]),
		"le montagne piu' alte delle colline")
	check(float(style.look("mountain")["rise_spread"]) > 0.0, "con i loro pendii")
	check(float(style.look("water")["rise"]) < 0.0, "un lago sta in una conca")
	check(float(style.look("grass")["rise"]) == 0.0, "l'erba resta in piano")

func test_heights_survive_the_relief_texture() -> void:
	check(is_equal_approx(ForgeStyle.relief_value(0.0), 1.0), "il piano e' il livello di riferimento")
	check(ForgeStyle.relief_value(-40.0) > 0.0, "anche il fondo di un lago e' positivo")
	for h in [-60.0, 0.0, 35.0, 160.0]:
		check(is_equal_approx(ForgeStyle.relief_height(ForgeStyle.relief_value(h)), h),
			"%.0f px andata e ritorno" % h)

func test_the_map_builds_its_relief() -> void:
	var forge := preload("res://scenes/forge/map_forge.tscn").instantiate() as MapForge
	host.add_child(forge)
	_views.append(forge)
	await frame()
	forge.open_document(ForgeDocument.from_dict({"format": 1, "size_cells": [28, 20], "features": [
		{"mode": "area", "key": "hills", "seed": 1, "density": 1.0,
			"anchors": [[100, 100], [600, 100], [600, 600], [100, 600]]},
		{"mode": "area", "key": "mountain", "seed": 2, "density": 1.0,
			"anchors": [[800, 200], [1200, 200], [1200, 700], [800, 700]]}]}))
	var relief := forge.find_child("Relief", true, false) as SubViewport
	check(relief != null, "una mappa delle altezze")
	if relief == null:
		return
	check(relief.use_hdr_2d, "in virgola mobile: le quote non si appiattiscono")
	var pieces := relief.find_children("*", "CanvasItem", true, false).size()
	check(pieces >= 3, "il piano, le colline e la montagna (%d pezzi)" % pieces)
	var ground: ShaderMaterial = forge._terrain_material("grass")
	check(ground.get_shader_parameter("relief_tex") != null, "il terreno legge i pendii")
	check(forge.find_child("ReliefShadow", true, false) != null,
		"e le ombre del rilievo cadono su tutto, alberi compresi")

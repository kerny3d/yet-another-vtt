extends VttTestCase
## Fire and the time of day (feature 031): every map has a time of day the
## master chooses; Map Forge places campfires and wall torches, whose flames
## and light are drawn live at the table.

const SQUARE := [[100, 100], [400, 100], [400, 400], [100, 400]]

# --- Time of day -------------------------------------------------------------------

func test_there_are_four_times_of_day() -> void:
	check_eq(TimeOfDay.NAMES, ["day", "dawn", "dusk", "night"], "giorno, alba, tramonto, notte")
	for name in TimeOfDay.NAMES:
		check(TimeOfDay.label(name) != "", "'%s' ha un nome" % name)

func test_the_night_is_dark_and_fires_matter_more() -> void:
	check(TimeOfDay.ambient("day").is_equal_approx(Color.WHITE), "di giorno la mappa e' com'e'")
	var night := TimeOfDay.ambient("night")
	check(night.get_luminance() < 0.4, "di notte e' buio")
	check(night.b > night.r, "e blu")
	var dusk := TimeOfDay.ambient("dusk")
	check(dusk.r > dusk.b, "il tramonto e' caldo")
	check(TimeOfDay.fire_gain("night") > TimeOfDay.fire_gain("dusk"), "il fuoco conta piu' di notte")
	check(TimeOfDay.fire_gain("dusk") > TimeOfDay.fire_gain("day"), "che al tramonto, piu' che di giorno")

func test_the_master_sees_the_night_lighter() -> void:
	var full := TimeOfDay.ambient("night")
	var master := TimeOfDay.ambient("night", TimeOfDay.MASTER_STRENGTH)
	check(master.get_luminance() > full.get_luminance(), "il master ci vede ancora")

func test_a_map_starts_by_day() -> void:
	check_eq(MapData.new().time_of_day, "day", "una mappa nuova e' di giorno")

func test_the_master_sets_the_time_and_it_is_saved() -> void:
	Session.add_map(MapData.new())
	Session.switch_master_map(0)
	var heard := []
	Session.map_time_changed.connect(func(index: int, name: String) -> void: heard.append([index, name]))
	Session.set_time_of_day(0, "night")
	check_eq(Session.maps[0].time_of_day, "night", "e' notte")
	check_eq(heard, [[0, "night"]], "e tutte le viste lo sanno")
	check(Session.is_dirty, "e' una modifica del progetto")
	Session.set_time_of_day(0, "teatime")
	check_eq(Session.maps[0].time_of_day, "night", "un'ora inesistente non cambia nulla")
	var path := work_path("night.yavtt")
	check_eq(Session.save_project(path), "", "si salva")
	check_eq(load_detached(path).maps[0].time_of_day, "night", "riaperto, e' ancora notte")

func _image_map() -> MapData:
	var path := work_path("plain_map.png")
	Image.create(700, 500, false, Image.FORMAT_RGB8).save_png(path)
	var map := MapData.new()
	map.image_path = path
	return map

func test_views_follow_the_time_of_day() -> void:
	Session.add_map(_image_map())
	Session.switch_master_map(0)
	Session.set_player_map(0)
	var players := make_view(FogLayer.RenderMode.PLAYER)
	var master := make_view(FogLayer.RenderMode.MASTER)
	await frame()
	check(not players.lighting().darkness_shown(), "di giorno niente velo")
	Session.set_time_of_day(0, "night")
	await frame()
	check(players.lighting().darkness_shown(), "di notte i giocatori vedono buio")
	check(players.lighting().ambient().is_equal_approx(TimeOfDay.ambient("night")), "pieno")
	check(master.lighting().ambient().get_luminance() > players.lighting().ambient().get_luminance(),
		"il master un po' meno")

# --- Fires in Map Forge -------------------------------------------------------------

func test_the_palette_has_fires() -> void:
	var lights := ForgePalette.lights()
	check(lights.has("campfire"), "il fuoco da campo")
	check(lights.has("torch"), "la torcia da parete")
	for key in lights:
		check(float(lights[key]["radius"]) > 0.0, "%s fa luce" % key)
		check(ResourceLoader.exists(ForgeStyle.PROPS_DIR + str(lights[key]["prop"])), "%s ha la sua figura" % key)
		check(ForgeDocument.type_label(key) != key, "%s ha un nome" % key)

func test_a_fire_is_kept_in_the_drawing() -> void:
	var doc := ForgeDocument.from_dict({"format": 1, "features": [
		{"mode": "light", "key": "torch", "seed": 3, "angle": 90, "anchors": [[125, 75]]}]})
	check_eq(doc.features.size(), 1, "una torcia, un solo punto")
	check_eq(doc.features[0].angle, 90, "con la sua direzione")
	var again := ForgeDocument.from_dict(doc.to_dict())
	check_eq(again.features[0].angle, 90, "riscritta e riletta")
	var lights := again.lights()
	check_eq(lights.size(), 1, "una luce nel disegno")
	check(Vector2(lights[0]["cell"]).is_equal_approx(Vector2(2.5, 1.5)), "misurata in celle")
	again.features[0].visible = false
	check(again.lights().is_empty(), "una luce nascosta non si accende")

func _forge() -> MapForge:
	var forge := preload("res://scenes/forge/map_forge.tscn").instantiate() as MapForge
	host.add_child(forge)
	_views.append(forge)
	forge.open_document(ForgeDocument.from_dict({"format": 1, "features": [
		{"mode": "area", "key": "grass", "seed": 1, "anchors": SQUARE}]}))
	return forge

func test_map_forge_places_a_campfire() -> void:
	var forge := _forge()
	forge.set_terrain("campfire")
	check_eq(forge.current_tool(), "place", "scegliere il fuoco prende lo strumento Posiziona")
	forge.place_light(Vector2(200, 220))
	check_eq(forge.elements().size(), 2, "il fuoco e' un elemento")
	var fire := forge.elements()[1]
	check_eq(fire.mode, "light", "una luce")
	check_eq(fire.key, "campfire", "un fuoco da campo")
	check(fire.anchors[0].is_equal_approx(Vector2(200, 220)), "dove si e' cliccato")
	check_eq(forge.selected_index(), 1, "e selezionato")
	check(fire.name != "", "con un nome")
	forge.undo()
	check_eq(forge.elements().size(), 1, "Annulla lo toglie")

func test_a_torch_turns_along_its_wall() -> void:
	var forge := _forge()
	forge.set_terrain("torch")
	forge.place_light(Vector2(150, 150))
	forge.set_element_angle(1, 135)
	check_eq(forge.elements()[1].angle, 135, "girata")
	forge.set_element_angle(1, 400)
	check_eq(forge.elements()[1].angle, 45, "a giro completo")
	forge.set_element_type(1, "campfire")
	check_eq(forge.elements()[1].key, "campfire", "una luce puo' diventare un'altra luce")
	forge.set_element_type(1, "forest")
	check_eq(forge.elements()[1].key, "campfire", "ma non un bosco")

func test_map_forge_shows_live_flames() -> void:
	var forge := _forge()
	forge.set_terrain("campfire")
	forge.place_light(Vector2(200, 220))
	check_eq(forge.lighting().light_count(), 1, "la fiamma si vede nell'editor")
	forge.set_element_visible(1, false)
	check_eq(forge.lighting().light_count(), 0, "nascosta, si spegne")

func test_a_forge_map_lights_its_fires_at_the_table() -> void:
	var doc := ForgeDocument.from_dict({"format": 1, "size_cells": [10, 8], "features": [
		{"mode": "light", "key": "campfire", "seed": 3, "anchors": [[125, 75]]}]})
	var image := Image.create(1000, 800, false, Image.FORMAT_RGB8)
	var path := work_path("fire_map.png")
	image.save_png(path)
	Session.add_map(ForgeMaps.make_map(doc, path, "Camp", 1000))
	Session.switch_master_map(0)
	Session.set_player_map(0)
	var players := make_view(FogLayer.RenderMode.PLAYER)
	await frame()
	var light := players.lighting()
	check_eq(light.light_count(), 1, "il fuoco arde al tavolo")
	check(light.light_position(0).is_equal_approx(Vector2(250, 150)),
		"nel punto giusto della griglia (%s)" % light.light_position(0))

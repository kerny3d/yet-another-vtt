extends VttTestCase
## The village and city generator (feature 059).

func _town(options := {}, existing: Array[ForgeFeature] = [], cells := Vector2i(36, 28)) -> Array[ForgeFeature]:
	return ForgeTown.generate(cells, existing, {"kind": "village", "density": 0.7, "walls": false, "seed": 5}.merged(options, true))

func _of(features: Array[ForgeFeature], mode: String, key := "") -> Array:
	return features.filter(func(f: ForgeFeature) -> bool: return f.mode == mode and (key == "" or f.key == key))

func test_an_empty_map_becomes_a_village() -> void:
	var town := _town()
	check(_of(town, "path").size() >= 2, "le strade")
	check(_of(town, "building").size() >= 6, "le case (%d)" % _of(town, "building").size())
	check_eq(_of(town, "object", "well").size(), 1, "un pozzo")
	check(_of(town, "building", "slate").is_empty(), "niente ardesia in un villaggio")

func test_a_city_is_denser_and_walled() -> void:
	var village := _town()
	var city := _town({"kind": "city", "walls": true})
	check(_of(city, "building").size() > _of(village, "building").size(), "piu' case")
	check_eq(_of(city, "wall", "wall").size(), 1, "le mura")
	check(ForgeWall.is_closed(_of(city, "wall", "wall")[0].anchors), "tutt'intorno")
	check(_of(city, "light", "lamp").size() > 0, "i lampioni")
	check(_of(city, "path", "street").size() >= 2, "strade lastricate")

func test_houses_keep_apart_and_off_the_roads() -> void:
	for kind in ["village", "city"]:
		for seed in [1, 2, 3]:
			var town := _town({"kind": kind, "walls": true, "seed": seed})
			var houses := _of(town, "building")
			var overlaps := 0
			var on_road := 0
			var outside := 0
			for i in houses.size():
				for j in range(i + 1, houses.size()):
					if not Geometry2D.intersect_polygons(houses[i].anchors, houses[j].anchors).is_empty():
						overlaps += 1
				for road in _of(town, "path"):
					for point in road.outline():
						if Geometry2D.is_point_in_polygon(point, houses[i].anchors):
							on_road += 1
							break
				for corner in houses[i].anchors:
					if not Rect2(0, 0, 36 * 50, 28 * 50).has_point(corner):
						outside += 1
			check_eq([overlaps, on_road, outside], [0, 0, 0], "%s %d" % [kind, seed])

func test_it_follows_the_roads_and_the_lakes_already_drawn() -> void:
	var road := ForgeFeature.make("path", "road", PackedVector2Array([Vector2(0, 300), Vector2(1800, 300)]), 1)
	var lake := ForgeFeature.make("area", "water", PackedVector2Array([Vector2(600, 0), Vector2(1200, 0),
		Vector2(1200, 700), Vector2(600, 700)]), 2)
	var town := _town({}, [road, lake])
	check(_of(town, "path").is_empty(), "nessuna strada in piu'")
	var houses := _of(town, "building")
	check(houses.size() >= 3, "case lungo la strada")
	for house in houses:
		check(Geometry2D.intersect_polygons(house.anchors, lake.anchors).is_empty(), "non nel lago")
		check(absf(ForgeBuilding.centre_of(house.anchors).y - 300.0) < 400.0, "vicino alla strada")

func test_the_same_seed_gives_the_same_town() -> void:
	var one := ForgeDocument.new()
	one.features = _town({"seed": 9})
	var two := ForgeDocument.new()
	two.features = _town({"seed": 9})
	check_eq(JSON.stringify(one.to_dict()), JSON.stringify(two.to_dict()), "stesso seme")
	two.features = _town({"seed": 10})
	check(JSON.stringify(one.to_dict()) != JSON.stringify(two.to_dict()), "altro seme, altro villaggio")

func test_a_tiny_map_does_not_break() -> void:
	for kind in ["village", "city"]:
		var town := _town({"kind": kind, "walls": true}, [], Vector2i(5, 5))
		check(_of(town, "wall", "wall").is_empty(), "%s: niente mura" % kind)

func test_one_undo_takes_the_town_back() -> void:
	var forge := preload("res://scenes/forge/map_forge.tscn").instantiate() as MapForge
	host.add_child(forge)
	_views.append(forge)
	forge.open_document(ForgeDocument.new())
	forge.generate_town({"kind": "village", "density": 0.7, "walls": false, "seed": 5})
	var first := forge.elements().size()
	check(first > 10, "il villaggio c'e' (%d)" % first)
	var names := {}
	for feature in forge.elements():
		names[feature.name] = true
	check_eq(names.size(), first, "ognuno col suo nome")
	forge.generate_town({"kind": "village", "density": 0.7, "walls": false, "seed": 6})
	var wells := _of(forge.elements(), "object", "well").size()
	check_eq(wells, 1, "un altro tentativo sostituisce il primo")
	forge.undo()
	check_eq(forge.elements().size(), 0, "Annulla toglie tutto")
	forge.generate_town({"kind": "village", "density": 0.7, "walls": false, "seed": 5})
	forge.set_element_seed(0, 77)
	var kept := forge.elements().size()
	forge.generate_town({"kind": "village", "density": 0.7, "walls": false, "seed": 6})
	check(forge.elements().size() >= kept, "ma non butta quello che si e' ritoccato")
	check_eq(forge.elements()[0].seed, 77, "resta")

func test_a_city_does_not_bury_the_roads_already_drawn() -> void:
	var forge := preload("res://scenes/forge/map_forge.tscn").instantiate() as MapForge
	host.add_child(forge)
	_views.append(forge)
	forge.open_document(ForgeDocument.from_dict({"format": 1, "features": [
		{"mode": "path", "key": "street", "seed": 1, "anchors": [[-50, 500], [1450, 500]]}]}))
	forge.generate_town({"kind": "city", "density": 0.7, "walls": false, "seed": 5})
	check_eq(forge.elements()[0].key, "earth", "la terra battuta sta sotto")
	check_eq(forge.elements()[1].key, "street", "la strada disegnata sopra")

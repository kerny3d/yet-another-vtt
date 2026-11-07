extends VttTestCase
## The players' frame on the master's map (feature 022): which region of the map
## the player window shows, and where "Centra sui giocatori" points it.

func _map(type: int, rotation := 0) -> MapData:
	var map := MapData.new()
	map.map_id = "m"
	map.map_type = type
	map.rotation_degrees = rotation
	return map

func _player_at(map_id: String, cell: Vector2i) -> PlayerData:
	var p := PlayerData.new()
	p.positions[map_id] = cell
	return p

func test_an_ambient_map_fits_the_player_window_then_zooms() -> void:
	var map := _map(MapData.MapType.AMBIENT)
	var size := Vector2(2000, 1000)
	# A square window on a 2:1 map: the map fits by width, and the window shows
	# more than the map's height.
	check_eq(PlayerFrame.visible_size(map, size, Vector2(1000, 1000), 0.0, 1.0), Vector2(2000, 2000), "zoom 1: tutta la larghezza")
	check_eq(PlayerFrame.visible_size(map, size, Vector2(1000, 1000), 0.0, 2.0), Vector2(1000, 1000), "zoom 2: meta'")

func test_a_combat_map_shows_what_its_physical_scale_allows() -> void:
	# 40 px/cm and 2.5 cm per cell: a cell is 100 screen pixels, one grid unit each.
	var size := Vector2(5000, 5000)
	check_eq(PlayerFrame.visible_size(_map(MapData.MapType.COMBAT), size, Vector2(1600, 900), 40.0, 3.0),
		Vector2(1600, 900), "lo zoom non conta in combattimento")
	check_eq(PlayerFrame.visible_size(_map(MapData.MapType.COMBAT, 90), size, Vector2(1600, 900), 40.0, 1.0),
		Vector2(900, 1600), "ruotata di 90 gradi: larghezza e altezza si scambiano")
	check_eq(PlayerFrame.visible_size(_map(MapData.MapType.COMBAT), size, Vector2(1600, 900), 0.0, 1.0),
		Vector2.ZERO, "senza scala fisica non si sa")

func test_the_region_is_clamped_like_the_player_window() -> void:
	var map := _map(MapData.MapType.AMBIENT)
	var origin := Vector2(-300, 200)
	var size := Vector2(2000, 1000)
	# Zoom 2 shows 1000x1000: asked to look at the far left, the window stops at
	# the map's edge horizontally, and centres vertically where the map is shorter.
	var region := PlayerFrame.region(map, origin, size, Vector2(0.0, 0.0), Vector2(1000, 1000), 0.0, 2.0)
	check_eq(region, Rect2(origin + Vector2(0, 0), Vector2(1000, 1000)), "bloccata al bordo sinistro")
	check_eq(PlayerFrame.region(map, origin, Vector2.ZERO, Vector2(0.5, 0.5), Vector2(1000, 1000), 0.0, 1.0),
		Rect2(), "nessuna mappa, nessuna cornice")
	check_eq(PlayerFrame.region(map, origin, size, Vector2(0.5, 0.5), Vector2.ZERO, 0.0, 1.0),
		Rect2(), "finestra dei giocatori di dimensione ignota, nessuna cornice")

func test_dragging_the_frame_moves_the_player_view_center() -> void:
	var origin := Vector2(100, 100)
	var size := Vector2(1000, 500)
	check_eq(PlayerFrame.norm_center(Vector2(600, 350), origin, size), Vector2(0.5, 0.5), "centro della mappa")
	check_eq(PlayerFrame.norm_center(Vector2(100, 100), origin, size), Vector2(0, 0), "angolo")

func test_center_on_players_frames_the_group() -> void:
	var players: Array[PlayerData] = [
		_player_at("m", Vector2i(2, 3)),
		_player_at("m", Vector2i(6, 5)),
		_player_at("other", Vector2i(40, 40)),
	]
	# Cells (2,3) and (6,5) span (200,300)-(700,600): the group's centre is (450,450).
	var center: Variant = PlayerFrame.group_center(_map(MapData.MapType.COMBAT), players, Vector2.ZERO, Vector2(1000, 1000))
	check_eq(center, Vector2(0.45, 0.45), "centro del gruppo, ignorando chi e' su un'altra mappa")
	var nobody: Array[PlayerData] = [_player_at("other", Vector2i(1, 1))]
	check_eq(PlayerFrame.group_center(_map(MapData.MapType.COMBAT), nobody, Vector2.ZERO, Vector2(1000, 1000)),
		null, "nessun giocatore sulla mappa")

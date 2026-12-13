extends VttTestCase
## The ruler (feature 041): with the Ruler tool the master drags from one cell
## to another; master and players see the line and its length, counted with
## the project's diagonal rule. It stays until Esc; a new drag replaces it.

func _two_views() -> Array:
	var path := work_path("ruler_map.png")
	Image.create(2000, 1500, false, Image.FORMAT_RGB8).save_png(path)
	var map := MapData.new()
	map.image_path = path
	map.map_scale = 1.0
	Session.add_map(map)
	Session.switch_master_map(0)
	Session.set_player_map(0)
	var master := make_view(FogLayer.RenderMode.MASTER)
	var players := make_view(FogLayer.RenderMode.PLAYER)
	await frame()
	return [master, players]

func _drag(view: MapView, from: Vector2, to: Vector2) -> void:
	view._handle_left_press(view.to_global(from))
	view._handle_left_drag(view.to_global((from + to) * 0.5))
	view._handle_left_drag(view.to_global(to))
	view._handle_left_release()

func test_a_drag_with_the_ruler_measures() -> void:
	var v: Array = await _two_views()
	var master: MapView = v[0]
	var players: MapView = v[1]
	master.ruler_mode = true
	Session.is_dirty = false
	_drag(master, Vector2(150, 150), Vector2(350, 250))
	await frame()
	check_eq(Session.ruler.get("from"), Vector2i(1, 1), "parte dalla casella premuta")
	check_eq(Session.ruler.get("to"), Vector2i(3, 2), "arriva dove si rilascia")
	check_eq(players.ruler_layer().distance_m(), 4.5, "un passo dritto e una diagonale da 3 m: 4,5 m")
	check(players.ruler_layer().is_showing(), "i giocatori lo vedono")
	check(master.ruler_layer().is_showing(), "e il master pure")
	check(not Session.is_dirty, "misurare non modifica il progetto")

func test_the_ruler_neither_paints_nor_moves_tokens() -> void:
	var v: Array = await _two_views()
	var master: MapView = v[0]
	var goblin := Session.add_enemy(0, "Goblin", Color.RED)
	Session.move_enemy(goblin, Vector2i(1, 1))
	await frame()
	master.ruler_mode = true
	master.active_fog_tool = MapView.FogTool.PAINT_SINGLE
	_drag(master, Vector2(150, 150), Vector2(550, 150))
	check_eq(goblin.cell, Vector2i(1, 1), "il goblin sotto il righello resta dov'e'")
	check(not Session.is_fog_hidden(0, Vector2i(3, 1)), "e la nebbia non si dipinge")
	check_eq(Session.ruler.get("to"), Vector2i(5, 1), "si misura e basta")

func test_a_new_drag_replaces_it_and_clear_removes_it() -> void:
	var v: Array = await _two_views()
	var master: MapView = v[0]
	var players: MapView = v[1]
	master.ruler_mode = true
	_drag(master, Vector2(150, 150), Vector2(350, 150))
	_drag(master, Vector2(550, 550), Vector2(550, 950))
	check_eq(Session.ruler.get("from"), Vector2i(5, 5), "il nuovo righello sostituisce il vecchio")
	Session.clear_ruler()
	await frame()
	check(not players.ruler_layer().is_showing(), "tolto, sparisce per tutti")

func test_the_length_follows_the_diagonal_rule() -> void:
	var v: Array = await _two_views()
	var players: MapView = v[1]
	Session.set_ruler(0, Vector2i(0, 0), Vector2i(3, 3))
	await frame()
	check_eq(players.ruler_layer().distance_m(), 9.0, "tre diagonali da 3 m")
	Session.set_diagonal_rule("alternate")
	await frame()
	check_eq(players.ruler_layer().distance_m(), 6.0, "alternate: 1,5 + 3 + 1,5")

func test_the_length_reads_in_metres_and_cells() -> void:
	check_eq(RulerLayer.length_text(7.5, ","), "7,5 m · 5 cells", "metri con la virgola e caselle")
	check_eq(RulerLayer.length_text(9.0, "."), "9 m · 6 cells", "senza decimali quando non servono")
	check_eq(RulerLayer.length_text(1.5, ","), "1,5 m · 1 cell", "una casella sola")

func test_a_new_project_or_a_removed_map_has_no_ruler() -> void:
	await _two_views()
	Session.set_ruler(0, Vector2i(0, 0), Vector2i(2, 0))
	Session.remove_map(0)
	check(Session.ruler.is_empty(), "togliere la mappa toglie il righello")
	Session.set_ruler(-1, Vector2i(0, 0), Vector2i(2, 0))
	check(Session.ruler.is_empty(), "senza mappa non c'e' righello")

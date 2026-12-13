extends VttTestCase
## The ruler and its area (features 041, 042): with the Ruler tool the master
## drags from a cell - or from a token - to another cell. Master and players see
## the line, its length by the project's diagonal rule, and the area of that
## size: centred on the cell, or the token's range from the edge of its
## footprint. It stays until Esc; a new drag replaces it.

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
	view.ruler_mode = true
	view._handle_left_press(view.to_global(from))
	view._handle_left_drag(view.to_global((from + to) * 0.5))
	view._handle_left_drag(view.to_global(to))
	view._handle_left_release()

func test_a_drag_from_a_cell_measures_and_draws_the_area() -> void:
	var v: Array = await _two_views()
	var players: MapView = v[1]
	Session.is_dirty = false
	_drag(v[0], Vector2(550, 550), Vector2(750, 550))
	await frame()
	check_eq(Session.ruler.get("from"), Vector2i(5, 5), "parte dalla casella premuta")
	check_eq(Session.ruler.get("to"), Vector2i(7, 5), "arriva dove si rilascia")
	check_eq(players.ruler_layer().distance_m(), 3.0, "due caselle: 3 m")
	check_eq(players.area_layer().cell_count(), 13, "e l'area di 3 m attorno al punto: un rombo di 13 caselle")
	check(players.area_layer().has_cell(Vector2i(5, 5)), "il punto di partenza e' nell'area")
	check(not Session.is_dirty, "misurare non modifica il progetto")

func test_the_area_grows_with_the_ruler() -> void:
	var v: Array = await _two_views()
	var players: MapView = v[1]
	_drag(v[0], Vector2(550, 550), Vector2(650, 550))
	await frame()
	var small := players.area_layer().cell_count()
	_drag(v[0], Vector2(550, 550), Vector2(950, 550))
	await frame()
	check(players.area_layer().cell_count() > small, "allungando il righello l'area cresce")
	check(players.area_layer().has_cell(Vector2i(9, 5)), "fino in fondo al righello")
	check(not players.area_layer().has_cell(Vector2i(10, 5)), "e non oltre")

func test_from_a_token_it_is_its_range_from_the_edge() -> void:
	var v: Array = await _two_views()
	var ogre := Session.add_enemy(0, "Ogre", Color.GREEN, 2)
	Session.move_enemy(ogre, Vector2i(4, 4))
	await frame()
	var players: MapView = v[1]
	_drag(v[0], Vector2(450, 450), Vector2(750, 450))
	await frame()
	check_eq(players.ruler_layer().distance_m(), 3.0, "dal bordo dell'ogre (colonna 5) alla colonna 7: 3 m")
	check(not players.area_layer().has_cell(Vector2i(4, 4)), "le caselle dell'ogre non sono la sua gittata")
	check(players.area_layer().has_cell(Vector2i(3, 3)), "una diagonale dall'angolo: dentro")
	check_eq(ogre.cell, Vector2i(4, 4), "e l'ogre non si sposta")

func test_a_hidden_npc_keeps_its_range_secret() -> void:
	var v: Array = await _two_views()
	var spy := Session.add_enemy(0, "Spy", Color.BLACK)
	Session.move_enemy(spy, Vector2i(4, 4))
	Session.set_enemy_hidden(spy, true)
	await frame()
	_drag(v[0], Vector2(450, 450), Vector2(850, 450))
	await frame()
	check(v[0].area_layer().cell_count() > 0, "il master vede la gittata della spia")
	check(not v[1].ruler_layer().is_showing(), "i giocatori non vedono il righello")
	check_eq(v[1].area_layer().cell_count(), 0, "ne' l'area")

func test_the_ruler_neither_paints_nor_moves_tokens() -> void:
	var v: Array = await _two_views()
	var master: MapView = v[0]
	var goblin := Session.add_enemy(0, "Goblin", Color.RED)
	Session.move_enemy(goblin, Vector2i(1, 1))
	await frame()
	master.active_fog_tool = MapView.FogTool.PAINT_SINGLE
	_drag(master, Vector2(150, 150), Vector2(550, 150))
	check_eq(goblin.cell, Vector2i(1, 1), "il goblin sotto il righello resta dov'e'")
	check(not Session.is_fog_hidden(0, Vector2i(3, 1)), "e la nebbia non si dipinge")
	check_eq(Session.ruler.get("to"), Vector2i(5, 1), "si misura e basta")

func test_a_new_drag_replaces_it_and_clear_removes_it() -> void:
	var v: Array = await _two_views()
	var players: MapView = v[1]
	_drag(v[0], Vector2(150, 150), Vector2(350, 150))
	_drag(v[0], Vector2(550, 550), Vector2(550, 950))
	check_eq(Session.ruler.get("from"), Vector2i(5, 5), "il nuovo righello sostituisce il vecchio")
	Session.clear_ruler()
	await frame()
	check(not players.ruler_layer().is_showing(), "tolto, sparisce per tutti")
	check_eq(players.area_layer().cell_count(), 0, "e l'area con lui")

func test_the_length_follows_the_diagonal_rule() -> void:
	var v: Array = await _two_views()
	var players: MapView = v[1]
	_drag(v[0], Vector2(50, 50), Vector2(350, 350))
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

func test_the_ruler_is_an_arrow_from_start_to_end() -> void:
	var head := RulerLayer.arrow_head(Vector2(0, 0), Vector2(300, 0), 40.0)
	check_eq(head.size(), 3, "la punta e' un triangolo")
	check_eq(head[0], Vector2(300, 0), "la punta sta sul centro della casella d'arrivo")
	check(head[1].x < 300 and head[2].x < 300, "e punta verso l'arrivo, non verso la partenza")
	check(is_equal_approx(head[1].y, -head[2].y), "simmetrica rispetto alla linea")
	check_eq(RulerLayer.arrow_head(Vector2(5, 5), Vector2(5, 5), 40.0).size(), 0, "righello di lunghezza zero: nessuna punta")

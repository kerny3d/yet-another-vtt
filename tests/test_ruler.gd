extends VttTestCase
## The ruler (features 041, 043, 044): with the Ruler tool the master drags
## from a cell - or from a token, measuring from its edge - to another cell.
## Master and players see the arrow and its length by the project's diagonal
## rule. A handle on its tip changes it; a right click on the handle or the
## arrow removes it, as does Esc. One ruler; a new drag replaces it.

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

func test_a_drag_from_a_cell_measures() -> void:
	var v: Array = await _two_views()
	var players: MapView = v[1]
	Session.is_dirty = false
	_drag(v[0], Vector2(550, 550), Vector2(750, 550))
	await frame()
	check_eq(Session.ruler.get("from"), Vector2i(5, 5), "parte dalla casella premuta")
	check_eq(Session.ruler.get("to"), Vector2i(7, 5), "arriva dove si rilascia")
	check_eq(players.ruler_layer().distance_m(), 3.0, "due caselle: 3 m")
	check_eq(players.area_layer().cell_count(), 0, "il righello non disegna aree: l'area e' un'altra cosa")
	check(not Session.is_dirty, "misurare non modifica il progetto")

func test_from_a_token_it_measures_from_the_edge() -> void:
	var v: Array = await _two_views()
	var ogre := Session.add_enemy(0, "Ogre", Color.GREEN, 2)
	Session.move_enemy(ogre, Vector2i(4, 4))
	await frame()
	_drag(v[0], Vector2(450, 450), Vector2(750, 450))
	await frame()
	check_eq(v[1].ruler_layer().distance_m(), 3.0, "dal bordo dell'ogre (colonna 5) alla colonna 7: 3 m")
	check_eq(ogre.cell, Vector2i(4, 4), "e l'ogre non si sposta")

func test_a_hidden_npc_keeps_its_ruler_secret() -> void:
	var v: Array = await _two_views()
	var spy := Session.add_enemy(0, "Spy", Color.BLACK)
	Session.move_enemy(spy, Vector2i(4, 4))
	Session.set_enemy_hidden(spy, true)
	await frame()
	_drag(v[0], Vector2(450, 450), Vector2(850, 450))
	await frame()
	check(v[0].ruler_layer().is_showing(), "il master vede il righello dalla spia")
	check(not v[1].ruler_layer().is_showing(), "i giocatori no")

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

func test_the_length_follows_the_diagonal_rule() -> void:
	var v: Array = await _two_views()
	var players: MapView = v[1]
	_drag(v[0], Vector2(50, 50), Vector2(350, 350))
	await frame()
	check_eq(players.ruler_layer().distance_m(), 6.0, "tre diagonali alternate: 1,5 + 3 + 1,5")
	Session.set_diagonal_rule("diagonal_3")
	await frame()
	check_eq(players.ruler_layer().distance_m(), 9.0, "con la flag nascosta, tutte da 3 m: 9 m")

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

func test_dragging_the_tip_changes_the_end() -> void:
	var v: Array = await _two_views()
	var master: MapView = v[0]
	_drag(master, Vector2(150, 150), Vector2(450, 150))
	master.ruler_mode = false
	await frame()
	var tip := master.ruler_layer().tip_point()
	check_eq(tip, Vector2(450, 150), "la maniglia e' sulla punta")
	master._handle_left_press(master.to_global(tip))
	master._handle_left_drag(master.to_global(Vector2(450, 650)))
	master._handle_left_release()
	check_eq(Session.ruler.get("from"), Vector2i(1, 1), "la partenza resta")
	check_eq(Session.ruler.get("to"), Vector2i(4, 6), "l'arrivo segue la maniglia")

func test_a_right_click_on_the_arrow_or_its_tip_removes_it() -> void:
	var v: Array = await _two_views()
	var master: MapView = v[0]
	_drag(master, Vector2(150, 150), Vector2(750, 150))
	await frame()
	check(master._handle_right_press(master.to_global(Vector2(450, 160))), "sulla freccia")
	check(Session.ruler.is_empty(), "il tasto destro la toglie")
	_drag(master, Vector2(150, 150), Vector2(750, 150))
	await frame()
	check(not master._handle_right_press(master.to_global(Vector2(450, 650))), "lontano dalla freccia sposta la vista")
	check(master._handle_right_press(master.to_global(Vector2(750, 150))), "sulla punta")
	check(Session.ruler.is_empty(), "anche dalla punta")

func test_the_area_handle_comes_first() -> void:
	var v: Array = await _two_views()
	var master: MapView = v[0]
	_drag(master, Vector2(150, 650), Vector2(550, 650))
	master.ruler_mode = false
	# The area's handle on its top cell, (5, 6): right on the ruler's tip.
	Session.set_area_at_cell(0, Vector2i(5, 8), 3.0)
	await frame()
	check_eq(master.area_grip().point(), master.ruler_layer().tip_point(), "le due maniglie si sovrappongono")
	master._handle_left_press(master.to_global(Vector2(550, 650)))
	master._handle_left_drag(master.to_global(Vector2(950, 650)))
	master._handle_left_release()
	check_eq(Session.ruler.get("to"), Vector2i(5, 6), "il righello non si muove")
	check(master.area_layer().has_cell(Vector2i(9, 6)), "si muove l'area, che sta sopra")
	check(master._handle_right_press(master.to_global(master.area_grip().point())), "tasto destro sulla maniglia dell'area")
	check(Session.area.is_empty(), "toglie l'area")
	check(not Session.ruler.is_empty(), "e lascia il righello")

func test_one_area_and_one_ruler_together() -> void:
	var v: Array = await _two_views()
	_drag(v[0], Vector2(150, 150), Vector2(550, 150))
	Session.set_area_at_cell(0, Vector2i(5, 8), 3.0)
	Session.set_area_at_cell(0, Vector2i(15, 12), 6.0)
	await frame()
	check(v[1].ruler_layer().is_showing(), "il righello resta quando arriva un'area")
	check_eq(int(Session.area["metres"]), 6, "una sola area: l'ultima")
	check(not v[1].area_layer().has_cell(Vector2i(5, 8)), "la prima e' sparita")


# --- Feature 047: the ruler draws its circle too ---

func test_the_ruler_draws_the_area_of_its_length() -> void:
	var v: Array = await _two_views()
	var players: MapView = v[1]
	_drag(v[0], Vector2(550, 550), Vector2(750, 550))
	await frame()
	check_eq(players.ruler_area_layer().cell_count(), 21, "3 m attorno alla partenza: 21 caselle a diagonali alternate")
	check(players.ruler_area_layer().has_cell(Vector2i(7, 5)), "fino alla punta")
	check_eq(players.area_layer().cell_count(), 0, "e' il cerchio del righello, non l'area del menu")
	Session.move_ruler_end(Vector2i(9, 5))
	await frame()
	check(players.ruler_area_layer().has_cell(Vector2i(9, 5)), "allungando il righello il cerchio cresce")
	Session.clear_ruler()
	await frame()
	check_eq(players.ruler_area_layer().cell_count(), 0, "tolto il righello, se ne va anche il cerchio")

func test_from_a_token_the_circle_is_its_range() -> void:
	var v: Array = await _two_views()
	var ogre := Session.add_enemy(0, "Ogre", Color.GREEN, 2)
	Session.move_enemy(ogre, Vector2i(4, 4))
	await frame()
	_drag(v[0], Vector2(450, 450), Vector2(750, 450))
	await frame()
	var circle: AreaLayer = v[1].ruler_area_layer()
	check(circle.has_cell(Vector2i(7, 4)), "dal bordo dell'ogre fino alla punta")
	check(circle.has_cell(Vector2i(4, 4)), "senza buco sotto l'ogre")
	check(circle.has_cell(Vector2i(3, 3)), "una diagonale dall'angolo: dentro")

func test_the_circle_of_a_secret_ruler_stays_secret() -> void:
	var v: Array = await _two_views()
	var spy := Session.add_enemy(0, "Spy", Color.BLACK)
	Session.move_enemy(spy, Vector2i(4, 4))
	Session.set_enemy_hidden(spy, true)
	await frame()
	_drag(v[0], Vector2(450, 450), Vector2(850, 450))
	await frame()
	check(v[0].ruler_area_layer().cell_count() > 0, "il master vede il cerchio")
	check_eq(v[1].ruler_area_layer().cell_count(), 0, "i giocatori no")

func test_the_circle_is_a_dashed_outline_that_does_not_muddy_the_area() -> void:
	var v: Array = await _two_views()
	var circle: AreaLayer = v[1].ruler_area_layer()
	check(circle.dashed, "il cerchio del righello e' tratteggiato")
	check_eq(circle.fill.a, 0.0, "e vuoto: sopra un'area arancione non ne sporca il colore")
	check(not v[1].area_layer().dashed, "l'area resta piena, con il contorno continuo")

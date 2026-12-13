extends VttTestCase
## Range and area previews (features 040, 044): the master picks a size from 3 to 18
## metres (a cell is 1.5 m), then clicks a PC or NPC - its range, measured from
## the edge of its footprint, following it - or a cell - the area of an attack
## centred there. Master and players see the cells inside. The diagonal rule
## is the group's: each diagonal 3 m (default), alternating 1.5/3, or 1.5.

func _map() -> void:
	var path := work_path("area_map.png")
	Image.create(2000, 2000, false, Image.FORMAT_RGB8).save_png(path)
	var map := MapData.new()
	map.image_path = path
	map.map_scale = 1.0
	Session.add_map(map)
	Session.switch_master_map(0)
	Session.set_player_map(0)

const BIG := Rect2i(-100, -100, 200, 200)

func test_the_three_diagonal_rules() -> void:
	check_eq(AreaOfEffect.distance_m(Vector2i(0, 0), Vector2i(2, 1), "diagonal_3"), 4.5, "un passo dritto e uno in diagonale: 1,5 + 3")
	check_eq(AreaOfEffect.distance_m(Vector2i(0, 0), Vector2i(2, 2), "diagonal_3"), 6.0, "due diagonali: 3 + 3")
	check_eq(AreaOfEffect.distance_m(Vector2i(0, 0), Vector2i(2, 2), "alternate"), 4.5, "alternate: 1,5 + 3")
	check_eq(AreaOfEffect.distance_m(Vector2i(0, 0), Vector2i(3, 3), "alternate"), 6.0, "alternate: 1,5 + 3 + 1,5")
	check_eq(AreaOfEffect.distance_m(Vector2i(0, 0), Vector2i(2, 2), "uniform"), 3.0, "ogni passo 1,5")
	check_eq(AreaOfEffect.SIZES_M, [3, 6, 9, 12, 15, 18], "le sei misure")

func test_an_area_counts_the_cells_within_reach() -> void:
	var at := [Vector2i(0, 0)]
	check_eq(AreaOfEffect.cells(at, 3.0, "diagonal_3", BIG, true).size(), 13, "3 m con diagonali da 3: un rombo di 13 caselle")
	check_eq(AreaOfEffect.cells(at, 3.0, "uniform", BIG, true).size(), 25, "3 m a passi da 1,5: un quadrato 5x5")
	check_eq(AreaOfEffect.cells(at, 3.0, "alternate", BIG, true).size(), 21, "3 m alternate: il 5x5 senza gli angoli")
	check(AreaOfEffect.cells(at, 3.0, "diagonal_3", BIG, true).has(Vector2i(0, 0)), "il centro dell'area ne fa parte")

func test_a_range_is_measured_from_the_edge_of_a_large_token() -> void:
	var ogre := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]
	var cells := AreaOfEffect.cells(ogre, 3.0, "diagonal_3", BIG, false)
	check(not cells.has(Vector2i(0, 0)), "le caselle della pedina non sono la sua gittata")
	check(cells.has(Vector2i(3, 0)), "due caselle a destra del bordo: dentro")
	check(not cells.has(Vector2i(4, 0)), "tre caselle a destra del bordo: fuori")
	check(cells.has(Vector2i(-1, -1)), "una diagonale dall'angolo: 3 m, dentro")
	check(not cells.has(Vector2i(-2, -1)), "una diagonale e un passo: 4,5 m, fuori")

func test_an_area_stays_inside_the_map() -> void:
	var cells := AreaOfEffect.cells([Vector2i(0, 0)], 3.0, "diagonal_3", Rect2i(0, 0, 10, 10), true)
	check_eq(cells.size(), 6, "nell'angolo della mappa resta un quarto di rombo")

func test_an_area_on_a_cell_is_seen_by_master_and_players() -> void:
	_map()
	var master := make_view(FogLayer.RenderMode.MASTER)
	var players := make_view(FogLayer.RenderMode.PLAYER)
	await frame()
	Session.is_dirty = false
	Session.set_area_at_cell(0, Vector2i(5, 5), 3.0)
	await frame()
	check_eq(master.area_layer().cell_count(), 21, "il master vede l'area: 3 m a diagonali alternate, 21 caselle")
	check_eq(players.area_layer().cell_count(), 21, "e anche i giocatori")
	check_eq(players.area_layer().label_text(), "3 m", "con la misura scritta")
	check(not Session.is_dirty, "un'area non e' una modifica del progetto")
	Session.clear_area()
	await frame()
	check_eq(players.area_layer().cell_count(), 0, "tolta, sparisce per tutti")

func test_a_range_follows_its_token() -> void:
	_map()
	var aria := PlayerData.create("Aria", "")
	Session.add_player(aria)
	Session.move_player(aria, Session.maps[0].map_id, Vector2i(5, 5))
	var players := make_view(FogLayer.RenderMode.PLAYER)
	await frame()
	Session.set_area_on_player(aria, 0, 3.0)
	await frame()
	check_eq(players.area_layer().cell_count(), 21, "la gittata di 3 m di Aria: la forma intera, la sua casella compresa")
	check(players.area_layer().has_cell(Vector2i(7, 5)), "fin dove arriva")
	Session.move_player(aria, Session.maps[0].map_id, Vector2i(10, 5))
	await frame()
	check(players.area_layer().has_cell(Vector2i(12, 5)), "Aria si sposta e la gittata la segue")
	check(not players.area_layer().has_cell(Vector2i(7, 5)), "e lascia il punto di prima")

func test_the_range_of_a_hidden_npc_is_the_masters_secret() -> void:
	_map()
	var spy := Session.add_enemy(0, "Spy", Color.BLACK)
	Session.move_enemy(spy, Vector2i(4, 4))
	Session.set_enemy_hidden(spy, true)
	var master := make_view(FogLayer.RenderMode.MASTER)
	var players := make_view(FogLayer.RenderMode.PLAYER)
	await frame()
	Session.set_area_on_enemy(spy, 6.0)
	await frame()
	check(master.area_layer().cell_count() > 0, "il master vede la gittata della spia")
	check_eq(players.area_layer().cell_count(), 0, "i giocatori no: la spia non c'e'")
	Session.set_enemy_hidden(spy, false)
	await frame()
	check(players.area_layer().cell_count() > 0, "mostrata la spia, si vede anche la gittata")
	Session.remove_enemy(0, spy)
	await frame()
	check(Session.area.is_empty(), "tolta la pedina, la sua gittata se ne va con lei")

func test_diagonals_always_alternate() -> void:
	_map()
	check_eq(Session.diagonal_rule, "alternate", "le diagonali alternano 1,5 e 3 m")
	Session.set_diagonal_rule("uniform")
	var path := work_path("rule.yavtt")
	check_eq(ProjectFile.save(path, Session), "", "salvato")
	check_eq(load_detached(path).diagonal_rule, "alternate", "un progetto salvato con un'altra regola si riapre alternato: non c'e' scelta")
	check_eq(load_detached(fixture_copy()).diagonal_rule, "alternate", "e cosi' un progetto vecchio")

func test_with_the_hidden_flag_the_rule_belongs_to_the_project() -> void:
	var before: Variant = ProjectSettings.get_setting(FeatureFlags.DIAGONAL_RULE_CHOICE, false)
	ProjectSettings.set_setting(FeatureFlags.DIAGONAL_RULE_CHOICE, true)
	_map()
	Session.is_dirty = false
	Session.set_diagonal_rule("uniform")
	check(Session.is_dirty, "cambiarla e' una modifica del progetto")
	Session.set_diagonal_rule("nonsense")
	check_eq(Session.diagonal_rule, "uniform", "una regola sconosciuta e' ignorata")
	var path := work_path("rule_flag.yavtt")
	check_eq(ProjectFile.save(path, Session), "", "salvato")
	check_eq(load_detached(path).diagonal_rule, "uniform", "e riaperto con la stessa regola")
	ProjectSettings.set_setting(FeatureFlags.DIAGONAL_RULE_CHOICE, before)

func test_a_new_project_has_no_area() -> void:
	_map()
	Session.set_area_at_cell(0, Vector2i(1, 1), 9.0)
	Session.new_project()
	check(Session.area.is_empty(), "un progetto nuovo parte senza aree")

# --- Feature 044: the area has a handle on its top cell ---

func _drag_handle(view: MapView, from: Vector2, to: Vector2) -> void:
	view._handle_left_press(view.to_global(from))
	view._handle_left_drag(view.to_global((from + to) * 0.5))
	view._handle_left_drag(view.to_global(to))
	view._handle_left_release()

func test_the_handle_sits_on_the_top_cell() -> void:
	_map()
	var master := make_view(FogLayer.RenderMode.MASTER)
	await frame()
	Session.set_area_at_cell(0, Vector2i(5, 8), 3.0)
	await frame()
	check_eq(master.area_grip().point(), Vector2(5.5, 6.5) * MapView.GRID_CELL_UNIT, "sul centro della casella piu' in alto")

func test_dragging_the_handle_moves_the_area() -> void:
	_map()
	var master := make_view(FogLayer.RenderMode.MASTER)
	var players := make_view(FogLayer.RenderMode.PLAYER)
	await frame()
	Session.set_area_at_cell(0, Vector2i(5, 5), 3.0)
	await frame()
	Session.is_dirty = false
	var grip := master.area_grip().point()
	_drag_handle(master, grip, grip + Vector2(2, 1) * MapView.GRID_CELL_UNIT)
	await frame()
	check(players.area_layer().has_cell(Vector2i(9, 6)), "l'area si e' spostata di due caselle a destra e una giu'")
	check(not players.area_layer().has_cell(Vector2i(3, 5)), "e ha lasciato il posto di prima")
	check_eq(players.area_layer().cell_count(), 21, "con la stessa forma")
	check(not Session.is_dirty, "spostarla non modifica il progetto")

func test_dragging_a_range_off_its_token_leaves_the_token_there() -> void:
	_map()
	var aria := PlayerData.create("Aria", "")
	Session.add_player(aria)
	var map_id := Session.maps[0].map_id
	Session.move_player(aria, map_id, Vector2i(5, 5))
	var master := make_view(FogLayer.RenderMode.MASTER)
	var players := make_view(FogLayer.RenderMode.PLAYER)
	await frame()
	Session.set_area_on_player(aria, 0, 3.0)
	await frame()
	var grip := master.area_grip().point()
	_drag_handle(master, grip, grip + Vector2(3, 0) * MapView.GRID_CELL_UNIT)
	await frame()
	check_eq(aria.positions.get(map_id), Vector2i(5, 5), "Aria resta dov'e'")
	check(players.area_layer().has_cell(Vector2i(10, 5)), "la gittata si e' spostata")
	check(players.area_layer().has_cell(Vector2i(8, 5)), "senza buco")
	check_eq(players.area_layer().cell_count(), 21, "come un'area di 3 m su una casella")
	Session.move_player(aria, map_id, Vector2i(1, 1))
	await frame()
	check(players.area_layer().has_cell(Vector2i(10, 5)), "e non segue piu' Aria")

func test_a_right_click_on_the_handle_removes_the_area() -> void:
	_map()
	var master := make_view(FogLayer.RenderMode.MASTER)
	await frame()
	Session.set_area_at_cell(0, Vector2i(5, 5), 6.0)
	await frame()
	check(not master._handle_right_press(master.to_global(Vector2(50, 50))), "lontano dalla maniglia il tasto destro sposta la vista")
	check(not Session.area.is_empty(), "e l'area resta")
	check(master._handle_right_press(master.to_global(master.area_grip().point())), "sulla maniglia")
	check(Session.area.is_empty(), "il tasto destro la toglie")

func test_only_the_master_sees_the_handle() -> void:
	_map()
	var master := make_view(FogLayer.RenderMode.MASTER)
	var players := make_view(FogLayer.RenderMode.PLAYER)
	await frame()
	Session.set_area_at_cell(0, Vector2i(5, 5), 3.0)
	await frame()
	check(master.area_grip().shows_handle(), "il master ha la maniglia")
	check(not players.area_grip().shows_handle(), "i giocatori vedono l'area senza maniglia")


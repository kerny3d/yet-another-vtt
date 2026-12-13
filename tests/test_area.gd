extends VttTestCase
## Range and area previews (feature 040): the master picks a size from 3 to 18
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
	check_eq(master.area_layer().cell_count(), 13, "il master vede l'area")
	check_eq(players.area_layer().cell_count(), 13, "e anche i giocatori")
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
	check_eq(players.area_layer().cell_count(), 12, "la gittata di 3 m di Aria: il rombo senza la sua casella")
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

func test_the_diagonal_rule_belongs_to_the_project() -> void:
	_map()
	check_eq(Session.diagonal_rule, "diagonal_3", "di partenza: diagonali da 3 m")
	Session.is_dirty = false
	Session.set_diagonal_rule("uniform")
	check(Session.is_dirty, "cambiarla e' una modifica del progetto")
	Session.set_diagonal_rule("nonsense")
	check_eq(Session.diagonal_rule, "uniform", "una regola sconosciuta e' ignorata")
	var path := work_path("rule.yavtt")
	check_eq(ProjectFile.save(path, Session), "", "salvato")
	check_eq(load_detached(path).diagonal_rule, "uniform", "e riaperto con la stessa regola")
	check_eq(load_detached(fixture_copy()).diagonal_rule, "diagonal_3", "un progetto vecchio usa le diagonali da 3 m")

func test_a_new_project_has_no_area() -> void:
	_map()
	Session.set_area_at_cell(0, Vector2i(1, 1), 9.0)
	Session.new_project()
	check(Session.area.is_empty(), "un progetto nuovo parte senza aree")

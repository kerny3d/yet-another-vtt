extends VttTestCase
## Distances and areas on the grid (features 040, 042): which cells lie within
## a distance of a cell or of a token's footprint (a cell is 1.5 m). The
## diagonal rule is the group's: each diagonal 3 m (default), alternating
## 1.5/3, or 1.5. The ruler draws these areas (see test_ruler).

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

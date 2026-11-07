extends VttTestCase
## Automatic placement of tokens ("Place", adding an enemy, cloning one).
##
## A spot is free when the token's whole footprint lies on the map and touches
## nothing already there. The master window used to check only the top-left
## cell, and each caller only against one kind of token, so a 3x3 enemy could
## be dropped over another or across the map's edge. It also answered "no room"
## with (-1, -1), a perfectly real cell since the global grid of feature 017.

const NONE = null

func test_a_player_is_not_placed_on_another_player() -> void:
	var map := MapData.new()
	var p := PlayerData.create("A", "")
	p.positions[map.map_id] = Vector2i(0, 0)
	var taken := TokenPlacement.occupied_cells(map, [p])
	check_eq(TokenPlacement.first_free_cell(Rect2i(0, 0, 4, 4), 1, taken), Vector2i(1, 0),
		"la prima cella libera deve saltare quella occupata")

func test_an_enemy_occupies_its_whole_block() -> void:
	var map := MapData.new()
	var big := EnemyData.new()
	big.size = 2
	big.cell = Vector2i(0, 0)
	map.enemies.append(big)
	var taken := TokenPlacement.occupied_cells(map, [])
	for cell in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		check(taken.has(cell), "un nemico 2x2 deve occupare anche %s" % cell)
	check_eq(TokenPlacement.first_free_cell(Rect2i(0, 0, 4, 4), 1, taken), Vector2i(2, 0),
		"un token non deve finire dentro il blocco di un nemico grande")

func test_a_large_enemy_needs_its_whole_footprint_free() -> void:
	var map := MapData.new()
	var small := EnemyData.new()
	small.cell = Vector2i(1, 1)
	map.enemies.append(small)
	var taken := TokenPlacement.occupied_cells(map, [])
	check_eq(TokenPlacement.first_free_cell(Rect2i(0, 0, 4, 4), 2, taken), Vector2i(2, 0),
		"un blocco 2x2 non deve sovrapporsi a nessuna cella occupata, non solo all'angolo")

func test_a_large_enemy_must_fit_inside_the_map() -> void:
	check_eq(TokenPlacement.first_free_cell(Rect2i(0, 0, 4, 4), 3, {}), Vector2i(0, 0),
		"un 3x3 entra in una mappa 4x4")
	check_eq(TokenPlacement.first_free_cell(Rect2i(0, 0, 2, 2), 3, {}), NONE,
		"un 3x3 non entra in una mappa 2x2: nessun posto")
	var taken := {Vector2i(0, 0): true}
	check_eq(TokenPlacement.first_free_cell(Rect2i(0, 0, 3, 3), 3, taken), NONE,
		"se l'unico posto possibile e' occupato non deve inventarsene uno fuori mappa")

func test_negative_cells_are_real_cells() -> void:
	check_eq(TokenPlacement.first_free_cell(Rect2i(-1, -1, 1, 1), 1, {}), Vector2i(-1, -1),
		"(-1, -1) e' una cella valida con la griglia globale, non un 'nessun posto'")
	check_eq(TokenPlacement.first_free_cell(Rect2i(-12, -5, 3, 3), 1, {Vector2i(-12, -5): true}),
		Vector2i(-11, -5), "il posizionamento deve funzionare anche su mappe che iniziano a celle negative")

func test_the_token_being_placed_does_not_block_itself() -> void:
	var map := MapData.new()
	var e := EnemyData.new()
	e.size = 2
	map.enemies.append(e)
	var taken := TokenPlacement.occupied_cells(map, [], e)
	check_eq(TokenPlacement.first_free_cell(Rect2i(0, 0, 2, 2), 2, taken), Vector2i(0, 0),
		"un nemico che viene riposizionato non deve considerare occupato il proprio posto")

func test_on_the_fixture_a_free_cell_avoids_every_player() -> void:
	load_fixture()
	var view := make_view(FogLayer.RenderMode.MASTER)
	await frame()
	var map := Session.current_map()
	var bounds := view.map_cell_rect()
	check(bounds.size != Vector2i.ZERO, "la mappa del fixture deve avere un'area utile")
	var taken := TokenPlacement.occupied_cells(map, Session.players)
	var cell: Variant = TokenPlacement.first_free_cell(bounds, 1, taken)
	check(cell != null, "sulla mappa del fixture ci deve essere spazio")
	if cell != null:
		check(bounds.has_point(cell), "la cella scelta deve stare sulla mappa")
		for p in Session.players:
			check(p.positions.get(map.map_id) != cell, "la cella scelta non deve essere quella di %s" % p.player_name)

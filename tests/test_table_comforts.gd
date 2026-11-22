extends VttTestCase
## Table comforts (feature 028): the project reopens framed as it was left,
## tokens appear where the master is looking, enemies can be hidden.

# --- Placement near a target -----------------------------------------------------

func test_a_token_goes_where_the_master_looks() -> void:
	var bounds := Rect2i(0, 0, 20, 20)
	check_eq(TokenPlacement.nearest_free_cell(bounds, 1, {}, Vector2i(12, 15)), Vector2i(12, 15),
		"sulla cella al centro della vista, se libera")

func test_a_taken_target_moves_to_the_nearest_free_spot() -> void:
	var bounds := Rect2i(0, 0, 20, 20)
	var cell: Vector2i = TokenPlacement.nearest_free_cell(bounds, 1, {Vector2i(12, 15): true}, Vector2i(12, 15))
	check(cell != Vector2i(12, 15), "non sopra chi c'e' gia'")
	check(maxi(absi(cell.x - 12), absi(cell.y - 15)) == 1, "ma subito accanto (%s)" % cell)

func test_a_large_enemy_is_centred_and_fits() -> void:
	var bounds := Rect2i(0, 0, 10, 10)
	var cell: Vector2i = TokenPlacement.nearest_free_cell(bounds, 3, {}, Vector2i(9, 9))
	check_eq(cell, Vector2i(7, 7), "un 3x3 vicino al bordo resta tutto dentro la mappa")
	var centred: Vector2i = TokenPlacement.nearest_free_cell(bounds, 3, {}, Vector2i(5, 5))
	check_eq(centred, Vector2i(4, 4), "e il suo blocco e' centrato sul punto guardato")

func test_a_target_off_the_map_comes_back_onto_it() -> void:
	check_eq(TokenPlacement.nearest_free_cell(Rect2i(0, 0, 5, 5), 1, {}, Vector2i(40, -9)), Vector2i(4, 0),
		"la cella libera piu' vicina sulla mappa")

func test_no_room_is_no_answer() -> void:
	var taken := {}
	for y in 3:
		for x in 3:
			taken[Vector2i(x, y)] = true
	check_eq(TokenPlacement.nearest_free_cell(Rect2i(0, 0, 3, 3), 1, taken, Vector2i(1, 1)), null,
		"mappa piena: nessun posto")

# --- Hidden enemies --------------------------------------------------------------

func _map_with_enemy(hidden: bool) -> EnemyData:
	Session.add_map(MapData.new())
	Session.switch_master_map(0)
	Session.set_player_map(0)
	var enemy := Session.add_enemy(0, "Goblin", Color.RED)
	Session.move_enemy(enemy, Vector2i(2, 2))
	Session.set_enemy_hidden(enemy, hidden)
	return enemy

func _token_of(view: MapView, enemy: EnemyData) -> TokenNode:
	for node in view.find_children("*", "TokenNode", true, false):
		var token := node as TokenNode
		if token.is_enemy() and token.enemy == enemy and not token.is_queued_for_deletion():
			return token
	return null

func test_an_enemy_can_be_hidden_and_shown() -> void:
	var enemy := _map_with_enemy(false)
	check(not enemy.hidden, "di partenza un nemico si vede")
	Session.set_enemy_hidden(enemy, true)
	check(enemy.hidden, "si nasconde")
	check(Session.is_dirty, "ed e' una modifica del progetto")

func test_players_never_see_a_hidden_enemy() -> void:
	var enemy := _map_with_enemy(true)
	var players := make_view(FogLayer.RenderMode.PLAYER)
	await frame()
	var token := _token_of(players, enemy)
	check(token == null or not token.visible, "nemmeno senza nebbia i giocatori lo vedono")
	check(players.miniature_circles().is_empty(), "e i dadi non ci rimbalzano")
	Session.set_enemy_hidden(enemy, false)
	await frame()
	token = _token_of(players, enemy)
	check(token != null and token.visible, "mostrato, compare subito")

func test_the_master_sees_a_hidden_enemy_faded() -> void:
	var enemy := _map_with_enemy(true)
	var master := make_view(FogLayer.RenderMode.MASTER)
	await frame()
	var token := _token_of(master, enemy)
	check(token != null and token.visible, "il master lo vede")
	check(token != null and token.modulate.a < 1.0, "sbiadito")

func test_clones_and_saved_projects_keep_enemies_hidden() -> void:
	var enemy := _map_with_enemy(true)
	var clone := Session.clone_enemy(0, enemy)
	check(clone.hidden, "il clone di un nemico nascosto e' nascosto")
	var path := work_path("hidden.yavtt")
	check_eq(Session.save_project(path), "", "si salva")
	var reopened := load_detached(path)
	check(reopened.maps[0].enemies[0].hidden, "riaperto, resta nascosto")

# --- Framing -----------------------------------------------------------------------

func test_the_framing_is_saved_with_the_project() -> void:
	Session.add_map(MapData.new())
	Session.switch_master_map(0)
	Session.set_player_map(0)
	var path := work_path("framing.yavtt")
	check_eq(Session.save_project(path), "", "si salva")
	Session.set_master_view(0, 2.5, Vector2(640, 380))
	Session.set_player_zoom(1.6)
	Session.set_player_pan(Vector2(0.3, 0.7))
	check(not Session.is_dirty, "inquadrare non e' una modifica da salvare")
	check(Session.framing_moved, "ma e' ricordato")
	check_eq(Session.keep_framing(), "", "e alla chiusura finisce nel file")
	check(not Session.framing_moved, "senza chiedere nulla")
	var reopened := load_detached(path)
	check(is_equal_approx(reopened.maps[0].master_zoom, 2.5), "lo zoom del master")
	check(reopened.maps[0].master_center.is_equal_approx(Vector2(640, 380)), "e il punto guardato")
	check(is_equal_approx(reopened.player_zoom_factor, 1.6), "lo zoom dei giocatori")
	check(reopened.player_view_center.is_equal_approx(Vector2(0.3, 0.7)), "e la loro inquadratura")

func test_a_map_comes_back_framed_as_it_was_left() -> void:
	Session.add_map(MapData.new())
	Session.maps[0].master_zoom = 2.0
	Session.maps[0].master_center = Vector2(300, 200)
	Session.switch_master_map(0)
	var master := make_view(FogLayer.RenderMode.MASTER)
	await frame()
	check(is_equal_approx(master.scale.x, 2.0), "allo zoom lasciato")
	var centre := Vector2(master.get_viewport().size) * 0.5
	check(master.to_local(centre).is_equal_approx(Vector2(300, 200)), "centrata dove la si era lasciata")

func test_old_projects_have_no_framing() -> void:
	var map := MapData.new()
	check_eq(map.master_zoom, 0.0, "nessuna inquadratura: quella di sempre")
	check(not EnemyData.new().hidden, "e nemici tutti visibili")

func test_visibility_belongs_to_each_enemy() -> void:
	var first := _map_with_enemy(true)
	var clone := Session.clone_enemy(0, first)
	var other := Session.add_enemy(0, "Orco", Color.BLUE)
	check(clone.hidden and not other.hidden, "il clone nasce come l'originale, un nemico nuovo come scelto")
	Session.set_enemy_hidden(clone, false)
	check(first.hidden, "mostrare il clone non tocca l'originale")
	check(not clone.hidden, "solo il clone")
	Session.set_enemy_hidden(other, true)
	check(not clone.hidden and first.hidden, "e nascondere un terzo non tocca gli altri")

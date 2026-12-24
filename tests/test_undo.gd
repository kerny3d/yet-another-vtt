extends VttTestCase
## Undo and redo in the master window (feature 052): fog, tokens moved, added
## or removed, maps removed. One gesture of the master is one step.

func _enemy(cell := Vector2i(4, 5)) -> EnemyData:
	var enemy := Session.add_enemy(0, "Goblin", Color.RED, 1, "goblin")
	Session.move_enemy(enemy, cell)
	Session.history.clear()
	return enemy

func _tokens(view: MapView) -> int:
	var n := 0
	for child in view.get_node("TokenLayer").get_children():
		if not child.is_queued_for_deletion():
			n += 1
	return n

func test_nothing_to_undo_at_first() -> void:
	load_fixture()
	check(not Session.history.can_undo() and not Session.history.can_redo(), "appena aperto non c'e' niente")
	check(not Session.undo() and not Session.redo(), "e chiederlo non fa nulla")

func test_a_brush_stroke_is_one_step() -> void:
	load_fixture()
	var before := snapshot(Session)
	Session.history.begin("fog", "", Session.maps[0])
	for x in 5:
		Session.paint_fog(0, Vector2i(30 + x, 30), true)
	Session.paint_fog(0, Vector2i(30, 30), false)
	Session.history.end()
	var after := snapshot(Session)
	check(before != after, "precondizione")
	Session.undo()
	check_eq(snapshot(Session), before, "un solo annulla toglie tutta la pennellata")
	check(not Session.history.can_undo(), "ed era un passo solo")
	Session.redo()
	check_eq(snapshot(Session), after, "ripeti la rimette")

func test_a_fog_area_keeps_what_was_already_there() -> void:
	load_fixture()
	Session.paint_fog(0, Vector2i(31, 31), true)
	Session.history.clear()
	var before := snapshot(Session)
	Session.paint_fog_rect(0, Vector2i(30, 30), Vector2i(33, 33), true)
	Session.undo()
	check_eq(snapshot(Session), before, "la casella gia' coperta resta coperta")

func test_painting_what_is_already_so_is_not_a_step() -> void:
	load_fixture()
	Session.paint_fog(0, Vector2i(31, 31), true)
	Session.history.clear()
	Session.paint_fog(0, Vector2i(31, 31), true)
	check(not Session.history.can_undo(), "non e' cambiato niente")

func test_moves_are_undone_one_by_one() -> void:
	load_fixture()
	var enemy := _enemy()
	Session.move_enemy(enemy, Vector2i(6, 5))
	Session.move_enemy(enemy, Vector2i(6, 5))
	Session.move_enemy(enemy, Vector2i(9, 9))
	Session.undo()
	check_eq(enemy.cell, Vector2i(6, 5), "un passo indietro")
	Session.undo()
	check_eq(enemy.cell, Vector2i(4, 5), "due passi indietro")
	check(not Session.history.can_undo(), "posarlo dov'era non conta")
	Session.redo()
	Session.redo()
	check_eq(enemy.cell, Vector2i(9, 9), "e di nuovo avanti")

func test_a_first_placement_is_undone_on_the_map_too() -> void:
	load_fixture()
	var view := make_view(FogLayer.RenderMode.MASTER)
	Session.switch_master_map(0)
	await frame()
	var player := PlayerData.create("Rowan", "")
	Session.add_player(player)
	var shown := _tokens(view)
	var map_id := Session.maps[0].map_id
	Session.move_player(player, map_id, Vector2i(2, 2))
	check_eq(_tokens(view), shown + 1, "precondizione: il segnalino c'e'")
	Session.undo()
	check(not player.positions.has(map_id), "non e' piu' sulla mappa")
	check_eq(_tokens(view), shown, "e il segnalino sparisce")

func test_a_new_action_forgets_what_was_undone() -> void:
	load_fixture()
	var enemy := _enemy()
	Session.move_enemy(enemy, Vector2i(6, 5))
	Session.undo()
	Session.move_enemy(enemy, Vector2i(1, 1))
	check(not Session.history.can_redo(), "non si puo' piu' ripetere")

func test_a_removed_npc_comes_back_as_it_was() -> void:
	load_fixture()
	var view := make_view(FogLayer.RenderMode.MASTER)
	Session.switch_master_map(0)
	await frame()
	var enemy := _enemy()
	Session.add_enemy(0, "Orc", Color.GREEN)
	Session.set_enemy_dead(enemy, true)
	Session.set_enemy_hidden(enemy, true)
	Session.history.clear()
	var before := snapshot(Session)
	var shown := _tokens(view)
	Session.remove_enemy(0, enemy)
	Session.undo()
	check_eq(snapshot(Session), before, "stesso posto, stesso stato, stesso ordine")
	check_eq(_tokens(view), shown, "e di nuovo sulla mappa")
	Session.move_enemy(enemy, Vector2i(8, 8))
	check_eq(view._enemy_token(enemy).position, Vector2(850, 850), "il segnalino rimesso segue il PNG")
	Session.undo()
	Session.redo()
	Session.undo()
	Session.redo()
	check_eq(enemy.cell, Vector2i(8, 8), "la cronologia regge avanti e indietro")

func test_a_removed_pc_comes_back_as_it_was() -> void:
	load_fixture()
	var before := snapshot(Session)
	Session.remove_player(Session.players[0])
	Session.undo()
	check_eq(snapshot(Session), before, "stesso posto nell'elenco e sulle mappe")
	Session.redo()
	check_eq(Session.players.size(), before["players"].size() - 1, "ripeti lo toglie di nuovo")

func test_adding_an_npc_is_one_step() -> void:
	load_fixture()
	var before := snapshot(Session)
	Session.history.begin("add", "Goblin", Session.maps[0])
	var enemy := Session.add_enemy(0, "Goblin", Color.RED)
	Session.move_enemy(enemy, Vector2i(7, 7))
	Session.history.end()
	Session.undo()
	check_eq(snapshot(Session), before, "aggiunto e posato: un annulla solo")
	Session.redo()
	check_eq(enemy.cell, Vector2i(7, 7), "ripeti lo rimette dov'era")
	check(Session.maps[0].enemies.has(enemy), "sulla mappa")

func test_a_removed_map_comes_back_whole() -> void:
	for removed in 3:
		load_fixture()
		var views := [make_view(FogLayer.RenderMode.MASTER), make_view(FogLayer.RenderMode.PLAYER)]
		Session.switch_master_map(1)
		Session.set_player_map(1)
		Session.set_player_zoom(2.0)
		Session.set_player_pan(Vector2(0.3, 0.6))
		_enemy()
		var before := snapshot(Session)
		var shown := Session.maps[1]
		Session.remove_map(removed)
		Session.undo()
		await frame()
		check_eq(snapshot(Session), before, "mappa %d: nebbia, segnalini, posizioni e indici" % removed)
		check(Session.maps[Session.player_map_index] == shown, "i giocatori vedono la mappa di prima")
		check_eq(Session.player_zoom_factor, 2.0, "con la stessa inquadratura")
		check_eq(Session.master_map_index, removed, "il master vede quella tornata")
		check(views[0]._current_map() == Session.maps[removed], "la vista del master segue")
		check(views[1]._current_map() == shown, "e quella dei giocatori")
		Session.redo()
		check_eq(Session.maps.size(), before["maps"].size() - 1, "ripeti la toglie di nuovo")
		Session.undo()
		check_eq(snapshot(Session), before, "e annulla la rimette")
		Session.new_project()

func test_the_only_map_comes_back() -> void:
	Session.add_map(MapData.new())
	Session.set_player_map(0)
	Session.remove_map(0)
	Session.undo()
	check_eq([Session.maps.size(), Session.master_map_index, Session.player_map_index], [1, 0, 0], "tutto com'era")

func test_a_returning_map_does_not_take_over_the_players_screen() -> void:
	load_fixture()
	Session.set_player_map(0)
	Session.remove_map(0)
	Session.set_player_map(1)
	var chosen := Session.maps[1]
	Session.undo()
	check(Session.maps[Session.player_map_index] == chosen, "resta quella scelta dal master nel frattempo")

func test_the_master_is_taken_to_the_map_that_changed() -> void:
	load_fixture()
	Session.switch_master_map(0)
	Session.paint_fog(0, Vector2i(31, 31), true)
	Session.switch_master_map(1)
	Session.set_player_map(1)
	Session.undo()
	check_eq(Session.master_map_index, 0, "si vede che cosa e' stato annullato")
	check_eq(Session.player_map_index, 1, "lo schermo dei giocatori non cambia")

func test_undoing_is_a_change_to_save() -> void:
	load_fixture()
	var enemy := _enemy()
	Session.move_enemy(enemy, Vector2i(6, 5))
	check_eq(Session.save_project(work_path("undo.yavtt")), "", "salvato")
	check(Session.history.can_undo(), "salvare non dimentica")
	Session.undo()
	check(Session.is_dirty, "annullare e' una modifica")

func test_another_project_starts_with_no_history() -> void:
	load_fixture()
	Session.move_enemy(_enemy(), Vector2i(6, 5))
	load_fixture()
	check(not Session.history.can_undo(), "la cronologia e' del progetto")

func test_history_is_limited() -> void:
	load_fixture()
	var enemy := _enemy(Vector2i.ZERO)
	for i in EditHistory.LIMIT + 10:
		Session.move_enemy(enemy, Vector2i(i + 1, 0))
	var steps := 0
	while Session.undo():
		steps += 1
	check_eq(steps, EditHistory.LIMIT, "si tengono gli ultimi passi")
	check_eq(enemy.cell, Vector2i(10, 0), "i piu' vecchi restano fatti")

func test_a_stroke_left_open_does_not_swallow_the_next_one() -> void:
	load_fixture()
	var enemy := _enemy()
	Session.history.begin("fog", "", Session.maps[0])
	Session.paint_fog(0, Vector2i(31, 31), true)
	Session.history.begin("fog", "", Session.maps[0])
	Session.paint_fog(0, Vector2i(32, 31), true)
	Session.undo()
	check(Session.is_fog_hidden(0, Vector2i(31, 31)), "la prima pennellata resta")
	check(not Session.is_fog_hidden(0, Vector2i(32, 31)), "la seconda e' annullata")
	Session.move_enemy(enemy, Vector2i(6, 5))
	Session.undo()
	check(Session.is_fog_hidden(0, Vector2i(31, 31)), "lo spostamento e' un passo suo")

func test_the_master_view_paints_one_step_per_stroke() -> void:
	load_fixture()
	var view := make_view(FogLayer.RenderMode.MASTER)
	Session.switch_master_map(0)
	await frame()
	Session.history.clear()
	view.active_fog_tool = MapView.FogTool.PAINT_SINGLE
	var before := snapshot(Session)
	view._handle_left_press(view.to_global(Vector2(3050, 3050)), false)
	view._handle_left_drag(view.to_global(Vector2(3150, 3050)))
	view._handle_left_drag(view.to_global(Vector2(3250, 3050)))
	view._handle_left_release()
	check(before != snapshot(Session), "precondizione: ha dipinto")
	Session.undo()
	check_eq(snapshot(Session), before, "una pennellata, un annulla")

func test_steps_say_what_they_are() -> void:
	load_fixture()
	var enemy := _enemy()
	Session.move_enemy(enemy, Vector2i(6, 5))
	check_eq(Session.history.undo_label(), "moving %s" % enemy.name, "che cosa si annulla")
	Session.undo()
	check_eq(Session.history.undo_label(), "", "niente da annullare")
	check_eq(Session.history.redo_label(), "moving %s" % enemy.name, "che cosa si ripete")

func test_dead_and_hidden_are_undone() -> void:
	load_fixture()
	var view := make_view(FogLayer.RenderMode.PLAYER)
	Session.set_player_map(0)
	await frame()
	var enemy := _enemy()
	Session.set_enemy_dead(enemy, true)
	Session.set_enemy_dead(enemy, true)
	Session.set_enemy_hidden(enemy, true)
	check_eq(Session.history.undo_label(), "%s hidden" % enemy.name, "che cosa si annulla")
	Session.undo()
	check_eq([enemy.is_dead, enemy.hidden], [true, false], "di nuovo visibile, ancora morto")
	check(view._enemy_token(enemy).visible, "anche sullo schermo dei giocatori")
	check_eq(Session.history.undo_label(), "%s dead" % enemy.name, "poi la morte")
	Session.undo()
	check(not enemy.is_dead, "di nuovo vivo")
	check(not Session.history.can_undo(), "segnarlo morto due volte e' un passo solo")
	Session.redo()
	Session.redo()
	check_eq([enemy.is_dead, enemy.hidden], [true, true], "e ripeti rimette entrambi")

func test_an_npc_added_hidden_stays_hidden_when_redone() -> void:
	load_fixture()
	Session.history.begin("add", "Spy", Session.maps[0])
	var enemy := Session.add_enemy(0, "Spy", Color.RED)
	Session.set_enemy_hidden(enemy, true)
	Session.history.end()
	Session.undo()
	check(not Session.maps[0].enemies.has(enemy), "un annulla solo")
	Session.redo()
	check(enemy.hidden, "torna nascosto")

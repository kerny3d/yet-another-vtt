extends VttTestCase
## Removing a map while views are showing others (bug C1).
##
## Session identifies maps by their index in an array, and so do the views. A
## removal shifts every index after it; unless the views hear about it they keep
## pointing at the old slot - and from then on fog painted by the master lands
## nowhere and the players' screen stops following. These tests drive real
## MapView instances, built the way the master and player windows build them.

func _make_views() -> Array[MapView]:
	var master := make_view(FogLayer.RenderMode.MASTER)
	var player := make_view(FogLayer.RenderMode.PLAYER)
	return [master, player]

static func _fog_index(view: MapView) -> int:
	return view.get_node("FogLayer")._current_map_index

func test_c1_removing_an_earlier_map_keeps_every_view_on_its_map() -> void:
	load_fixture()
	var views := _make_views()
	Session.switch_master_map(2)
	Session.set_player_map(2)
	await frame()
	var shown := Session.maps[2]
	Session.remove_map(0)
	await frame()
	check(Session.current_map() == shown, "precondizione: Session deve ancora puntare alla stessa mappa")
	for view in views:
		var who := "master" if view.fog_render_mode == FogLayer.RenderMode.MASTER else "giocatori"
		check(view._current_map() == shown,
			"la vista %s deve mostrare ancora '%s'" % [who, shown.name])
		check_eq(_fog_index(view), Session.maps.find(shown),
			"il livello fog della vista %s deve seguire la propria mappa" % who)

func test_c1_fog_painted_after_a_removal_reaches_the_map() -> void:
	load_fixture()
	var views := _make_views()
	var master: MapView = views[0]
	Session.switch_master_map(2)
	Session.set_player_map(2)
	await frame()
	var shown := Session.maps[2]
	Session.remove_map(0)
	await frame()
	# This is exactly how the master view paints: through its own index.
	var cell := Vector2i(3, 2)
	Session.paint_fog(master._current_map_index, cell, true)
	check(shown.fog.is_hidden(cell), "la fog dipinta dal master deve finire sulla mappa che sta guardando")

func test_c1_removing_the_open_map_moves_the_views_on() -> void:
	load_fixture()
	var views := _make_views()
	Session.switch_master_map(1)
	Session.set_player_map(1)
	await frame()
	var removed := Session.maps[1]
	var drawn_before: Array = views.map(func(v): return v.get_node("MapSprite").texture)
	Session.remove_map(1)
	await frame()
	for i in views.size():
		var view: MapView = views[i]
		var who := "master" if view.fog_render_mode == FogLayer.RenderMode.MASTER else "giocatori"
		check(view._current_map() != removed, "la vista %s non deve mostrare la mappa rimossa" % who)
		# The index can land on the next map by coincidence; what is actually
		# drawn cannot - it is either reloaded or still the removed map's image.
		check(view.get_node("MapSprite").texture != drawn_before[i],
			"la vista %s sta ancora disegnando l'immagine della mappa rimossa" % who)
	check(views[0]._current_map() == Session.current_map(),
		"la vista master deve mostrare la mappa che Session considera corrente")
	check(views[1]._current_map() == Session.maps[Session.player_map_index],
		"la vista giocatori deve mostrare la mappa dei giocatori")

func test_c1_removing_every_map_empties_the_views() -> void:
	load_fixture()
	var views := _make_views()
	await frame()
	while not Session.maps.is_empty():
		Session.remove_map(0)
	await frame()
	for view in views:
		check(view._current_map() == null, "senza mappe nessuna vista deve mostrarne una")
		check(view.get_node("MapSprite").texture == null, "senza mappe l'immagine deve sparire")

# --- Minor: a removed map leaves no positions behind ------------------------

func test_removing_a_map_drops_player_positions_on_it() -> void:
	load_fixture()
	var removed_id := Session.maps[0].map_id
	var someone_was_there := Session.players.any(func(p): return p.positions.has(removed_id))
	check(someone_was_there, "precondizione: nel fixture qualcuno deve essere sulla prima mappa")
	Session.remove_map(0)
	for p in Session.players:
		check(not p.positions.has(removed_id),
			"%s non deve conservare una posizione su una mappa che non esiste piu'" % p.player_name)

# --- A view that has left the tree -------------------------------------------

func test_a_view_outside_the_tree_ignores_screen_changes() -> void:
	# On quit the player window is torn down while screen notifications are
	# still arriving; its MapView has no viewport any more and must not touch it.
	load_fixture()
	var player := make_view(FogLayer.RenderMode.PLAYER)
	Session.set_player_map(0)
	await frame()
	host.remove_child(player)
	Session.set_player_screen_metrics(42.0, true)
	Session.set_player_pan(Vector2(0.3, 0.6))
	Session.set_player_zoom(1.5)
	check(true, "nessun errore a runtime deve essere stato sollevato (lo verifica il runner)")

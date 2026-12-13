extends VttTestCase
## A double click pings (feature 035, was a single click in 032): with no fog
## tool chosen, a left double click on the master's map - without dragging -
## points the spot out to the players, on a token too. A single click does not.

var _pings: Array = []

func _master_view() -> MapView:
	var path := work_path("ping_map.png")
	Image.create(1000, 800, false, Image.FORMAT_RGB8).save_png(path)
	var map := MapData.new()
	map.image_path = path
	map.map_scale = 1.0
	Session.add_map(map)
	Session.switch_master_map(0)
	Session.set_player_map(0)
	_pings.clear()
	Session.ping_placed.connect(func(index: int, at: Vector2) -> void: _pings.append([index, at]))
	var view := make_view(FogLayer.RenderMode.MASTER)
	await frame()
	return view

func _click(view: MapView, from: Vector2, to := Vector2.INF, double := true) -> void:
	if double:
		view._handle_left_press(view.to_global(from))
		view._handle_left_release()
	view._handle_left_press(view.to_global(from), double)
	if to != Vector2.INF:
		view._handle_left_drag(view.to_global(to))
	view._handle_left_release()

func test_a_single_click_does_not_ping() -> void:
	var view := await _master_view()
	_click(view, Vector2(500, 400), Vector2.INF, false)
	check(_pings.is_empty(), "un clic singolo non fa il ping")

func test_a_double_click_on_the_map_pings() -> void:
	var view := await _master_view()
	_click(view, Vector2(500, 400))
	check_eq(_pings.size(), 1, "un doppio clic e' un ping")
	if _pings.size() == 1:
		check(Vector2(_pings[0][1]).is_equal_approx(Vector2(0.5, 0.5)), "nel punto cliccato (%s)" % _pings[0][1])

func test_a_tiny_wobble_is_still_a_click() -> void:
	var view := await _master_view()
	_click(view, Vector2(500, 400), Vector2(503, 402))
	check_eq(_pings.size(), 1, "la mano che trema un poco fa comunque il ping")

func test_a_drag_does_not_ping() -> void:
	var view := await _master_view()
	_click(view, Vector2(500, 400), Vector2(560, 440))
	check(_pings.is_empty(), "trascinare non e' un clic")

func test_a_double_click_on_a_token_pings_and_leaves_it_there() -> void:
	var view := await _master_view()
	var goblin := Session.add_enemy(0, "Goblin", Color.RED)
	Session.move_enemy(goblin, Vector2i(3, 3))
	await frame()
	_click(view, Vector2(352, 348))
	check_eq(_pings.size(), 1, "il doppio clic sul goblin lo indica ai giocatori")
	check_eq(goblin.cell, Vector2i(3, 3), "e il goblin resta dov'era")
	check(view._enemy_token(goblin).position.is_equal_approx(Vector2(350, 350)), "anche a vederlo")

func test_a_fog_tool_owns_the_click() -> void:
	var view := await _master_view()
	view.active_fog_tool = MapView.FogTool.PAINT_SINGLE
	_click(view, Vector2(500, 400))
	check(_pings.is_empty(), "con la nebbia scelta, il clic dipinge")
	check(Session.is_fog_hidden(0, Vector2i(5, 4)), "e infatti dipinge")

extends VttTestCase
## A plain click pings (feature 032): with no fog tool chosen, a left click on
## an empty spot of the master's map - pressed and released without dragging -
## points it out to the players. Dragging, and clicking a token, do not.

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

func _click(view: MapView, from: Vector2, to := Vector2.INF) -> void:
	view._handle_left_press(view.to_global(from))
	if to != Vector2.INF:
		view._handle_left_drag(view.to_global(to))
	view._handle_left_release()

func test_a_click_on_the_map_pings() -> void:
	var view := await _master_view()
	_click(view, Vector2(500, 400))
	check_eq(_pings.size(), 1, "un clic e' un ping")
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

func test_clicking_a_token_does_not_ping() -> void:
	var view := await _master_view()
	var goblin := Session.add_enemy(0, "Goblin", Color.RED)
	Session.move_enemy(goblin, Vector2i(3, 3))
	await frame()
	_click(view, Vector2(350, 350))
	check(_pings.is_empty(), "un clic su un token serve a prenderlo, non al ping")
	check_eq(goblin.cell, Vector2i(3, 3), "e il token resta dov'era")

func test_a_fog_tool_owns_the_click() -> void:
	var view := await _master_view()
	view.active_fog_tool = MapView.FogTool.PAINT_SINGLE
	_click(view, Vector2(500, 400))
	check(_pings.is_empty(), "con la nebbia scelta, il clic dipinge")
	check(Session.is_fog_hidden(0, Vector2i(5, 4)), "e infatti dipinge")

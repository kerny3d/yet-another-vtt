extends VttTestCase
## Placing by click (feature 037): the master presses a row's Place icon, then
## clicks the map; the token lands on the cell clicked - an N x N one centred
## on it, kept inside the map. Esc or the right button give up.

var _placed: Array = []
var _finished: Array = []

func _view() -> MapView:
	var path := work_path("place_map.png")
	Image.create(1000, 800, false, Image.FORMAT_RGB8).save_png(path)
	var map := MapData.new()
	map.image_path = path
	map.map_scale = 1.0
	Session.add_map(map)
	Session.switch_master_map(0)
	_placed.clear()
	_finished.clear()
	var view := make_view(FogLayer.RenderMode.MASTER)
	view.placement_finished.connect(func(done: bool) -> void: _finished.append(done))
	await frame()
	return view

func _press(view: MapView, at: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.pressed = true
	ev.position = view.get_global_transform_with_canvas() * at
	ev.global_position = ev.position
	view._unhandled_input(ev)
	ev = ev.duplicate()
	ev.pressed = false
	view._unhandled_input(ev)

func _accept(cell: Vector2i) -> bool:
	_placed.append(cell)
	return true

func test_a_click_places_on_the_cell_clicked() -> void:
	var view := await _view()
	view.begin_placement(1, _accept)
	check(view.is_placing(), "la vista aspetta il clic")
	_press(view, Vector2(450, 250))
	check_eq(_placed, [Vector2i(4, 2)], "sulla cella cliccata")
	check(not view.is_placing(), "e poi smette di aspettare")
	check_eq(_finished, [true], "dice che ha piazzato")

func test_a_large_token_is_centred_on_the_click() -> void:
	var view := await _view()
	view.begin_placement(2, _accept)
	_press(view, Vector2(410, 390))
	check_eq(_placed, [Vector2i(3, 3)], "un 2x2 ha il centro vicino al clic")
	view.begin_placement(3, _accept)
	_press(view, Vector2(450, 450))
	check_eq(_placed[1], Vector2i(3, 3), "un 3x3 ha il centro sulla cella cliccata")

func test_a_token_stays_inside_the_map() -> void:
	var view := await _view()
	view.begin_placement(3, _accept)
	_press(view, Vector2(990, 790))
	check_eq(_placed, [Vector2i(7, 5)], "un 3x3 cliccato nell'angolo resta dentro la mappa")

func test_a_refused_cell_keeps_waiting() -> void:
	var view := await _view()
	view.begin_placement(1, func(_cell: Vector2i) -> bool: return false)
	_press(view, Vector2(150, 150))
	check(view.is_placing(), "una cella rifiutata non chiude il piazzamento")
	_press(view, Vector2(150, 150), MOUSE_BUTTON_RIGHT)
	check(not view.is_placing(), "il tasto destro rinuncia")
	check_eq(_finished, [false], "e dice che non ha piazzato")

func test_while_placing_a_click_neither_paints_nor_pings() -> void:
	var view := await _view()
	var pings := []
	Session.ping_placed.connect(func(_i: int, at: Vector2) -> void: pings.append(at))
	view.active_fog_tool = MapView.FogTool.PAINT_SINGLE
	view.begin_placement(1, _accept)
	_press(view, Vector2(250, 250))
	check(not Session.is_fog_hidden(0, Vector2i(2, 2)), "il clic non dipinge la nebbia")
	check(pings.is_empty(), "ne' fa il ping")
	view.cancel_placement()
	check_eq(_finished, [true], "annullare dopo aver piazzato non dice nulla due volte")

func test_an_npc_is_renamed() -> void:
	await _view()
	var a := Session.add_enemy(0, "Goblin", Color.RED)
	var b := Session.add_enemy(0, "Goblin", Color.RED)
	Session.is_dirty = false
	Session.rename_enemy(b, "  Gruk the chief ")
	check_eq(b.name, "Gruk the chief", "nome nuovo, senza spazi ai lati")
	check(Session.is_dirty, "il progetto e' da salvare")
	Session.rename_enemy(b, "Goblin")
	check_eq(b.name, "Goblin 2", "un nome gia' preso viene numerato")
	Session.rename_enemy(a, "   ")
	check_eq(a.name, "Goblin", "un nome vuoto e' ignorato")

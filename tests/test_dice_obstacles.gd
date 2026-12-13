extends VttTestCase
## Dice bounce off the miniatures (feature 024): each visible token stands in
## the tray as a cylinder, and no die may cross one - not by going round, nor
## by going over. Cylinders 4 cm tall were jumped by dice thrown in an arc.

const SPEED_UP := 12
var _saved := {}

func before_each() -> void:
	super.before_each()
	_saved = {"ticks": Engine.physics_ticks_per_second, "steps": Engine.max_physics_steps_per_frame, "scale": Engine.time_scale}
	Engine.physics_ticks_per_second = 60 * SPEED_UP
	Engine.max_physics_steps_per_frame = 8 * SPEED_UP
	Engine.time_scale = SPEED_UP

func after_each() -> void:
	Engine.physics_ticks_per_second = _saved["ticks"]
	Engine.max_physics_steps_per_frame = _saved["steps"]
	Engine.time_scale = _saved["scale"]
	await super.after_each()

## Watches every die on every physics frame until the throw settles; returns
## how many times one was found inside a cylinder's footprint.
func _crossings(tray: DiceTray, centres_cm: Array, radius_cm: float) -> int:
	var count := 0
	while tray.is_rolling():
		await host.get_tree().physics_frame
		for die in tray._dice:
			for c in centres_cm:
				if Vector2(die.position.x - c.x, die.position.z - c.y).length() < radius_cm:
					count += 1
	return count

func test_dice_neither_cross_nor_jump_the_miniatures() -> void:
	var tray := DiceTray.new()
	tray.size = Vector2(1000, 800)
	tray.px_per_cm = 20.0
	host.add_child(tray)
	tray.rng.seed = 24
	await frame()
	# A ring of miniatures in the middle, where the dice are aimed, and one on
	# every edge, where they start.
	var circles := []
	var centres := []
	var radius_px := 30.0
	for p in [Vector2(500, 400), Vector2(380, 330), Vector2(620, 470), Vector2(380, 470), Vector2(620, 330),
			Vector2(500, 40), Vector2(500, 760), Vector2(40, 400), Vector2(960, 400)]:
		circles.append({"center": p, "radius": radius_px})
		centres.append((p - tray.size * 0.5) / tray.px_per_cm)
	tray.set_obstacles(circles)
	var kinds := PackedStringArray(["d6", "d20", "d4", "d8", "d10", "d12", "d6", "d20"])
	var crossings := 0
	for t in 12:
		tray.throw(kinds)
		crossings += await _crossings(tray, centres, radius_px / tray.px_per_cm)
	check_eq(crossings, 0, "un dado e' passato sopra o dentro una miniatura")
	tray.queue_free()

# --- Which tokens are obstacles -------------------------------------------------

func _map_on_both_views() -> void:
	var path := work_path("dice_map.png")
	Image.create(1400, 1000, false, Image.FORMAT_RGB8).save_png(path)
	var map := MapData.new()
	map.image_path = path
	map.map_scale = 1.0
	Session.add_map(map)
	Session.switch_master_map(0)
	Session.set_player_map(0)

func test_dice_bounce_off_enemies_too() -> void:
	_map_on_both_views()
	var player := PlayerData.create("Aria", "")
	Session.add_player(player)
	Session.move_player(player, Session.maps[0].map_id, Vector2i(2, 2))
	var goblin := Session.add_enemy(0, "Goblin", Color.RED)
	Session.move_enemy(goblin, Vector2i(6, 4))
	var ogre := Session.add_enemy(0, "Ogre", Color.GREEN, 2)
	Session.move_enemy(ogre, Vector2i(9, 5))
	var view := make_view(FogLayer.RenderMode.PLAYER)
	await frame()
	var circles := view.miniature_circles()
	check_eq(circles.size(), 3, "il giocatore e i due nemici sono ostacoli")
	var radii: Array = circles.map(func(c): return snappedf(float(c["radius"]), 0.01))
	radii.sort()
	check(radii[2] > radii[0] * 1.9, "un nemico 2x2 e' un ostacolo largo il doppio (%s)" % [radii])

func test_dice_ignore_what_the_players_cannot_see() -> void:
	_map_on_both_views()
	var hidden := Session.add_enemy(0, "Spy", Color.BLACK)
	Session.move_enemy(hidden, Vector2i(3, 3))
	Session.set_enemy_hidden(hidden, true)
	var fogged := Session.add_enemy(0, "Lurker", Color.BLACK)
	Session.move_enemy(fogged, Vector2i(8, 8))
	Session.paint_fog(0, Vector2i(8, 8), true)
	var view := make_view(FogLayer.RenderMode.PLAYER)
	await frame()
	check(view.miniature_circles().is_empty(), "un nemico nascosto o sotto la nebbia non ferma i dadi")

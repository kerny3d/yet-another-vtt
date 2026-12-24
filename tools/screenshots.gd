extends Node
## Takes the README's pictures of the features into docs/screenshots/: the real
## app, staged by hand on a village made by Map Forge's own generator, so
## everything in them is ours. English interface, invented names.
##
##   godot --path . res://tools/screenshots.tscn [-- shot ...]
##
## It needs a window, and a user folder of its own (set APPDATA to an empty
## folder first; XDG_DATA_HOME on Linux): it refuses to run on real preferences.

const OUT := "res://docs/screenshots/"
const CELLS := Vector2i(36, 28)
## One size for the two halves of the hidden-enemies pair.
const PAIR := Vector2i(1060, 700)

var _master: Control
var _well := Vector2i.ZERO

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	if SessionPrefs.last_project() != "":
		push_error("This is a real user folder: point APPDATA at an empty one.")
		get_tree().quit(1)
		return
	LocaleStore.save("en")
	var town := await _town_map()
	get_window().size = Vector2i(1600, 1000)
	_master = load("res://scenes/master/master_window.tscn").instantiate()
	get_tree().root.add_child(_master)
	await _frames(4)
	get_window().size = Vector2i(1600, 1000)
	_master._player_window.mode = Window.MODE_WINDOWED
	_master._player_window.size = Vector2i(1280, 720)
	_stage(town)
	await _frames(10)
	var only := OS.get_cmdline_user_args()
	for shot in ["hidden", "dice", "forge"]:
		if only.is_empty() or only.has(shot):
			await call("_shoot_" + shot)
	get_tree().quit()

# --- The scene -------------------------------------------------------------------

func _town_map() -> MapData:
	var forge := await _forge({"kind": "village", "density": 0.75, "walls": false, "seed": 5}, CELLS)
	for feature in forge.elements():
		if feature.key == "well":
			_well = Vector2i((feature.anchors[0] / ForgeBuilding.CELL).floor())
	forge.set_terrain("campfire")
	forge.place(Vector2(_well + Vector2i(-3, 3)) * ForgeBuilding.CELL + Vector2(25, 25))
	await _frames(4)
	var image := await forge.render_image()
	var path := ForgeMaps.new_image_path("screenshots")
	image.save_png(path)
	var map := ForgeMaps.make_map(forge.document(), path, "Village", image.get_width())
	forge.queue_free()
	return map

func _forge(options: Dictionary, cells: Vector2i) -> MapForge:
	var forge := preload("res://scenes/forge/map_forge.tscn").instantiate() as MapForge
	get_tree().root.add_child(forge)
	forge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _frames(2)
	var doc := ForgeDocument.new()
	doc.size_cells = cells
	forge.open_document(doc)
	forge.generate_town(options)
	return forge

func _stage(map: MapData) -> void:
	Session.new_project()
	Session.add_map(map)
	Session.switch_master_map(0)
	Session.set_player_map(0)
	Session.set_time_of_day(0, "dusk")
	var party := [["Aria", "wizard", Vector2i(-2, 2)], ["Bram", "fighter", Vector2i(2, 2)], ["Cora", "archer", Vector2i(0, 2)]]
	for who in party:
		var player := PlayerData.create(who[0], "")
		player.icon = who[1]
		Session.add_player(player)
		Session.move_player(player, map.map_id, _well + who[2])
	for spec in [
			["Merchant", "merchant", "ally", Vector2i(3, 1), false],
			["Wolf", "wolf", "hostile", Vector2i(-2, -1), false],
			["Goblin", "goblin", "hostile", Vector2i(1, -1), false],
			["Goblin 2", "goblin", "hostile", Vector2i(4, 2), true],
			["Bandit", "bandit", "hostile", Vector2i(-4, 1), true],
			["Orc", "orc", "hostile", Vector2i(3, -1), true]]:
		var enemy: EnemyData = Session.add_enemy(0, spec[0], Color(0.75, 0.2, 0.18) if spec[2] == "hostile" else Color(0.25, 0.5, 0.75),
			1, spec[1], spec[2])
		Session.move_enemy(enemy, _well + spec[3])
		Session.set_enemy_hidden(enemy, spec[4])
	Session.set_player_pan((Vector2(_well) + Vector2(0.5, 1.0)) / Vector2(CELLS))

# --- The pictures ------------------------------------------------------------------

## The same spot as the master sees it and as the players do.
func _shoot_hidden() -> void:
	_tab("NPCs")
	var theirs: MapView = _master._player_window_map_view()
	var ours: MapView = _master._master_map_view
	Session.set_master_view(0, theirs.scale.x, (Vector2(_well) + Vector2(0.5, 1.0)) * MapData.GRID_CELL_UNIT)
	ours._restore_master_view(Session.maps[0])
	await _frames(6)
	_save(_middle(ours.get_viewport().get_texture().get_image(), PAIR), "hidden-master")
	_save(_middle(theirs.get_viewport().get_texture().get_image(), PAIR), "hidden-players")

## A roll in the open on the players' screen, then a secret one the master keeps.
func _shoot_dice() -> void:
	_tab("Dice")
	var panel: DicePanel = _master._right_panel_tabs.get_current_tab_control()
	for roll in [["2d6 + 3", false], ["1d20 + 5", true], ["1d20 + 2d8 + 3d6 + 1d4", false]]:
		var before := panel._history.get_child_count()
		panel._expression.text = roll[0]
		panel._secret_check.button_pressed = roll[1]
		panel._roll()
		while panel._history.get_child_count() == before:
			await get_tree().process_frame
	await _frames(6)
	_save(_master._player_window.get_texture().get_image(), "dice-players")
	_save(get_window().get_texture().get_image(), "dice-master")

## The editor with a walled city just generated.
func _shoot_forge() -> void:
	_master.visible = false
	var forge := await _forge({"kind": "city", "density": 0.85, "walls": true, "seed": 5}, Vector2i(28, 20))
	forge.set_terrain("tiles")
	await _frames(8)
	_save(get_window().get_texture().get_image(), "map-forge")
	forge.queue_free()
	forge = await _forge({"kind": "city", "density": 0.85, "walls": true, "seed": 5}, Vector2i(44, 34))
	await _frames(6)
	var image := await forge.render_image()
	image.resize(1400, roundi(1400.0 * image.get_height() / image.get_width()), Image.INTERPOLATE_LANCZOS)
	_save(image, "map-forge-city")
	forge.queue_free()

# --- Helpers -----------------------------------------------------------------------

func _tab(title: String) -> void:
	var tabs: TabContainer = _master._right_panel_tabs
	for i in tabs.get_tab_count():
		if tabs.get_tab_title(i) == title or tabs.get_tab_control(i).name == title:
			tabs.current_tab = i

func _middle(image: Image, size: Vector2i) -> Image:
	size = size.min(image.get_size())
	return image.get_region(Rect2i((image.get_size() - size) / 2, size))

func _save(image: Image, shot: String) -> void:
	image.convert(Image.FORMAT_RGB8)
	image.save_jpg(ProjectSettings.globalize_path(OUT + shot + ".jpg"), 0.88)
	print("shot ", shot, " ", image.get_size())

func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw

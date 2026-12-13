extends VttTestCase
## Non-player characters (feature 033): every token on a map has an attitude -
## hostile, neutral or ally. A PNG is a token that is not hostile: it keeps
## everything an enemy has (sizes, hidden, fog, clone, dice) and differs in how
## it reads on the map, and in that the players are told its name.

func _map() -> void:
	var path := work_path("npc_map.png")
	Image.create(1000, 800, false, Image.FORMAT_RGB8).save_png(path)
	var map := MapData.new()
	map.image_path = path
	map.map_scale = 1.0
	Session.add_map(map)
	Session.switch_master_map(0)
	Session.set_player_map(0)

func test_attitudes_are_three_and_hostile_is_the_default() -> void:
	check_eq(Attitude.NAMES, ["hostile", "neutral", "ally"], "tre atteggiamenti")
	check_eq(EnemyData.new().attitude, "hostile", "un nemico nasce ostile")
	check(Attitude.is_valid("ally") and not Attitude.is_valid("friendly"), "solo i nomi noti")
	check_eq(Attitude.next("hostile"), "neutral", "il clic passa da ostile a neutrale")
	check_eq(Attitude.next("ally"), "hostile", "e da alleato torna ostile")

func test_a_character_is_added_with_its_attitude() -> void:
	_map()
	var innkeeper := Session.add_enemy(0, "Innkeeper", Color.BROWN, 1, "innkeeper", "neutral")
	check_eq(innkeeper.attitude, "neutral", "l'oste nasce neutrale")
	check_eq(Session.add_enemy(0, "Goblin", Color.RED).attitude, "hostile", "senza dirlo, ostile")

func test_the_attitude_changes_and_marks_the_project() -> void:
	_map()
	var guard := Session.add_enemy(0, "Guard", Color.GRAY, 1, "guard", "neutral")
	Session.is_dirty = false
	var updates := []
	Session.enemy_updated.connect(func(e: EnemyData) -> void: updates.append(e))
	Session.set_enemy_attitude(guard, "hostile")
	check_eq(guard.attitude, "hostile", "la guardia tradisce")
	check(Session.is_dirty, "il progetto e' da salvare")
	check_eq(updates.size(), 1, "le viste ridisegnano la pedina")
	Session.set_enemy_attitude(guard, "nonsense")
	check_eq(guard.attitude, "hostile", "un nome sconosciuto e' ignorato")

func test_a_clone_keeps_the_attitude() -> void:
	_map()
	var villager := Session.add_enemy(0, "Villager", Color.WHEAT, 1, "farmer", "ally")
	check_eq(Session.clone_enemy(0, villager).attitude, "ally", "il clone di un alleato e' alleato")

func test_the_attitude_is_saved_and_old_files_open_hostile() -> void:
	_map()
	Session.add_enemy(0, "Priest", Color.WHITE, 1, "priest", "ally")
	Session.add_enemy(0, "Orc", Color.GREEN, 1, "orc")
	var path := work_path("npc.yavtt")
	check_eq(ProjectFile.save(path, Session), "", "salvato")
	var reopened := load_detached(path)
	var enemies: Array = reopened.maps[0].enemies
	check_eq(enemies[0].attitude, "ally", "il sacerdote resta alleato")
	check_eq(enemies[1].attitude, "hostile", "l'orco resta ostile")
	# The shared fixture predates attitudes: its enemies come back hostile.
	for e in load_detached(fixture_copy()).maps[0].enemies:
		check_eq(e.attitude, "hostile", "%s, da un file vecchio, e' ostile" % e.name)

func test_the_players_read_the_names_of_who_is_not_hostile() -> void:
	_map()
	var goblin := Session.add_enemy(0, "Goblin", Color.RED)
	Session.move_enemy(goblin, Vector2i(1, 1))
	var smith := Session.add_enemy(0, "Bruna the smith", Color.ORANGE, 1, "blacksmith", "neutral")
	Session.move_enemy(smith, Vector2i(4, 4))
	var view := make_view(FogLayer.RenderMode.PLAYER)
	await frame()
	check(not view._enemy_token(goblin)._label.visible, "il nome del goblin resta segreto")
	check(view._enemy_token(smith)._label.visible, "la fabbra si presenta")
	Session.set_enemy_attitude(smith, "hostile")
	check(not view._enemy_token(smith)._label.visible, "se diventa ostile, il nome sparisce")

func test_each_attitude_has_its_own_edge() -> void:
	var colours := {}
	for a in Attitude.NAMES:
		colours[Attitude.edge_color(a)] = a
	check_eq(colours.size(), 3, "tre bordi di colore diverso")
	check(not Attitude.rounded("hostile") and Attitude.rounded("neutral") and Attitude.rounded("ally"),
		"solo gli ostili hanno gli angoli vivi: si distinguono anche senza colori")

func test_the_library_has_characters_for_the_npcs() -> void:
	var ids := TokenLibrary.ids("npc")
	check(ids.size() >= 16, "almeno 16 icone per i PNG (%d)" % ids.size())
	for id in ["merchant", "guard", "innkeeper", "priest", "noble", "farmer"]:
		check(ids.has(id), "c'e' l'icona %s" % id)
		check(TokenLibrary.texture(id) != null, "e il suo disegno")

func test_the_colour_changes_at_any_time() -> void:
	_map()
	var smith := Session.add_enemy(0, "Smith", Color.ORANGE, 1, "blacksmith", "neutral")
	Session.move_enemy(smith, Vector2i(2, 2))
	var view := make_view(FogLayer.RenderMode.PLAYER)
	await frame()
	Session.is_dirty = false
	Session.set_enemy_color(smith, Color.PURPLE)
	check_eq(smith.color, Color.PURPLE, "il colore cambia")
	check(Session.is_dirty, "il progetto e' da salvare")

func test_a_pc_colour_changes_at_any_time() -> void:
	_map()
	var aria := PlayerData.create("Aria", "")
	Session.add_player(aria)
	Session.is_dirty = false
	var updates := []
	Session.player_updated.connect(func(p: PlayerData) -> void: updates.append(p))
	Session.set_player_color(aria, Color.TEAL)
	check_eq(aria.token_color, Color.TEAL, "il colore del PG cambia")
	check(Session.is_dirty, "il progetto e' da salvare")
	check_eq(updates.size(), 1, "le viste ridisegnano il PG")

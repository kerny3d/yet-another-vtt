extends SceneTree
## Builds the regression suite's fixture, tests/fixtures/sample.yavtt, from the
## project's own material only: the CC0 terrain photos (cropped and gridded
## into three maps) and a synthesized ambient tone. Nothing in it belongs to
## anybody else, so it can live in a public repository.
##
##   godot --headless --path . -s res://tools/make_fixture.gd
##
## The tests only ever read a copy of it (VttTestCase.load_fixture).

const OUT := "res://tests/fixtures/sample.yavtt"
const WORK := "user://fixture_build"
const CELL_PX := 70

## [name, terrain photo, size in cells]
const MAPS := [
	["Clearing", "res://assets/forge/terrain/grass_ground_diff_2k.jpg", Vector2i(20, 14)],
	["Beach", "res://assets/forge/terrain/coast_sand_01_diff_2k.jpg", Vector2i(16, 12)],
	["Rocks", "res://assets/forge/terrain/aerial_rocks_02_diff_2k.jpg", Vector2i(14, 14)],
]

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(WORK))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
	var session: Node = load("res://scripts/autoload/session.gd").new()
	root.add_child(session)
	session.new_project()

	for i in MAPS.size():
		var spec: Array = MAPS[i]
		var map := MapData.new()
		map.name = spec[0]
		map.image_path = _map_image(i, spec[1], spec[2])
		map.map_scale = MapData.GRID_CELL_UNIT / CELL_PX
		session.add_map(map)

	var names := ["Aria", "Bram", "Cora"]
	for i in names.size():
		var player := PlayerData.create(names[i], "")
		player.icon = ["wizard", "fighter", "archer"][i]
		session.add_player(player)
		session.move_player(player, session.maps[0].map_id, Vector2i(3 + i, 4))
		session.move_player(player, session.maps[1].map_id, Vector2i(2, 2 + i))

	var goblin = session.add_enemy(0, "Goblin", Color(0.7, 0.2, 0.2), 1, "goblin")
	session.move_enemy(goblin, Vector2i(12, 6))
	var ogre = session.add_enemy(0, "Ogre", Color(0.4, 0.5, 0.2), 2, "ogre")
	session.move_enemy(ogre, Vector2i(15, 9))
	session.set_enemy_hidden(ogre, true)
	session.paint_fog_rect(1, Vector2i(8, 0), Vector2i(15, 11), true)
	session.set_map_rotation(2, 90)
	session.set_time_of_day(2, "night")
	session.switch_master_map(0)
	session.set_player_map(0)

	var track := AudioTrackData.new()
	track.label = "Wind"
	track.audio_path = _tone()
	track.volume = 0.5
	session.audio_tracks.append(track)

	var err: String = ProjectFile.save(ProjectSettings.globalize_path(OUT), session)
	print("fixture: ", OUT if err == "" else err)
	quit(0 if err == "" else 1)

## A crop of a terrain photo, sized to whole cells, with a printed grid like a
## bought battle map has.
func _map_image(index: int, photo: String, cells: Vector2i) -> String:
	var source := Image.load_from_file(ProjectSettings.globalize_path(photo))
	var size := cells * CELL_PX
	source.resize(maxi(size.x, size.y), maxi(size.x, size.y), Image.INTERPOLATE_BILINEAR)
	var image := source.get_region(Rect2i(Vector2i.ZERO, size))
	image.convert(Image.FORMAT_RGB8)
	var line := Color(0, 0, 0, 0.35)
	for x in range(0, size.x, CELL_PX):
		for y in size.y:
			image.set_pixel(x, y, image.get_pixel(x, y).blend(line))
	for y in range(0, size.y, CELL_PX):
		for x in size.x:
			image.set_pixel(x, y, image.get_pixel(x, y).blend(line))
	var path := ProjectSettings.globalize_path(WORK.path_join("map_%d.jpg" % index))
	image.save_jpg(path, 0.8)
	return path

## Two seconds of a soft, slowly beating tone: enough to decode and play.
func _tone() -> String:
	var rate := 22050
	var data := PackedByteArray()
	data.resize(rate * 2 * 2)
	for i in rate * 2:
		var t := float(i) / rate
		var v := sin(TAU * 110.0 * t) * 0.15 * (0.6 + 0.4 * sin(TAU * 0.5 * t))
		data.encode_s16(i * 2, int(v * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	var path := ProjectSettings.globalize_path(WORK.path_join("wind.wav"))
	wav.save_to_wav(path)
	return path

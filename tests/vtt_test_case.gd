extends RefCounted
class_name VttTestCase
## Base class for the project's tests (see tests/run_tests.gd).
##
## A test is any method whose name starts with "test_". It may await. Checks do
## not abort the test: every failed check is recorded, so one run reports every
## broken expectation rather than only the first.
##
## Tests run against the real Session autoload, which is why the runner is a
## scene and not a --script: autoloads only exist when a scene runs normally.
## Each test starts from an empty Session and must not touch the fixture -
## load_fixture() works on a fresh copy in user://. The fixture is built from
## the project's own material by tools/make_fixture.gd.

const FIXTURE := "res://tests/fixtures/sample.yavtt"
const WORK_DIR := "user://tests"

## Set by the runner.
var host: Node
var current_test := ""
var failures: PackedStringArray = []

var _views: Array[Node] = []

func before_each() -> void:
	Session.new_project()

func after_each() -> void:
	for view in _views:
		if is_instance_valid(view):
			view.queue_free()
	_views.clear()
	Session.new_project()
	await frame()

# --- Checks ---------------------------------------------------------------

func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append("%s: %s" % [current_test, message])

func check_eq(actual: Variant, expected: Variant, message: String) -> void:
	if typeof(actual) != typeof(expected) or actual != expected:
		failures.append("%s: %s\n        atteso:  %s\n        ottenuto: %s" % [
			current_test, message, _short(expected), _short(actual)])

static func _short(value: Variant) -> String:
	var text := str(value)
	return text if text.length() <= 300 else text.substr(0, 300) + " ..."

# --- Helpers ----------------------------------------------------------------

func frame() -> void:
	await host.get_tree().process_frame

func work_path(file_name: String) -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(WORK_DIR))
	return ProjectSettings.globalize_path(WORK_DIR.path_join(file_name))

## A private copy of the fixture, so nothing a test does can reach the original.
func fixture_copy() -> String:
	var copy := work_path("fixture.yavtt")
	var err := DirAccess.copy_absolute(ProjectSettings.globalize_path(FIXTURE), copy)
	check(err == OK, "impossibile copiare il fixture: %s" % error_string(err))
	return copy

## Load the fixture straight into the Session autoload.
func load_fixture() -> String:
	var copy := fixture_copy()
	var err := ProjectFile.load_file(copy, Session)
	check_eq(err, "", "il fixture deve caricarsi senza errori")
	return copy

## Load a project into a throwaway Session instance, leaving the autoload alone.
func load_detached(path: String) -> Node:
	var session: Node = load("res://scripts/autoload/session.gd").new()
	host.add_child(session)
	_views.append(session)
	var err := ProjectFile.load_file(path, session)
	check_eq(err, "", "'%s' deve riaprirsi senza errori" % path.get_file())
	return session

## A real MapView, as the master window or the player window builds it.
func make_view(mode: FogLayer.RenderMode) -> MapView:
	var view := preload("res://scenes/components/map_view.tscn").instantiate() as MapView
	view.fog_render_mode = mode
	host.add_child(view)
	_views.append(view)
	return view

## Everything a project file is supposed to preserve, in a comparable form.
## Floats are snapped so a value that survives JSON compares equal to itself.
static func snapshot(session: Node) -> Dictionary:
	var maps: Array = []
	for map in session.maps:
		var fog: Array = []
		for cell in map.fog.all_hidden_cells():
			fog.append([cell.x, cell.y])
		fog.sort()
		var enemies: Array = []
		for e in map.enemies:
			enemies.append([e.name, e.icon, e.size, e.is_dead, [e.cell.x, e.cell.y],
				_snap_color(e.color), e.hidden, e.attitude])
		maps.append({
			"id": map.map_id, "name": map.name, "type": int(map.map_type),
			"rotation": map.rotation_degrees,
			"time_of_day": map.time_of_day,
			"scale": snappedf(map.map_scale, 0.0001),
			"offset": [snappedf(map.map_offset.x, 0.001), snappedf(map.map_offset.y, 0.001)],
			"fog": fog, "enemies": enemies,
			"image_md5": FileAccess.get_md5(map.image_path) if map.image_path != "" else "",
		})
	var players: Array = []
	for p in session.players:
		var positions := {}
		for map_id in p.positions:
			positions[map_id] = [p.positions[map_id].x, p.positions[map_id].y]
		players.append({
			"id": p.id, "name": p.player_name, "icon": p.icon,
			"always_visible": p.always_visible, "color": _snap_color(p.token_color),
			"positions": positions,
			"token_md5": FileAccess.get_md5(p.token_path) if p.token_path != "" else "",
		})
	var audio: Array = []
	for t in session.audio_tracks:
		audio.append({"label": t.label, "volume": snappedf(t.volume, 0.0001),
			"md5": FileAccess.get_md5(t.audio_path) if t.audio_path != "" else ""})
	return {"player_map_index": session.player_map_index, "maps": maps,
		"players": players, "audio": audio}

static func _snap_color(c: Color) -> Array:
	return [snappedf(c.r, 0.001), snappedf(c.g, 0.001), snappedf(c.b, 0.001)]

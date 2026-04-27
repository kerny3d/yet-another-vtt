extends Control
class_name MasterWindow
## MasterWindow is the root scene of the application.
##
## It owns:
##   - The master's map view (with MASTER-mode fog)
##   - The tab bar (map selection)
##   - The audio panel (ambient mixer)
##   - The calibration panel (projector zoom fine-tuning)
##   - The player Window node (secondary display output)
##
## Layout overview:
##
##   ┌─────────────────────────────────────────────┐
##   │  [TabBar] [+]                               │  ← top bar
##   ├──────────────────────────┬──────────────────┤
##   │                          │  AudioPanel      │
##   │  MapView (MASTER mode)   │  ──────────────  │
##   │                          │  CalibPanel      │
##   │                          │  ──────────────  │
##   │                          │  PlayerPreview   │
##   └──────────────────────────┴──────────────────┘

@onready var _tab_bar: MapTabBar = $VBox/TopBar/MapTabBar
@onready var _map_container: SubViewportContainer = $VBox/Workspace/MapContainer
@onready var _side_panel: VBoxContainer = $VBox/Workspace/SidePanel
@onready var _audio_panel: AudioPanel = $VBox/Workspace/SidePanel/AudioPanel
@onready var _zoom_spinbox: SpinBox = $VBox/Workspace/SidePanel/ZoomSpinBox
@onready var _player_window: Window = $PlayerWindow
@onready var _fog_paint_btn: Button = $VBox/TopBar/FogPaintButton
@onready var _fog_erase_btn: Button = $VBox/TopBar/FogEraseButton
@onready var _add_map_btn: Button = $VBox/TopBar/AddMapButton
@onready var _add_token_btn: Button = $VBox/TopBar/AddTokenButton
@onready var _map_file_dialog: FileDialog = $MapFileDialog
@onready var _token_file_dialog: FileDialog = $TokenFileDialog
@onready var _token_name_dialog: AcceptDialog = $TokenNameDialog
@onready var _token_name_edit: LineEdit = $TokenNameDialog/TokenNameEdit
@onready var _tab_rename_dialog: AcceptDialog = $TabRenameDialog
@onready var _tab_rename_edit: LineEdit = $TabRenameDialog/TabRenameEdit

var _pending_token_path: String = ""
var _rename_tab_index: int = -1

var _audio_tracks: Array[AudioTrackData] = []
var _audio_players: Dictionary = {}
var _player_window_content: PlayerWindowContent = null

var fog_tool_active: bool = false
var fog_erase_mode: bool = false

const PLAYER_WINDOW_SCENE := preload("res://scenes/player/player_window.tscn")

func _ready() -> void:
	_setup_audio()
	_setup_player_window()
	# Bring the master window back to focus after the player window opens.
	get_window().grab_focus()
	_zoom_spinbox.value_changed.connect(set_player_zoom)
	_fog_paint_btn.toggled.connect(func(on: bool) -> void:
		if on and _fog_erase_btn.button_pressed:
			_fog_erase_btn.set_pressed_no_signal(false)
		fog_tool_active = _fog_paint_btn.button_pressed or _fog_erase_btn.button_pressed
		fog_erase_mode = _fog_erase_btn.button_pressed)
	_fog_erase_btn.toggled.connect(func(on: bool) -> void:
		if on and _fog_paint_btn.button_pressed:
			_fog_paint_btn.set_pressed_no_signal(false)
		fog_tool_active = _fog_paint_btn.button_pressed or _fog_erase_btn.button_pressed
		fog_erase_mode = _fog_erase_btn.button_pressed)
	_add_map_btn.pressed.connect(func() -> void:
		_map_file_dialog.popup_centered())
	_map_file_dialog.file_selected.connect(func(path: String) -> void:
		_tab_bar.add_map_from_file(path))
	_add_token_btn.pressed.connect(func() -> void:
		_token_file_dialog.popup_centered())
	_token_file_dialog.file_selected.connect(_on_token_file_selected)
	_token_name_dialog.confirmed.connect(_on_token_name_confirmed)
	_tab_bar.rename_requested.connect(_on_tab_rename_requested)
	_tab_rename_dialog.confirmed.connect(_on_tab_rename_confirmed)
	_load_test_maps()

func _on_token_file_selected(path: String) -> void:
	_pending_token_path = path
	_token_name_edit.text = ""
	_token_name_dialog.popup_centered()

func _on_tab_rename_requested(index: int, current_name: String) -> void:
	_rename_tab_index = index
	_tab_rename_edit.text = current_name
	_tab_rename_dialog.popup_centered()

func _on_tab_rename_confirmed() -> void:
	if _rename_tab_index < 0:
		return
	var new_name := _tab_rename_edit.text.strip_edges()
	if new_name.is_empty():
		return
	_tab_bar.rename_tab(_rename_tab_index, new_name)
	_rename_tab_index = -1

func _on_token_name_confirmed() -> void:
	var name_text := _token_name_edit.text.strip_edges()
	if name_text.is_empty():
		name_text = "Token"
	var token := TokenData.create(name_text, _pending_token_path)
	Session.add_token(token)

func _setup_audio() -> void:
	_audio_tracks = AudioTrackData.make_defaults()
	_audio_panel.setup(_audio_tracks)
	_audio_panel.track_toggled.connect(_on_track_toggled)
	_audio_panel.volume_changed.connect(_on_volume_changed)

	for track in _audio_tracks:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_audio_players[track] = player
		# Connect finished signal for manual looping (OGG streams loop internally
		# only if loop is set in the import settings; we restart here as a fallback).
		player.finished.connect(_on_audio_finished.bind(track))

func _setup_player_window() -> void:
	_player_window_content = PLAYER_WINDOW_SCENE.instantiate() as PlayerWindowContent
	_player_window.add_child(_player_window_content)

	var screen_count := DisplayServer.get_screen_count()
	if screen_count > 1:
		_player_window.current_screen = 1
		_player_window.mode = Window.MODE_FULLSCREEN
	else:
		# Single display: shrink the player window to half-size and position it
		# in the lower-right quadrant so the master window stays visible.
		var screen_size := DisplayServer.screen_get_size(0)
		_player_window.size = Vector2i(screen_size.x / 2, screen_size.y / 2)
		_player_window.position = Vector2i(screen_size.x / 2, screen_size.y / 2)
		var no_display_label := Label.new()
		no_display_label.text = "No secondary display — PlayerWindow in windowed mode (bottom-right)"
		_side_panel.add_child(no_display_label)

	# Re-show on primary display if secondary disconnects.
	_player_window.close_requested.connect(func() -> void:
		_player_window.current_screen = 0
		_player_window.mode = Window.MODE_WINDOWED
		_player_window.show())
	_player_window.show()

# --- Audio ---

func _on_track_toggled(track: AudioTrackData) -> void:
	var player := _audio_players.get(track) as AudioStreamPlayer
	if player == null:
		return
	if track.is_playing:
		if track.audio_path == "":
			push_warning("AudioTrack '%s' has no audio_path — skipping playback" % track.label)
			return
		if player.stream == null:
			var stream := load(track.audio_path)
			if stream == null:
				push_warning("AudioTrack '%s': failed to load '%s'" % [track.label, track.audio_path])
				return
			player.stream = stream
		player.play()
	else:
		player.stop()

func _on_volume_changed(track: AudioTrackData, value: float) -> void:
	var player := _audio_players.get(track) as AudioStreamPlayer
	if player == null:
		return
	# Guard against linear_to_db(0) = -INF; use -80 dB for silence.
	player.volume_db = -80.0 if value <= 0.0 else linear_to_db(value)

func _on_audio_finished(track: AudioTrackData) -> void:
	if track.is_playing:
		var player := _audio_players.get(track) as AudioStreamPlayer
		if player:
			player.play()

# --- Calibration ---
func set_player_zoom(zoom: float) -> void:
	if _player_window_content:
		_player_window_content.set_zoom(zoom)

# --- Test data ---
## Loads the test map images from assets/maps/test/ so the app
## opens with something visible during development.
func _load_test_maps() -> void:
	var dir := DirAccess.open("res://assets/maps/test")
	if dir == null:
		return
	dir.list_dir_begin()
	var file := dir.get_next()
	var first_image_path := ""
	while file != "":
		if file.ends_with(".jpg") or file.ends_with(".png"):
			var path := "res://assets/maps/test/" + file
			if first_image_path == "":
				first_image_path = path
			var map := MapData.new()
			map.name = file.get_basename()
			map.image_path = path
			Session.add_map(map)
		file = dir.get_next()

	# Demonstrate explicit column/row count: reuse first image with 10×8 grid.
	if first_image_path != "":
		var map_counts := MapData.new()
		map_counts.name = "Test — Explicit 10×8 grid"
		map_counts.image_path = first_image_path
		map_counts.grid_columns = 10
		map_counts.grid_rows = 8
		Session.add_map(map_counts)

	# Demonstrate grid offset: reuse first image with 40px border offset.
	if first_image_path != "":
		var map_offset := MapData.new()
		map_offset.name = "Test — Offset (40, 40)"
		map_offset.image_path = first_image_path
		map_offset.grid_offset_x = 40
		map_offset.grid_offset_y = 40
		Session.add_map(map_offset)

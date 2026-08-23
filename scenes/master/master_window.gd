extends Control
class_name MasterWindow
## MasterWindow is the root scene of the application.
##
## Layout:
##   MenuBar (File menu)
##   TopBar: tabs | players-see combo | fog tools | + Map
##   Workspace:
##     LeftPanel: map list | remove map
##     MapContainer: master MapView
##     SidePanel: RightPanelTabs (Audio/Grid/Calibration/Players) | PlayerPreview

@onready var _players_see_combo: OptionButton = $VBox/TopBar/PlayersSeeCombo
@onready var _fog_paint_btn: Button = $VBox/TopBar/FogPaintButton
@onready var _fog_erase_btn: Button = $VBox/TopBar/FogEraseButton
@onready var _fog_area_paint_btn: Button = $VBox/TopBar/FogAreaPaintButton
@onready var _fog_area_erase_btn: Button = $VBox/TopBar/FogAreaEraseButton
@onready var _ping_btn: Button = $VBox/TopBar/PingButton
@onready var _add_map_btn: Button = $VBox/TopBar/AddMapButton
@onready var _map_list: ItemList = $VBox/Workspace/LeftPanel/MapList
@onready var _remove_map_btn: Button = $VBox/Workspace/LeftPanel/RemoveMapButton
@onready var _master_map_view: MapView = $VBox/Workspace/MapContainer/SubViewport/MapView
@onready var _preview_aspect: AspectRatioContainer = $VBox/Workspace/SidePanel/PreviewAspect
@onready var _preview_container: SubViewportContainer = $VBox/Workspace/SidePanel/PreviewAspect/PlayerPreviewContainer
@onready var _preview_map_view: MapView = $VBox/Workspace/SidePanel/PreviewAspect/PlayerPreviewContainer/PreviewViewport/PreviewMapView
@onready var _player_resolution_label: Label = $VBox/Workspace/SidePanel/PlayerResolutionLabel
@onready var _audio_panel: AudioPanel = $VBox/Workspace/SidePanel/RightPanelTabs/Audio/AudioPanel
@onready var _add_track_btn: Button = $VBox/Workspace/SidePanel/RightPanelTabs/Audio/AddTrackButton
@onready var _cols_spin: SpinBox = $VBox/Workspace/SidePanel/RightPanelTabs/Grid/GridSettingsPanel/ColumnsSpinBox
@onready var _rows_spin: SpinBox = $VBox/Workspace/SidePanel/RightPanelTabs/Grid/GridSettingsPanel/RowsSpinBox
@onready var _offset_x_spin: SpinBox = $VBox/Workspace/SidePanel/RightPanelTabs/Grid/GridSettingsPanel/OffsetXSpinBox
@onready var _offset_y_spin: SpinBox = $VBox/Workspace/SidePanel/RightPanelTabs/Grid/GridSettingsPanel/OffsetYSpinBox
@onready var _cell_px_spin: SpinBox = $VBox/Workspace/SidePanel/RightPanelTabs/Grid/GridSettingsPanel/CellSizeSpinBox
@onready var _map_type_option: OptionButton = $VBox/Workspace/SidePanel/RightPanelTabs/Grid/GridSettingsPanel/MapTypeOption
@onready var _rotation_option: OptionButton = $VBox/Workspace/SidePanel/RightPanelTabs/Grid/GridSettingsPanel/RotationOption
@onready var _calib_status_label: Label = $VBox/Workspace/SidePanel/RightPanelTabs/Calibration/CalibrationStatusLabel
@onready var _calib_show_reference_btn: CheckButton = $VBox/Workspace/SidePanel/RightPanelTabs/Calibration/ShowReferenceButton
@onready var _calib_ppcm_spin: SpinBox = $VBox/Workspace/SidePanel/RightPanelTabs/Calibration/PpcmRow/PpcmSpinBox
@onready var _calib_save_btn: Button = $VBox/Workspace/SidePanel/RightPanelTabs/Calibration/SaveCalibrationButton
@onready var _enemy_name_edit: LineEdit = $VBox/Workspace/SidePanel/RightPanelTabs/Enemies/AddEnemyRow/EnemyNameEdit
@onready var _enemy_color_btn: ColorPickerButton = $VBox/Workspace/SidePanel/RightPanelTabs/Enemies/AddEnemyRow/EnemyColorButton
@onready var _enemy_size_spin: SpinBox = $VBox/Workspace/SidePanel/RightPanelTabs/Enemies/AddEnemyRow/EnemySizeSpin
@onready var _add_enemy_btn: Button = $VBox/Workspace/SidePanel/RightPanelTabs/Enemies/AddEnemyRow/AddEnemyButton
@onready var _enemy_list_vbox: VBoxContainer = $VBox/Workspace/SidePanel/RightPanelTabs/Enemies/EnemyScroll/EnemyListVBox
@onready var _player_list_vbox: VBoxContainer = $VBox/Workspace/SidePanel/RightPanelTabs/Players/PlayerScrollContainer/PlayerListVBox
@onready var _add_player_btn: Button = $VBox/Workspace/SidePanel/RightPanelTabs/Players/AddPlayerButton
@onready var _file_menu: PopupMenu = $VBox/MenuBar/FileMenu
@onready var _map_file_dialog: FileDialog = $MapFileDialog
@onready var _save_file_dialog: FileDialog = $SaveFileDialog
@onready var _open_file_dialog: FileDialog = $OpenFileDialog
@onready var _tab_rename_dialog: AcceptDialog = $TabRenameDialog
@onready var _tab_rename_edit: LineEdit = $TabRenameDialog/TabRenameEdit
@onready var _remove_map_dialog: ConfirmationDialog = $RemoveMapDialog
@onready var _discard_dialog: ConfirmationDialog = $DiscardDialog
@onready var _error_dialog: AcceptDialog = $ErrorDialog
@onready var _player_name_dialog: AcceptDialog = $PlayerNameDialog
@onready var _player_name_edit: LineEdit = $PlayerNameDialog/PlayerAddVBox/PlayerNameEdit
@onready var _player_token_path_label: Label = $PlayerNameDialog/PlayerAddVBox/PlayerTokenRow/PlayerTokenPathLabel
@onready var _player_token_browse_btn: Button = $PlayerNameDialog/PlayerAddVBox/PlayerTokenRow/PlayerTokenBrowseBtn
@onready var _player_token_file_dialog: FileDialog = $PlayerTokenFileDialog
@onready var _remove_player_dialog: ConfirmationDialog = $RemovePlayerDialog
@onready var _audio_track_file_dialog: FileDialog = $AudioTrackFileDialog
@onready var _player_window: Window = $PlayerWindow

var _rename_tab_index: int = -1
var _audio_players: Dictionary = {}
var _player_window_content: PlayerWindowContent = null
var _on_discard_confirmed: Callable

# Tracks UI row nodes per player for dynamic updates (e.g. Place button visibility).
var _player_rows: Dictionary = {}  # PlayerData → {place_btn: Button, thumb: TextureRect}

# Prevents spurious set_player_map calls: Godot 4 emits item_selected(0) on first add_item.
var _updating_combo: bool = false

# Pending token path while Add Player dialog is open.
var _pending_token_path: String = ""
# Pending player reference while Remove Player dialog is open.
var _pending_remove_player: PlayerData = null
var _preview_panning: bool = false
# Composite identity of the screen currently hosting the player window (feature 008).
var _player_screen_key: String = ""
# Pending map index for removal confirmation.
var _pending_remove_map_index: int = -1

var _working_dir: String = ""

const PLAYER_WINDOW_SCENE := preload("res://scenes/player/player_window.tscn")

## Preview aspect ratio used until the player window's real size is known (feature 012).
const PREVIEW_FALLBACK_RATIO := 16.0 / 9.0

## Enemy square-size range for the size spinboxes (feature 014).
const ENEMY_SIZE_MIN := 1
const ENEMY_SIZE_MAX := 20

func _ready() -> void:
	_working_dir = _resolve_working_dir()
	_setup_fog_tool_buttons()
	_setup_map_management()
	_setup_grid_spinboxes()
	_setup_calibration_panel()
	_setup_enemy_panel()
	_setup_file_menu()
	_setup_player_panel()
	_setup_player_window()
	_setup_audio()
	_setup_session_signals()
	_tab_rename_dialog.confirmed.connect(_on_tab_rename_confirmed)
	_players_see_combo.item_selected.connect(_on_players_see_combo_selected)
	Session.player_map_changed.connect(_on_player_map_changed)
	_preview_container.gui_input.connect(_on_preview_gui_input)
	get_window().grab_focus()
	# Intercept window close button; app won't quit until we call get_tree().quit().
	get_tree().auto_accept_quit = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_on_window_close_requested()

# --- Fog tool buttons ---

func _setup_fog_tool_buttons() -> void:
	# Ping (feature 013) shares the same exclusive-toggle group as the fog tools.
	var tool_btns := [_fog_paint_btn, _fog_erase_btn, _fog_area_paint_btn, _fog_area_erase_btn, _ping_btn]
	for btn in tool_btns:
		btn.toggled.connect(func(_on: bool) -> void: _sync_fog_tool())

func _sync_fog_tool() -> void:
	var active_btn: Button = null
	for btn in [_fog_paint_btn, _fog_erase_btn, _fog_area_paint_btn, _fog_area_erase_btn, _ping_btn]:
		if btn.button_pressed:
			if active_btn != null:
				active_btn.set_pressed_no_signal(false)
			active_btn = btn

	# Ping mode is mutually exclusive with the fog tools.
	_master_map_view.ping_mode = active_btn == _ping_btn

	if active_btn == _fog_paint_btn:
		_master_map_view.active_fog_tool = MapView.FogTool.PAINT_SINGLE
	elif active_btn == _fog_erase_btn:
		_master_map_view.active_fog_tool = MapView.FogTool.ERASE_SINGLE
	elif active_btn == _fog_area_paint_btn:
		_master_map_view.active_fog_tool = MapView.FogTool.PAINT_AREA
	elif active_btn == _fog_area_erase_btn:
		_master_map_view.active_fog_tool = MapView.FogTool.ERASE_AREA
	else:
		_master_map_view.active_fog_tool = MapView.FogTool.NONE

# --- Map management ---

func _setup_map_management() -> void:
	_add_map_btn.pressed.connect(func() -> void: _map_file_dialog.popup_centered())
	_map_file_dialog.current_dir = _working_dir.path_join("maps")
	_map_file_dialog.file_selected.connect(func(path: String) -> void:
		var map := MapData.new()
		map.image_path = path
		map.name = path.get_file().get_basename()
		Session.add_map(map))
	_map_list.item_selected.connect(func(idx: int) -> void: Session.switch_master_map(idx))
	_map_list.item_activated.connect(func(idx: int) -> void:
		if idx >= 0 and idx < Session.maps.size():
			_on_tab_rename_requested(idx, Session.maps[idx].name))
	_remove_map_btn.pressed.connect(_on_remove_map_pressed)
	_remove_map_dialog.confirmed.connect(_on_remove_map_confirmed)

func _on_remove_map_pressed() -> void:
	var idx := _map_list.get_selected_items()
	if idx.is_empty():
		return
	_pending_remove_map_index = idx[0]
	_remove_map_dialog.popup_centered()

func _on_remove_map_confirmed() -> void:
	if _pending_remove_map_index < 0:
		return
	Session.remove_map(_pending_remove_map_index)
	_pending_remove_map_index = -1

func _setup_session_signals() -> void:
	Session.map_added.connect(_on_map_added)
	Session.map_removed.connect(_on_map_removed)
	Session.master_map_switched.connect(_on_master_map_switched)
	Session.player_added.connect(_on_player_added_to_session)
	Session.player_removed.connect(_on_player_removed_from_session)
	Session.project_cleared.connect(_on_project_cleared)
	Session.project_loaded.connect(_on_project_loaded)

func _on_map_added(map: MapData) -> void:
	_updating_combo = true
	_players_see_combo.add_item(map.name)
	_updating_combo = false
	_map_list.add_item(map.name)

func _on_map_removed(index: int) -> void:
	_updating_combo = true
	_players_see_combo.remove_item(index)
	_updating_combo = false
	_map_list.remove_item(index)

func _on_master_map_switched(index: int, map: MapData) -> void:
	_sync_grid_spinboxes_to_map(map)
	_update_place_buttons()
	_rebuild_enemy_list()
	if index < _map_list.item_count:
		_map_list.select(index)

func _on_players_see_combo_selected(index: int) -> void:
	if not _updating_combo:
		Session.set_player_map(index)

func _on_player_map_changed(index: int, _map: MapData) -> void:
	if index < 0:
		_players_see_combo.select(-1)
	else:
		_players_see_combo.select(index)

func _on_project_cleared() -> void:
	_updating_combo = true
	_players_see_combo.clear()
	_updating_combo = false
	_map_list.clear()
	_player_rows.clear()
	for child in _player_list_vbox.get_children():
		child.queue_free()
	_stop_all_audio()

func _on_project_loaded() -> void:
	_updating_combo = true
	_players_see_combo.clear()
	_map_list.clear()
	for map in Session.maps:
		_players_see_combo.add_item(map.name)
		_map_list.add_item(map.name)
	_updating_combo = false
	_player_rows.clear()
	for child in _player_list_vbox.get_children():
		child.queue_free()
	for player in Session.players:
		_add_player_row(player)
	_rebuild_audio()
	# Restore visual combobox selection (clear() above wiped it; session already has correct index).
	_players_see_combo.select(Session.player_map_index)
	if not Session.maps.is_empty():
		_map_list.select(Session.master_map_index)
		Session.switch_master_map(Session.master_map_index)

# --- Grid spinboxes ---

func _setup_grid_spinboxes() -> void:
	for spin in [_cols_spin, _rows_spin, _offset_x_spin, _offset_y_spin, _cell_px_spin]:
		spin.value_changed.connect(func(_v: float) -> void: _on_grid_spinbox_changed())
	# Map-type selector (feature 008): order matches MapData.MapType enum.
	_map_type_option.add_item("Combat", MapData.MapType.COMBAT)
	_map_type_option.add_item("Ambient", MapData.MapType.AMBIENT)
	_map_type_option.item_selected.connect(_on_map_type_selected)
	# Rotation selector (feature 011): item id = degrees.
	for degrees in [0, 90, 180, 270]:
		_rotation_option.add_item("%d°" % degrees, degrees)
	_rotation_option.item_selected.connect(_on_rotation_selected)

func _sync_grid_spinboxes_to_map(map: MapData) -> void:
	_cols_spin.set_value_no_signal(map.grid_columns)
	_rows_spin.set_value_no_signal(map.grid_rows)
	_offset_x_spin.set_value_no_signal(map.grid_offset_x)
	_offset_y_spin.set_value_no_signal(map.grid_offset_y)
	_cell_px_spin.set_value_no_signal(map.grid_cell_px)
	_map_type_option.select(_map_type_option.get_item_index(int(map.map_type)))
	_rotation_option.select(_rotation_option.get_item_index(map.rotation_degrees))

func _on_grid_spinbox_changed() -> void:
	var map := Session.current_map()
	if map == null:
		return
	map.grid_columns = int(_cols_spin.value)
	map.grid_rows = int(_rows_spin.value)
	map.grid_offset_x = int(_offset_x_spin.value)
	map.grid_offset_y = int(_offset_y_spin.value)
	map.grid_cell_px = int(_cell_px_spin.value)
	Session.mark_dirty()
	_master_map_view.apply_grid_config(map)
	# Only propagate grid changes to preview/player when they are showing this same map.
	if Session.player_map_index == Session.master_map_index:
		_preview_map_view.apply_grid_config(map)
		var player_map := _player_window_map_view()
		if player_map:
			player_map.apply_grid_config(map)

## The MapView inside the player window, or null if not available.
func _player_window_map_view() -> MapView:
	if _player_window_content == null:
		return null
	return _player_window_content.get_node_or_null(
			"MapContainer/SubViewport/MapView") as MapView

## Feature 008: change the selected map's type and re-render the views that show
## it. Combat → physical scale + grid; ambient → fit + free zoom, grid hidden.
## Feature 011: set the selected map's player-facing rotation.
func _on_rotation_selected(index: int) -> void:
	if Session.master_map_index < 0:
		return
	Session.set_map_rotation(Session.master_map_index, _rotation_option.get_item_id(index))

func _on_map_type_selected(index: int) -> void:
	var map := Session.current_map()
	if map == null:
		return
	map.map_type = _map_type_option.get_item_id(index)
	Session.mark_dirty()
	_master_map_view.apply_grid_config(map)
	if Session.player_map_index == Session.master_map_index:
		_preview_map_view.refresh_render()
		var player_map := _player_window_map_view()
		if player_map:
			player_map.refresh_render()

# --- Screen calibration (feature 008) ---

func _setup_calibration_panel() -> void:
	_calib_show_reference_btn.toggled.connect(_on_show_reference_toggled)
	_calib_ppcm_spin.value_changed.connect(_on_calibration_ppcm_changed)
	_calib_save_btn.pressed.connect(_on_save_calibration)
	Session.player_physical_scale_changed.connect(_on_player_physical_scale_changed)

func _on_show_reference_toggled(pressed: bool) -> void:
	if pressed:
		Session.preview_calibration_scale(_calib_ppcm_spin.value)
		Session.begin_calibration_reference()
	else:
		Session.end_calibration_reference()

func _on_calibration_ppcm_changed(value: float) -> void:
	# Redraw the on-screen reference and apply the new scale to the player display
	# live, so the master sees the effect immediately. The value is only persisted
	# on Save; the calibrated flag is left unchanged until then.
	Session.preview_calibration_scale(value)
	Session.set_player_screen_metrics(value, Session.player_screen_calibrated)

func _on_save_calibration() -> void:
	var value := _calib_ppcm_spin.value
	ScreenCalibrationStore.save_for(_player_screen_key, value)
	Session.set_player_screen_metrics(value, true)

func _on_player_physical_scale_changed(ppcm: float, calibrated: bool) -> void:
	_calib_ppcm_spin.set_value_no_signal(ppcm)
	if calibrated:
		_calib_status_label.text = "Screen calibrated"
	else:
		_calib_status_label.text = "Screen not calibrated: miniatures may not match"

# --- Enemies (feature 010) ---

func _setup_enemy_panel() -> void:
	_add_enemy_btn.pressed.connect(_on_add_enemy_pressed)
	_enemy_name_edit.text_submitted.connect(func(_text: String) -> void: _on_add_enemy_pressed())
	Session.enemy_added.connect(func(_mi: int, _e: EnemyData) -> void: _rebuild_enemy_list())
	Session.enemy_removed.connect(func(_mi: int, _e: EnemyData) -> void: _rebuild_enemy_list())
	Session.enemy_updated.connect(func(_e: EnemyData) -> void: _rebuild_enemy_list())
	_rebuild_enemy_list()

func _on_add_enemy_pressed() -> void:
	var enemy_name := _enemy_name_edit.text.strip_edges()
	if enemy_name.is_empty():
		return
	var mi := Session.master_map_index
	if mi < 0 or mi >= Session.maps.size():
		return
	var enemy := Session.add_enemy(mi, enemy_name, _enemy_color_btn.color, int(_enemy_size_spin.value))
	if enemy:
		Session.move_enemy(enemy, _find_first_free_cell(Session.maps[mi]))
	_enemy_name_edit.text = ""

func _rebuild_enemy_list() -> void:
	for child in _enemy_list_vbox.get_children():
		child.queue_free()
	var mi := Session.master_map_index
	if mi < 0 or mi >= Session.maps.size():
		return
	for enemy in Session.maps[mi].enemies:
		_enemy_list_vbox.add_child(_make_enemy_row(enemy, mi))

func _make_enemy_row(enemy: EnemyData, map_index: int) -> Control:
	var row := HBoxContainer.new()

	var name_label := Label.new()
	name_label.text = enemy.name
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)

	var size_spin := SpinBox.new()
	size_spin.min_value = ENEMY_SIZE_MIN
	size_spin.max_value = ENEMY_SIZE_MAX
	size_spin.value = enemy.size
	size_spin.prefix = "×"
	size_spin.value_changed.connect(func(value: float) -> void:
		Session.set_enemy_size(enemy, int(value)))
	row.add_child(size_spin)

	var dead_check := CheckButton.new()
	dead_check.text = "Dead"
	dead_check.button_pressed = enemy.is_dead
	dead_check.toggled.connect(func(pressed: bool) -> void:
		Session.set_enemy_dead(enemy, pressed))
	row.add_child(dead_check)

	var place_btn := Button.new()
	place_btn.text = "Place"
	place_btn.pressed.connect(func() -> void:
		Session.move_enemy(enemy, _find_first_free_cell(Session.maps[map_index])))
	row.add_child(place_btn)

	var clone_btn := Button.new()
	clone_btn.text = "Clone"
	clone_btn.pressed.connect(func() -> void:
		var clone := Session.clone_enemy(map_index, enemy)
		if clone:
			var cell := _free_cell_for_size(map_index, clone.size)
			if cell != Vector2i(-1, -1):
				Session.move_enemy(clone, cell))
	row.add_child(clone_btn)

	var remove_btn := Button.new()
	remove_btn.text = "X"
	remove_btn.pressed.connect(func() -> void:
		Session.remove_enemy(map_index, enemy))
	row.add_child(remove_btn)

	return row

# --- Tab rename ---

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
	if _rename_tab_index >= 0 and _rename_tab_index < Session.maps.size():
		Session.maps[_rename_tab_index].name = new_name
		Session.mark_dirty()
	if _rename_tab_index < _players_see_combo.item_count:
		_players_see_combo.set_item_text(_rename_tab_index, new_name)
	if _rename_tab_index < _map_list.item_count:
		_map_list.set_item_text(_rename_tab_index, new_name)
	_rename_tab_index = -1

# --- Player panel ---

func _setup_player_panel() -> void:
	_add_player_btn.pressed.connect(_on_add_player_pressed)
	_player_name_dialog.confirmed.connect(_on_player_name_confirmed)
	_player_token_browse_btn.pressed.connect(func() -> void:
		_player_token_file_dialog.popup_centered())
	_player_token_file_dialog.file_selected.connect(_on_player_token_selected)
	_remove_player_dialog.confirmed.connect(_on_remove_player_confirmed)

func _on_add_player_pressed() -> void:
	_player_name_edit.text = ""
	_player_token_path_label.text = "(none)"
	_pending_token_path = ""
	_player_name_dialog.popup_centered()

func _on_player_token_selected(path: String) -> void:
	_pending_token_path = path
	_player_token_path_label.text = path.get_file()

func _on_player_name_confirmed() -> void:
	var name_text := _player_name_edit.text.strip_edges()
	if name_text.is_empty():
		name_text = "Player"
	var player := PlayerData.create(name_text, _pending_token_path)
	# Auto-place on current master map.
	var map := Session.current_map()
	if map != null:
		var cell := _find_first_free_cell(map)
		player.positions[map.map_id] = cell
	Session.add_player(player)

func _on_player_added_to_session(player: PlayerData) -> void:
	_add_player_row(player)

func _on_player_removed_from_session(player: PlayerData) -> void:
	if _player_rows.has(player):
		var row_data: Dictionary = _player_rows[player]
		var row: Node = row_data.get("row")
		if row:
			row.queue_free()
		_player_rows.erase(player)

func _add_player_row(player: PlayerData) -> void:
	var row := HBoxContainer.new()

	var thumb := TextureRect.new()
	thumb.custom_minimum_size = Vector2(32, 32)
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	if player.token_path != "":
		var image := Image.load_from_file(player.token_path)
		if image:
			thumb.texture = ImageTexture.create_from_image(image)
	if thumb.texture == null:
		thumb.texture = _make_color_swatch(player.token_color, 32)

	# Editable name — click to rename inline (FR-011).
	var name_edit := LineEdit.new()
	name_edit.text = player.player_name
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.text_submitted.connect(func(new_name: String) -> void:
		var trimmed := new_name.strip_edges()
		if not trimmed.is_empty():
			player.player_name = trimmed
			Session.update_player(player)
	)
	name_edit.focus_exited.connect(func() -> void:
		var trimmed := name_edit.text.strip_edges()
		if not trimmed.is_empty():
			player.player_name = trimmed
			Session.update_player(player)
		else:
			name_edit.text = player.player_name
	)

	var change_btn := Button.new()
	change_btn.text = "Token"
	change_btn.pressed.connect(func() -> void: _on_change_token(player, thumb))

	var place_btn := Button.new()
	place_btn.text = "Place"
	place_btn.pressed.connect(func() -> void: _on_place_on_map(player))

	var remove_btn := Button.new()
	remove_btn.text = "✕"
	remove_btn.custom_minimum_size = Vector2(24, 0)
	remove_btn.pressed.connect(func() -> void: _on_request_remove_player(player))

	row.add_child(thumb)
	row.add_child(name_edit)
	row.add_child(change_btn)
	row.add_child(place_btn)
	row.add_child(remove_btn)
	_player_list_vbox.add_child(row)
	_player_rows[player] = {"row": row, "place_btn": place_btn, "thumb": thumb}

	_update_place_button_for(player)

func _on_change_token(player: PlayerData, thumb: TextureRect) -> void:
	# Use a one-shot lambda to capture which player and thumb to update.
	var dialog := FileDialog.new()
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.filters = PackedStringArray(["*.png,*.jpg,*.jpeg,*.webp"])
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	add_child(dialog)
	dialog.file_selected.connect(func(path: String) -> void:
		player.token_path = path
		var image := Image.load_from_file(path)
		if image:
			thumb.texture = ImageTexture.create_from_image(image)
		else:
			thumb.texture = _make_color_swatch(player.token_color, 32)
		Session.mark_dirty()
		# Refresh map view tokens.
		Session.player_moved.emit(player)
		dialog.queue_free()
	)
	dialog.canceled.connect(func() -> void: dialog.queue_free())
	dialog.popup_centered(Vector2i(640, 480))

func _make_color_swatch(color: Color, size: int) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(color if color.a > 0.0 else Color.GRAY)
	return ImageTexture.create_from_image(img)

func _on_place_on_map(player: PlayerData) -> void:
	var map := Session.current_map()
	if map == null:
		return
	var cell := _find_first_free_cell(map)
	Session.move_player(player, map.map_id, cell)
	_update_place_button_for(player)

func _on_request_remove_player(player: PlayerData) -> void:
	_pending_remove_player = player
	_remove_player_dialog.popup_centered()

func _on_remove_player_confirmed() -> void:
	if _pending_remove_player == null:
		return
	Session.remove_player(_pending_remove_player)
	_pending_remove_player = null

func _update_place_buttons() -> void:
	for player in _player_rows:
		_update_place_button_for(player)

func _update_place_button_for(player: PlayerData) -> void:
	var row_data: Dictionary = _player_rows.get(player, {})
	var place_btn: Button = row_data.get("place_btn")
	if place_btn == null:
		return
	var map := Session.current_map()
	if map == null:
		place_btn.visible = false
		return
	place_btn.visible = not player.positions.has(map.map_id)

## First top-left cell whose N×N footprint fits the map bounds and is not already
## another enemy's cell (feature 015); Vector2i(-1, -1) if none — caller keeps the
## source cell (overlap is allowed, this just avoids exact stacking).
func _free_cell_for_size(map_index: int, size: int) -> Vector2i:
	if map_index < 0 or map_index >= Session.maps.size():
		return Vector2i(-1, -1)
	var map := Session.maps[map_index]
	var cell_px := maxi(1, map.grid_cell_px)
	var size_px := _master_map_view.map_size_px
	var max_col := map.grid_columns if map.grid_columns > 0 else int(size_px.x / cell_px)
	var max_row := map.grid_rows if map.grid_rows > 0 else int(size_px.y / cell_px)
	if max_col <= 0 or max_row <= 0:
		return Vector2i(-1, -1)
	var occupied: Dictionary = {}
	for e in map.enemies:
		occupied[e.cell] = true
	for r in range(max_row - size + 1):
		for c in range(max_col - size + 1):
			var cell := Vector2i(c, r)
			if not occupied.has(cell):
				return cell
	return Vector2i(-1, -1)

func _find_first_free_cell(map: MapData) -> Vector2i:
	var occupied: Dictionary = {}
	for p in Session.players:
		if p.positions.has(map.map_id):
			occupied[p.positions[map.map_id]] = true
	var cols := map.grid_columns if map.grid_columns > 0 else 20
	var rows_count := map.grid_rows if map.grid_rows > 0 else 20
	for r in range(rows_count):
		for c in range(cols):
			var cell := Vector2i(c, r)
			if not occupied.has(cell):
				return cell
	return Vector2i.ZERO

# --- Player window ---

func _setup_player_window() -> void:
	_player_window_content = PLAYER_WINDOW_SCENE.instantiate() as PlayerWindowContent
	_player_window.add_child(_player_window_content)

	var screen_count := DisplayServer.get_screen_count()
	if screen_count > 1:
		_player_window.current_screen = 1
		_player_window.mode = Window.MODE_FULLSCREEN
	else:
		var screen_size := DisplayServer.screen_get_size(0)
		_player_window.size = Vector2i(screen_size.x / 2, screen_size.y / 2)
		_player_window.position = Vector2i(screen_size.x / 2, screen_size.y / 2)

	_player_window.close_requested.connect(func() -> void:
		_player_window.current_screen = 0
		_player_window.mode = Window.MODE_WINDOWED
		_player_window.show()
		_update_player_screen_metrics())
	_player_window.size_changed.connect(_update_player_screen_metrics)
	_player_window.show()
	_update_player_screen_metrics()

## Recompute the physical scale (pixels-per-cm) for the screen currently hosting
## the player window: use a saved calibration if present, otherwise an estimate
## from the OS-reported DPI (and flag it as not calibrated). Feature 008.
func _update_player_screen_metrics() -> void:
	var screen := _player_window.current_screen
	_player_screen_key = ScreenCalibrationStore.screen_key(screen)
	# The player map area fills the window (see player_window.tscn), so the
	# window size is the on-screen pixel size the preview needs to frame.
	var size := Vector2(_player_window.size)
	Session.player_viewport_px = size
	# Feature 012: make the preview a faithful scaled copy of the player window —
	# same aspect ratio (letterboxed) and a resolution readout for the master.
	if size.x > 0.0 and size.y > 0.0:
		_preview_aspect.ratio = size.x / size.y
		_player_resolution_label.text = "%d×%d" % [int(size.x), int(size.y)]
	else:
		_preview_aspect.ratio = PREVIEW_FALLBACK_RATIO
		_player_resolution_label.text = "—"
	var saved := ScreenCalibrationStore.get_for(_player_screen_key)
	if not saved.is_empty():
		Session.set_player_screen_metrics(float(saved[ScreenCalibrationStore.KEY_PPCM]), true)
	else:
		var dpi := DisplayServer.screen_get_dpi(screen)
		var estimated := dpi / MapView.CM_PER_INCH
		Session.set_player_screen_metrics(estimated, false)
	# The aspect change resizes the preview viewport; reframe once the letterbox
	# layout has settled so the framed region stays correct (feature 012).
	_preview_map_view.refresh_render.call_deferred()

# --- File menu ---

func _setup_file_menu() -> void:
	# Keyboard accelerators for File menu items (ids 0-4).
	_file_menu.set_item_accelerator(0, KEY_MASK_CTRL | KEY_N)
	_file_menu.set_item_accelerator(1, KEY_MASK_CTRL | KEY_O)
	_file_menu.set_item_accelerator(2, KEY_MASK_CTRL | KEY_S)
	_file_menu.set_item_accelerator(3, KEY_MASK_CTRL | KEY_S | KEY_MASK_SHIFT)
	_file_menu.id_pressed.connect(_on_file_menu_id_pressed)
	_save_file_dialog.file_selected.connect(_on_save_path_selected)
	_open_file_dialog.file_selected.connect(_on_open_path_selected)

func _on_file_menu_id_pressed(id: int) -> void:
	match id:
		0: _on_file_new()
		1: _on_file_open()
		2: _on_file_save()
		3: _on_file_save_as()
		4: _on_file_exit()

func _on_file_new() -> void:
	_confirm_discard_changes(Session.new_project)

func _on_file_open() -> void:
	_confirm_discard_changes(func() -> void: _open_file_dialog.popup_centered())

func _on_file_save() -> void:
	if Session.project_path != "":
		_do_save(Session.project_path)
	else:
		_on_file_save_as()

func _on_file_save_as() -> void:
	_save_file_dialog.popup_centered()

func _on_file_exit() -> void:
	_confirm_discard_changes(func() -> void: get_tree().quit())

func _on_window_close_requested() -> void:
	_confirm_discard_changes(func() -> void: get_tree().quit())

func _on_save_path_selected(path: String) -> void:
	_do_save(path)

func _on_open_path_selected(path: String) -> void:
	Session.load_project(path)
	if Session.project_path == "":
		_show_error("Failed to load project. Check the console for details.")

func _do_save(path: String) -> void:
	Session.save_project(path)
	if Session.is_dirty:
		_show_error("Failed to save project. Check the console for details.")

func _confirm_discard_changes(on_confirmed: Callable) -> void:
	if not Session.is_dirty:
		on_confirmed.call()
		return
	_on_discard_confirmed = on_confirmed
	_discard_dialog.confirmed.connect(_execute_discard, CONNECT_ONE_SHOT)
	_discard_dialog.popup_centered()

func _execute_discard() -> void:
	_on_discard_confirmed.call()

func _show_error(message: String) -> void:
	_error_dialog.dialog_text = message
	_error_dialog.popup_centered()

# --- Audio ---

func _setup_audio() -> void:
	if Session.audio_tracks.is_empty():
		_ensure_audio_dir()
		Session.audio_tracks = AudioTrackData.make_from_directory(
				_working_dir.path_join("audio"))
	_rebuild_audio()
	_add_track_btn.pressed.connect(func() -> void:
		_audio_track_file_dialog.current_dir = _working_dir.path_join("audio")
		_audio_track_file_dialog.popup_centered())
	_audio_track_file_dialog.file_selected.connect(_on_audio_track_selected)

func _on_audio_track_selected(path: String) -> void:
	var track := AudioTrackData.new()
	track.label = path.get_file().get_basename()
	track.audio_path = path
	Session.audio_tracks.append(track)
	Session.mark_dirty()
	_rebuild_audio()

func _rebuild_audio() -> void:
	_stop_all_audio()
	for child in get_children():
		if child is AudioStreamPlayer:
			child.queue_free()
	_audio_players.clear()
	_audio_panel.setup(Session.audio_tracks)
	for track in Session.audio_tracks:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_audio_players[track] = player
		player.finished.connect(_on_audio_finished.bind(track))
	_audio_panel.track_toggled.connect(_on_track_toggled)
	_audio_panel.volume_changed.connect(_on_volume_changed)
	_audio_panel.track_removed.connect(_on_audio_track_removed)

func _on_audio_track_removed(track: AudioTrackData) -> void:
	var player := _audio_players.get(track) as AudioStreamPlayer
	if player:
		player.stop()
		player.queue_free()
	_audio_players.erase(track)
	Session.audio_tracks.erase(track)
	Session.mark_dirty()
	_rebuild_audio()

func _stop_all_audio() -> void:
	for track in _audio_players:
		var player := _audio_players[track] as AudioStreamPlayer
		if player:
			player.stop()

func _on_track_toggled(track: AudioTrackData) -> void:
	var player := _audio_players.get(track) as AudioStreamPlayer
	if player == null:
		return
	if track.is_playing:
		if track.audio_path == "":
			push_warning("AudioTrack '%s' has no audio_path — skipping playback" % track.label)
			return
		if player.stream == null:
			var stream: AudioStream
			if track.audio_path.begins_with("res://"):
				stream = load(track.audio_path)
			elif track.audio_path.get_extension().to_lower() == "ogg":
				stream = AudioStreamOggVorbis.load_from_file(track.audio_path)
			elif track.audio_path.get_extension().to_lower() == "wav":
				stream = AudioStreamWAV.load_from_file(track.audio_path)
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
	player.volume_db = -80.0 if value <= 0.0 else linear_to_db(value)

func _on_audio_finished(track: AudioTrackData) -> void:
	if track.is_playing:
		var player := _audio_players.get(track) as AudioStreamPlayer
		if player:
			player.play()

# --- Working directory ---

func _resolve_working_dir() -> String:
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://")
	return OS.get_executable_path().get_base_dir()

func _ensure_audio_dir() -> void:
	var audio_path := _working_dir.path_join("audio")
	if not DirAccess.dir_exists_absolute(audio_path):
		DirAccess.make_dir_recursive_absolute(audio_path)

# --- Player preview zoom ---

func _player_map_is_combat() -> bool:
	var idx := Session.player_map_index
	if idx < 0 or idx >= Session.maps.size():
		return false
	return int(Session.maps[idx].map_type) == MapData.MapType.COMBAT

func _on_preview_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_preview_panning = mb.pressed
			get_viewport().set_input_as_handled()
		elif mb.pressed and not _player_map_is_combat():
			# Free zoom is scenic and applies to ambient maps only; a combat map's
			# scale is fixed by physical calibration (feature 008).
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				Session.set_player_zoom(Session.player_zoom_factor * MapView.ZOOM_STEP)
				get_viewport().set_input_as_handled()
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				Session.set_player_zoom(Session.player_zoom_factor / MapView.ZOOM_STEP)
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _preview_panning:
		var mm := event as InputEventMouseMotion
		var map_size := _preview_map_view.map_size_px
		if map_size != Vector2.ZERO and _preview_map_view.scale.x > 0.0:
			# The preview shows rotated content; map the screen delta back into map
			# space with the inverse rotation before converting to a pan (feature 011).
			var rel := mm.relative.rotated(-_player_map_rotation_rad())
			var delta_norm := rel / (_preview_map_view.scale.x * map_size)
			Session.set_player_pan(Session.player_view_center - delta_norm)
		get_viewport().set_input_as_handled()

func _player_map_rotation_rad() -> float:
	var idx := Session.player_map_index
	if idx < 0 or idx >= Session.maps.size():
		return 0.0
	return deg_to_rad(Session.maps[idx].rotation_degrees)

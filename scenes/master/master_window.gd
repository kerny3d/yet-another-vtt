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

@onready var _app_icon: TextureRect = $VBox/TopBar/AppIcon
@onready var _brush_btn: Button = $VBox/TopBar/ToolGroup/Tools/BrushButton
@onready var _area_btn: Button = $VBox/TopBar/ToolGroup/Tools/AreaButton
@onready var _mode_group: Control = $VBox/TopBar/ModeGroup
@onready var _cover_btn: Button = $VBox/TopBar/ModeGroup/Modes/CoverButton
@onready var _reveal_btn: Button = $VBox/TopBar/ModeGroup/Modes/RevealButton
@onready var _session_label: Label = $VBox/TopBar/SessionLabel
@onready var _dirty_dot: Label = $VBox/TopBar/DirtyDot
@onready var _map_header: HBoxContainer = $VBox/Workspace/LeftPanel/MapHeader
@onready var _add_map_btn: Button = $VBox/Workspace/LeftPanel/MapHeader/AddMapButton
@onready var _add_map_menu: MenuButton = $VBox/Workspace/LeftPanel/MapHeader/AddMapMenu
@onready var _map_rows: VBoxContainer = $VBox/Workspace/LeftPanel/MapScroll/MapRows
@onready var _map_list_label: Label = $VBox/Workspace/LeftPanel/MapHeader/MapListLabel
@onready var _menu_bar: MenuBar = $VBox/TopBar/MenuBar
@onready var _top_bar: HBoxContainer = $VBox/TopBar
@onready var _workspace_split: HSplitContainer = $VBox/Workspace
@onready var _inner_split: HSplitContainer = $VBox/Workspace/InnerSplit
@onready var _right_panel_tabs: TabContainer = $VBox/Workspace/InnerSplit/SidePanel/RightPanelTabs
@onready var _master_map_view: MapView = $VBox/Workspace/InnerSplit/MapContainer/SubViewport/MapView
@onready var _map_container: Control = $VBox/Workspace/InnerSplit/MapContainer
@onready var _preview_aspect: AspectRatioContainer = $VBox/Workspace/InnerSplit/SidePanel/PreviewAspect
@onready var _preview_container: SubViewportContainer = $VBox/Workspace/InnerSplit/SidePanel/PreviewAspect/PlayerPreviewContainer
@onready var _preview_map_view: MapView = $VBox/Workspace/InnerSplit/SidePanel/PreviewAspect/PlayerPreviewContainer/PreviewViewport/PreviewMapView
@onready var _player_resolution_label: Label = $VBox/Workspace/InnerSplit/SidePanel/PlayerResolutionLabel
@onready var _center_players_button: Button = $VBox/Workspace/InnerSplit/SidePanel/CenterPlayersButton
@onready var _audio_panel: AudioPanel = $VBox/Workspace/InnerSplit/SidePanel/RightPanelTabs/Audio/AudioPanel
@onready var _add_track_btn: Button = $VBox/Workspace/InnerSplit/SidePanel/RightPanelTabs/Audio/AddTrackButton
@onready var _offset_x_spin: SpinBox = $VBox/Workspace/InnerSplit/SidePanel/RightPanelTabs/Grid/GridSettingsPanel/OffsetXSpinBox
@onready var _offset_y_spin: SpinBox = $VBox/Workspace/InnerSplit/SidePanel/RightPanelTabs/Grid/GridSettingsPanel/OffsetYSpinBox
@onready var _cell_px_spin: SpinBox = $VBox/Workspace/InnerSplit/SidePanel/RightPanelTabs/Grid/GridSettingsPanel/CellSizeSpinBox
@onready var _map_type_option: OptionButton = $VBox/Workspace/InnerSplit/SidePanel/RightPanelTabs/Grid/GridSettingsPanel/MapTypeOption
@onready var _rotation_option: OptionButton = $VBox/Workspace/InnerSplit/SidePanel/RightPanelTabs/Grid/GridSettingsPanel/RotationOption
@onready var _calib_status_label: Label = $VBox/Workspace/InnerSplit/SidePanel/RightPanelTabs/Calibration/CalibrationStatusLabel
@onready var _calib_show_reference_btn: CheckButton = $VBox/Workspace/InnerSplit/SidePanel/RightPanelTabs/Calibration/ShowReferenceButton
@onready var _calib_ppcm_spin: SpinBox = $VBox/Workspace/InnerSplit/SidePanel/RightPanelTabs/Calibration/PpcmRow/PpcmSpinBox
@onready var _calib_save_btn: Button = $VBox/Workspace/InnerSplit/SidePanel/RightPanelTabs/Calibration/SaveCalibrationButton
@onready var _enemy_name_edit: LineEdit = $VBox/Workspace/InnerSplit/SidePanel/RightPanelTabs/Enemies/AddEnemyRow/EnemyNameEdit
@onready var _enemy_size_spin: SpinBox = $VBox/Workspace/InnerSplit/SidePanel/RightPanelTabs/Enemies/AddEnemyRow/EnemySizeSpin
@onready var _add_enemy_btn: Button = $VBox/Workspace/InnerSplit/SidePanel/RightPanelTabs/Enemies/AddEnemyRow/AddEnemyButton
@onready var _enemy_hidden_btn: Button = $VBox/Workspace/InnerSplit/SidePanel/RightPanelTabs/Enemies/AddEnemyRow/EnemyHiddenButton
@onready var _enemy_list_vbox: VBoxContainer = $VBox/Workspace/InnerSplit/SidePanel/RightPanelTabs/Enemies/EnemyScroll/EnemyListVBox
@onready var _player_list_vbox: VBoxContainer = $VBox/Workspace/InnerSplit/SidePanel/RightPanelTabs/Players/PlayerScrollContainer/PlayerListVBox
@onready var _add_player_btn: Button = $VBox/Workspace/InnerSplit/SidePanel/RightPanelTabs/Players/AddPlayerButton
@onready var _file_menu: PopupMenu = $VBox/TopBar/MenuBar/FileMenu
@onready var _map_file_dialog: FileDialog = $MapFileDialog
@onready var _save_file_dialog: FileDialog = $SaveFileDialog
@onready var _open_file_dialog: FileDialog = $OpenFileDialog
@onready var _uvtt_file_dialog: FileDialog = $UvttFileDialog
@onready var _token_picker_dialog: AcceptDialog = $TokenPickerDialog
@onready var _picker_grid: GridContainer = $TokenPickerDialog/PickerScroll/PickerGrid
@onready var _credits_dialog: AcceptDialog = $CreditsDialog
@onready var _credits_text: Label = $CreditsDialog/CreditsText
@onready var _tab_rename_dialog: AcceptDialog = $TabRenameDialog
@onready var _tab_rename_edit: LineEdit = $TabRenameDialog/TabRenameEdit
@onready var _remove_map_dialog: ConfirmationDialog = $RemoveMapDialog
@onready var _discard_dialog: ConfirmationDialog = $DiscardDialog
@onready var _error_dialog: AcceptDialog = $ErrorDialog
@onready var _player_name_dialog: AcceptDialog = $PlayerNameDialog
@onready var _player_name_edit: LineEdit = $PlayerNameDialog/PlayerAddVBox/PlayerNameEdit
@onready var _player_token_path_label: Label = $PlayerNameDialog/PlayerAddVBox/PlayerTokenRow/PlayerTokenPathLabel
@onready var _player_token_browse_btn: Button = $PlayerNameDialog/PlayerAddVBox/PlayerTokenRow/PlayerTokenBrowseBtn
@onready var _player_icon_name: Label = $PlayerNameDialog/PlayerAddVBox/PlayerIconRow/PlayerIconName
@onready var _player_icon_btn: Button = $PlayerNameDialog/PlayerAddVBox/PlayerIconRow/PlayerIconButton
@onready var _player_token_file_dialog: FileDialog = $PlayerTokenFileDialog
@onready var _remove_player_dialog: ConfirmationDialog = $RemovePlayerDialog
@onready var _audio_track_file_dialog: FileDialog = $AudioTrackFileDialog
@onready var _player_window: Window = $PlayerWindow

var _rename_tab_index: int = -1
var _audio_players: Dictionary = {}
var _player_window_content: PlayerWindowContent = null
var _on_discard_confirmed: Callable

# Tracks UI row nodes per player for dynamic updates (e.g. Place button visibility).
var _player_rows: Dictionary = {}  # PlayerData → {row: Control}

# Prevents spurious set_player_map calls: Godot 4 emits item_selected(0) on first add_item.
## Index of the map being aligned, or -1. While it is set, aligning owns the
## window and every other control is disabled (feature 020).
var _align_map_index: int = -1

## Icons the add forms will give the next enemy and the next player (021).
var _new_enemy_icon: String = ""
## Feature 033: the attitude the next NPC is created with, and its switch.
var _new_enemy_attitude := "hostile"
var _new_enemy_color := Color(0.75, 0.15, 0.15)
var _new_enemy_mini: TokenSwatch = null
var _new_player_icon: String = ""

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

## Master workspace layout (feature 016): panel minimum widths, default split
## offsets, and default window size. Persisted per machine via UILayoutStore.
const LEFT_PANEL_MIN_WIDTH := 160
const SIDE_PANEL_MIN_WIDTH := 240
const MAP_MIN_WIDTH := 240
const DEFAULT_LEFT_SPLIT := 180
const DEFAULT_INNER_SPLIT := -280   # negative = offset from the right edge (side panel width)
const DEFAULT_WINDOW_SIZE := Vector2i(1280, 800)
const MIN_WINDOW_SIZE := Vector2i(800, 600)

const MAP_FORGE_SCENE := preload("res://scenes/forge/map_forge.tscn")
## File menu id of the Map Forge entry, as declared in master_window.tscn.
const MENU_ID_MAP_FORGE := 5
## File menu id of the auto-save switch (feature 029).
const MENU_ID_AUTOSAVE := 9
var _autosave_timer: Timer = null
## An auto-save that failed is reported once, not every minute.
var _autosave_failed := false
var _forge_window: Window = null

## Resizing a window fires a burst of size_changed signals; wait for the master to
## settle before writing the layout file.
const LAYOUT_SAVE_DEBOUNCE := 0.4

var _layout_save_timer: Timer = null
## True while _apply_saved_layout is writing the window geometry, so restoring a
## layout never counts as the master choosing a new one.
var _restoring_layout: bool = false

func _ready() -> void:
	LocaleStore.apply_saved()
	_working_dir = _resolve_working_dir()
	_setup_theme()
	# Before the layout: it restores the active tab, which may be this one.
	_setup_dice_panel()
	_setup_layout()
	_setup_toolbar()
	_setup_map_management()
	_setup_grid_spinboxes()
	_setup_calibration_panel()
	_setup_enemy_panel()
	_setup_file_menu()
	_setup_player_panel()
	_setup_player_window()
	_setup_dice_preview()
	_setup_audio()
	_setup_session_signals()
	_tab_rename_dialog.confirmed.connect(_on_tab_rename_confirmed)
	Session.player_map_changed.connect(_on_player_map_changed)
	_preview_container.gui_input.connect(_on_preview_gui_input)
	_setup_center_players()
	_setup_language_menu()
	_setup_measuring()
	_setup_time_of_day()
	_retranslate()
	get_window().grab_focus()
	# Intercept window close button; app won't quit until we call get_tree().quit().
	get_tree().auto_accept_quit = false
	_setup_autosave()
	_reopen_last_project.call_deferred()

# --- Time of day (feature 031) ---

var _time_buttons := {}

## Four buttons in the top bar, one per hour, for the map being edited: a
## radio, like the fog mode. The players' screen follows at once.
# --- Area and ruler (features 040-044) ---

const AREA_MENU_CLEAR := 0
const ICON_AREA_PREVIEW := preload("res://assets/ui/tabler/circle-dashed.svg")
var _area_menu: MenuButton = null
var _area_metres := 0

var _diagonal_option: OptionButton = null
const ICON_RULER := preload("res://assets/ui/tabler/ruler-2.svg")
var _ruler_btn: Button = null
var _ruler_armed := false

## Feature 041: the Ruler is a tool like the fog brushes - arming one disarms
## the others - and a drag with it measures.
func _set_ruler_armed(on: bool) -> void:
	if on and _align_map_index >= 0:
		on = false
	_ruler_armed = on
	if on and _fog_tool != FogToolModel.Tool.NONE:
		_select_tool(FogToolModel.Tool.NONE)
	if _ruler_btn:
		_ruler_btn.set_pressed_no_signal(on)
	_master_map_view.ruler_mode = on
	if not _master_map_view.is_placing():
		_map_container.mouse_default_cursor_shape = Control.CURSOR_CROSS if on else Control.CURSOR_ARROW
var _diagonal_label: Label = null

func _setup_measuring() -> void:
	var bar := _mode_group.get_parent()
	_area_menu = MenuButton.new()
	_area_menu.name = "AreaMenu"
	_area_menu.icon = ICON_AREA_PREVIEW
	_area_menu.flat = true
	_area_menu.theme_type_variation = &"ToolButton"
	_area_menu.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(_area_menu)
	bar.move_child(_area_menu, _mode_group.get_index() + 1)
	_fill_area_menu()
	_area_menu.get_popup().id_pressed.connect(_on_area_menu)
	Session.area_changed.connect(_fill_area_menu)
	_ruler_btn = Button.new()
	_ruler_btn.name = "RulerButton"
	_ruler_btn.icon = ICON_RULER
	_ruler_btn.toggle_mode = true
	_ruler_btn.focus_mode = Control.FOCUS_NONE
	_ruler_btn.theme_type_variation = &"ToolButton"
	_ruler_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(_ruler_btn)
	bar.move_child(_ruler_btn, _area_menu.get_index() + 1)
	_ruler_btn.toggled.connect(_set_ruler_armed)
	_ruler_btn.tooltip_text = _ruler_tooltip()
	_setup_undo(bar)
	_setup_diagonal_option()

# --- Undo and redo (feature 052) ---

var _undo_btn: Button = null
var _redo_btn: Button = null

## Two buttons ahead of the fog tools; Ctrl+Z and Ctrl+Y do the same.
func _setup_undo(bar: Node) -> void:
	_undo_btn = _history_button("UndoButton", ICON_UNDO, Session.undo)
	_redo_btn = _history_button("RedoButton", ICON_REDO, Session.redo)
	var at := _brush_btn.get_parent().get_parent().get_index()
	bar.add_child(_undo_btn)
	bar.move_child(_undo_btn, at)
	bar.add_child(_redo_btn)
	bar.move_child(_redo_btn, at + 1)
	Session.history.changed.connect(_sync_undo)
	_sync_undo()

func _history_button(node_name: String, icon: Texture2D, action: Callable) -> Button:
	var button := Button.new()
	button.name = node_name
	button.icon = icon
	button.focus_mode = Control.FOCUS_NONE
	button.theme_type_variation = &"ToolButton"
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(func() -> void: action.call())
	return button

func _sync_undo() -> void:
	if _undo_btn == null:
		return
	var history := Session.history
	_undo_btn.disabled = not history.can_undo()
	_redo_btn.disabled = not history.can_redo()
	_undo_btn.tooltip_text = tr("Undo (Ctrl+Z): %s") % history.undo_label() if history.can_undo() else tr("Undo (Ctrl+Z)")
	_redo_btn.tooltip_text = tr("Redo (Ctrl+Y): %s") % history.redo_label() if history.can_redo() else tr("Redo (Ctrl+Y)")

func _ruler_tooltip() -> String:
	return tr("Ruler (M): drag from a cell or a token. Drag its tip to change it, right click it to remove it")

func _fill_area_menu() -> void:
	var menu := _area_menu.get_popup()
	menu.clear()
	for metres in AreaOfEffect.SIZES_M:
		menu.add_item(tr("%d m (%d cells)") % [metres, int(metres / AreaOfEffect.CELL_M)], metres)
	menu.add_separator()
	menu.add_item(tr("Remove the range or area"), AREA_MENU_CLEAR)
	menu.set_item_disabled(menu.get_item_index(AREA_MENU_CLEAR), Session.area.is_empty())
	_area_menu.tooltip_text = tr("Range or area of an attack, for master and players. Drag its handle to move it, right click it to remove it")

func _on_area_menu(id: int) -> void:
	if id == AREA_MENU_CLEAR:
		Session.clear_area()
		return
	_area_metres = id
	_begin_pick(tr("Click a PC or NPC for its range, or a cell for the area of an attack\nRight click or Esc to cancel"),
		1, _pick_area_origin, null)

## A token under the click gives its range, an empty cell an area centred there.
func _pick_area_origin(cell: Vector2i) -> bool:
	var mi := Session.master_map_index
	var map := Session.current_map()
	if map == null:
		return false
	var enemies := map.enemies.duplicate()
	enemies.reverse()
	for enemy in enemies:
		if Rect2i(enemy.cell, Vector2i(enemy.size, enemy.size)).has_point(cell):
			Session.set_area_on_enemy(enemy, _area_metres)
			return true
	for player in Session.players:
		if player.positions.get(map.map_id) == cell:
			Session.set_area_on_player(player, mi, _area_metres)
			return true
	Session.set_area_at_cell(mi, cell, _area_metres)
	return true

## The group's rule for diagonals, in the Grid panel: it belongs to the project.
func _setup_diagonal_option() -> void:
	# Feature 049: the group plays alternating diagonals; the choice is hidden.
	if not FeatureFlags.diagonal_rule_choice():
		return
	var grid := _map_type_option.get_parent()
	_diagonal_label = Label.new()
	grid.add_child(_diagonal_label)
	_diagonal_option = OptionButton.new()
	_diagonal_option.name = "DiagonalOption"
	grid.add_child(_diagonal_option)
	for rule in AreaOfEffect.RULES:
		_diagonal_option.add_item(AreaOfEffect.rule_label(rule))
	_diagonal_option.item_selected.connect(func(index: int) -> void:
		Session.set_diagonal_rule(AreaOfEffect.RULES[index]))
	Session.diagonal_rule_changed.connect(_sync_diagonal_option)
	Session.project_loaded.connect(_sync_diagonal_option)
	_sync_diagonal_option()

func _sync_diagonal_option() -> void:
	if _diagonal_option == null:
		return
	_diagonal_label.text = tr("Diagonals:")
	for i in AreaOfEffect.RULES.size():
		_diagonal_option.set_item_text(i, AreaOfEffect.rule_label(AreaOfEffect.RULES[i]))
	_diagonal_option.select(AreaOfEffect.RULES.find(Session.diagonal_rule))

func _setup_time_of_day() -> void:
	var group := PanelContainer.new()
	group.name = "TimeGroup"
	group.theme_type_variation = &"Segment"
	group.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var row := HBoxContainer.new()
	group.add_child(row)
	for hour in TimeOfDay.NAMES:
		var button := Button.new()
		button.name = "%sButton" % hour.capitalize()
		button.theme_type_variation = &"ToolButton"
		button.toggle_mode = true
		button.icon = load("res://assets/ui/time/%s.svg" % hour)
		button.pressed.connect(func() -> void:
			if Session.master_map_index >= 0:
				Session.set_time_of_day(Session.master_map_index, hour)
			_sync_time_buttons())
		row.add_child(button)
		_time_buttons[hour] = button
	var separator := VSeparator.new()
	var bar := _mode_group.get_parent()
	bar.add_child(separator)
	bar.move_child(separator, _mode_group.get_index() + 1)
	bar.add_child(group)
	bar.move_child(group, separator.get_index() + 1)
	Session.map_time_changed.connect(func(_index: int, _hour: String) -> void: _sync_time_buttons())
	Session.master_map_switched.connect(func(_index: int, _map: MapData) -> void: _sync_time_buttons())
	_sync_time_buttons()

func _sync_time_buttons() -> void:
	var map := Session.current_map()
	for hour in _time_buttons:
		var button: Button = _time_buttons[hour]
		button.disabled = map == null
		button.set_pressed_no_signal(map != null and map.time_of_day == hour)

# --- Auto-save and the last project (feature 029) ---

func _setup_autosave() -> void:
	_autosave_timer = Timer.new()
	_autosave_timer.wait_time = SessionPrefs.AUTOSAVE_SECONDS
	_autosave_timer.timeout.connect(Session.autosave)
	Session.autosave_finished.connect(_on_autosave_finished)
	add_child(_autosave_timer)
	_set_autosave(SessionPrefs.autosave())
	# Whatever was last opened or saved is what opens next time.
	Session.project_saved.connect(func(path: String) -> void: SessionPrefs.set_last_project(path))
	Session.project_loaded.connect(func() -> void: SessionPrefs.set_last_project(Session.project_path))
	Session.project_loaded.connect(_warn_missing_assets)

func _set_autosave(on: bool) -> void:
	SessionPrefs.set_autosave(on)
	var index := _file_menu.get_item_index(MENU_ID_AUTOSAVE)
	if index >= 0:
		_file_menu.set_item_checked(index, on)
		_file_menu.set_item_tooltip(index, tr("Save the project by itself every minute when it has changed"))
	if on:
		_autosave_timer.start()
	else:
		_autosave_timer.stop()

func _on_autosave_finished(err: String) -> void:
	if err == "":
		_autosave_failed = false
	elif not _autosave_failed:
		_autosave_failed = true
		_show_error(tr("Auto-save failed: the previous file was not touched.\n\n%s") % err)

## Feature 051: what the project file should hold and does not is said on
## opening, not found out at the table.
func _warn_missing_assets() -> void:
	if Session.missing_assets.is_empty():
		return
	_show_message(tr("Incomplete project"),
		ProjectFile.missing_message(Session.project_path, Session.missing_assets))

## Start where the master left off: the project last opened or saved.
func _reopen_last_project() -> void:
	var path := SessionPrefs.last_project()
	if path == "" or not Session.maps.is_empty() or Session.project_path != "":
		return
	if not FileAccess.file_exists(path):
		# Moved or deleted since: forget it rather than complain at every start.
		SessionPrefs.set_last_project("")
		return
	var err := Session.load_project(path)
	if err != "":
		# Said once: the next start opens empty instead of failing again.
		SessionPrefs.set_last_project("")
		_show_error(tr("Could not reopen the last project '%s'.\n\n%s") % [path.get_file(), err])

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_on_window_close_requested()
	# Also sent on entering the tree and by apply_saved() in _ready, before the
	# texts below exist: the language menu is built last, so it marks the end.
	elif what == NOTIFICATION_TRANSLATION_CHANGED and _language_menu != null:
		_retranslate()

# --- Language (feature 023) ---
#
# Texts set in the scene follow a language switch by themselves. The ones set
# here in code are set again by _retranslate(), which is the single place that
# knows them all - so a new text built in code belongs here too, or it keeps
# the language it was built in.

const MENU_ID_EXIT := 4
const MENU_ID_LANGUAGE := 8
var _language_menu: PopupMenu = null

## "File > Language", just above Exit.
func _setup_language_menu() -> void:
	_language_menu = PopupMenu.new()
	_language_menu.name = "LanguageMenu"
	_language_menu.about_to_popup.connect(func() -> void:
		_language_menu.clear()
		var current := TranslationServer.get_locale()
		for locale in LocaleStore.available():
			var id := _language_menu.item_count
			_language_menu.add_radio_check_item(LocaleStore.language_name(locale), id)
			_language_menu.set_item_metadata(id, locale)
			_language_menu.set_item_checked(id, current.begins_with(locale)))
	_language_menu.id_pressed.connect(func(id: int) -> void:
		LocaleStore.choose(str(_language_menu.get_item_metadata(_language_menu.get_item_index(id)))))
	# Language names are written in their own language: never translated.
	_language_menu.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var exit_index := _file_menu.get_item_index(MENU_ID_EXIT)
	_file_menu.remove_item(exit_index)
	_file_menu.add_submenu_node_item(tr("Language"), _language_menu, MENU_ID_LANGUAGE)
	_file_menu.add_separator()
	_file_menu.add_item(tr("Exit"), MENU_ID_EXIT)

# --- Dice (feature 024) ---

func _setup_dice_panel() -> void:
	var panel := DicePanel.new()
	panel.name = "Dice"
	_right_panel_tabs.add_child(panel)

## The public dice roll on the players' screen; the preview shows the same
## picture on top of its copy of the map, so the master sees them land.
func _setup_dice_preview() -> void:
	var overlay := TextureRect.new()
	overlay.name = "DicePreview"
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	overlay.stretch_mode = TextureRect.STRETCH_SCALE
	overlay.texture = _player_window_content.dice_tray().texture()
	# Same box as the preview: the aspect container lays out every child alike.
	_preview_aspect.add_child(overlay)

func _retranslate() -> void:
	if _ruler_btn:
		_ruler_btn.tooltip_text = _ruler_tooltip()
	if _area_menu:
		_fill_area_menu()
	_sync_undo()
	_sync_diagonal_option()
	_brush_btn.tooltip_text = tr("Brush on the fog\nP covers, E reveals - hold Alt to invert")
	_area_btn.tooltip_text = tr("Area on the fog\nA covers, R reveals - hold Alt to invert")
	for hour in _time_buttons:
		(_time_buttons[hour] as Button).tooltip_text = tr("Time of day: %s") % TimeOfDay.label(hour)
	_cover_btn.tooltip_text = tr("The tools cover with fog")
	_reveal_btn.tooltip_text = tr("The tools reveal under the fog")
	# Tabs are named after their nodes, which stay in English.
	var tab_titles := {
		^"Audio": tr("Audio"), ^"Grid": tr("Grid"), ^"Players": tr("PCs"),
		^"Calibration": tr("Calibration"), ^"Enemies": tr("NPCs"), ^"Dice": tr("Dice"),
	}
	for node_path in tab_titles:
		var tab := _right_panel_tabs.get_node_or_null(node_path) as Control
		if tab != null:
			_right_panel_tabs.set_tab_title(_right_panel_tabs.get_tab_idx_from_control(tab), tab_titles[node_path])
	var add_menu := _add_map_menu.get_popup()
	add_menu.set_item_text(add_menu.get_item_index(0), tr("From image..."))
	add_menu.set_item_text(add_menu.get_item_index(1), tr("From Universal VTT (.uvtt)..."))
	_map_type_option.set_item_text(_map_type_option.get_item_index(MapData.MapType.COMBAT), tr("Combat"))
	_map_type_option.set_item_text(_map_type_option.get_item_index(MapData.MapType.AMBIENT), tr("Ambient"))
	_file_menu.set_item_text(_file_menu.get_item_index(MENU_ID_LANGUAGE), tr("Language"))
	_file_menu.set_item_text(_file_menu.get_item_index(MENU_ID_EXIT), tr("Exit"))
	_set_player_menu_title()
	_update_session_label()
	_update_calib_status()
	_rebuild_map_rows()
	_rebuild_enemy_list()
	if _new_enemy_mini:
		_new_enemy_mini.tooltip_text = tr("Colour, icon and attitude: click to change")
	_rebuild_player_rows()
	if _autosave_timer != null:
		_set_autosave(SessionPrefs.autosave())

# --- Layout & persistence (feature 016) ---

## Feature 037: the side panel in the order the table uses it.
const TAB_ORDER := ["Players", "Enemies", "Dice", "Audio", "Grid", "Calibration"]

func _order_tabs() -> void:
	var i := 0
	for tab_name in TAB_ORDER:
		var tab := _right_panel_tabs.get_node_or_null(NodePath(tab_name))
		if tab != null:
			_right_panel_tabs.move_child(tab, i)
			i += 1

func _setup_layout() -> void:
	_order_tabs()
	# Save whenever the master drags a divider or switches the side-panel tab; the
	# split containers enforce the per-panel minimum widths so panels never collapse.
	_workspace_split.dragged.connect(func(_offset: int) -> void: _save_layout())
	_inner_split.dragged.connect(func(_offset: int) -> void: _save_layout())
	_right_panel_tabs.tab_changed.connect(func(_tab: int) -> void: _save_layout())

	# Resizing or maximizing the window is a layout choice too, and it has to be
	# recorded as it happens: the close handler alone is not enough, because the
	# app can also be stopped from the editor, and then the master would come back
	# to a stale window size.
	_layout_save_timer = Timer.new()
	_layout_save_timer.one_shot = true
	_layout_save_timer.wait_time = LAYOUT_SAVE_DEBOUNCE
	_layout_save_timer.timeout.connect(_save_layout)
	add_child(_layout_save_timer)
	get_window().size_changed.connect(_on_window_geometry_changed)

	# Apply the saved layout after the containers have their initial sizes.
	call_deferred("_apply_saved_layout")

func _on_window_geometry_changed() -> void:
	if _restoring_layout or _layout_save_timer == null:
		return
	_layout_save_timer.start()

func _apply_saved_layout() -> void:
	var data := UILayoutStore.load_layout()
	var win := get_window()
	var scr_size := DisplayServer.screen_get_size(win.current_screen)
	var scr_pos := DisplayServer.screen_get_position(win.current_screen)
	_restoring_layout = true
	# Let the window manager enforce the minimum instead of only clamping what we
	# restore, so the master cannot drag the window below a usable size either.
	win.min_size = MIN_WINDOW_SIZE
	if bool(data.get("window_maximized", false)):
		# A maximized window owns its own geometry; forcing a size here would
		# un-maximize it.
		win.mode = Window.MODE_MAXIMIZED
	else:
		# Window size, clamped to a minimum and to the current screen.
		if data.has("window_size"):
			var sz: Vector2i = data["window_size"]
			win.size = Vector2i(
				clampi(sz.x, MIN_WINDOW_SIZE.x, scr_size.x),
				clampi(sz.y, MIN_WINDOW_SIZE.y, scr_size.y))
		# Window position, kept on the visible screen.
		if data.has("window_position"):
			var pos: Vector2i = data["window_position"]
			win.position = Vector2i(
				clampi(pos.x, scr_pos.x, scr_pos.x + maxi(0, scr_size.x - win.size.x)),
				clampi(pos.y, scr_pos.y, scr_pos.y + maxi(0, scr_size.y - win.size.y)))
	_restoring_layout = false
	# Split offsets (the containers further clamp to child minimums).
	_workspace_split.split_offset = int(data.get("left_split", DEFAULT_LEFT_SPLIT))
	_inner_split.split_offset = int(data.get("inner_split", DEFAULT_INNER_SPLIT))
	if data.get("active_tab") is String:
		var tab := _right_panel_tabs.get_node_or_null(NodePath(str(data["active_tab"]))) as Control
		if tab != null:
			_right_panel_tabs.current_tab = _right_panel_tabs.get_tab_idx_from_control(tab)

func _save_layout() -> void:
	if _workspace_split == null:
		return
	var win := get_window()
	var maximized := win.mode == Window.MODE_MAXIMIZED or win.mode == Window.MODE_FULLSCREEN
	var layout := {
		"left_split": _workspace_split.split_offset,
		"inner_split": _inner_split.split_offset,
		"active_tab": str(_right_panel_tabs.get_current_tab_control().name) if _right_panel_tabs.get_current_tab_control() else "",
		"window_maximized": maximized,
	}
	# While maximized the geometry belongs to the window manager, so keep the last
	# restored size instead of overwriting it with the screen-filling one.
	if not maximized:
		layout["window_size"] = win.size
		layout["window_position"] = win.position
	UILayoutStore.save_layout(layout)

# --- Dark compact theme (feature 016) ---

const _BG := AppTheme.BG
const _PANEL := AppTheme.PANEL
const _PANEL_HI := AppTheme.PANEL_HI
const _BORDER := AppTheme.BORDER
const _TEXT := AppTheme.TEXT
const _TEXT_DIM := AppTheme.TEXT_DIM
const _ACCENT := AppTheme.ACCENT

## Build and assign a dark, compact theme to the whole master window. Kept in one
## place so the (subjective) look is easy to iterate.
func _setup_theme() -> void:
	# Dark backdrop behind panels and splitter gutters.
	var bg := ColorRect.new()
	bg.color = _BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	move_child(bg, 0)

	theme = AppTheme.build()

# --- Fog tool buttons ---

const ICON_DICE := preload("res://assets/ui/tabler/dice-5.svg")
const ICON_BRUSH := preload("res://assets/ui/tabler/brush.svg")
const ICON_AREA := preload("res://assets/ui/tabler/square-dashed.svg")
const ICON_EYE := preload("res://assets/ui/tabler/eye.svg")
const ICON_PLUS := preload("res://assets/ui/tabler/plus.svg")
const ICON_DOTS := preload("res://assets/ui/tabler/dots.svg")
const ICON_CHEVRON := preload("res://assets/ui/tabler/chevron-down.svg")
const ICON_ALIGN := preload("res://assets/ui/tabler/grid-dots.svg")
const ICON_ROTATE := preload("res://assets/ui/tabler/rotate-clockwise.svg")
const ICON_RENAME := preload("res://assets/ui/tabler/pencil.svg")
const ICON_TRASH := preload("res://assets/ui/tabler/trash.svg")
const ICON_CHECK := preload("res://assets/ui/tabler/check.svg")
const ICON_EYE_OFF := preload("res://assets/ui/forge/eye-off.svg")
const ICON_UNDO := preload("res://assets/ui/forge/undo.svg")
const ICON_REDO := preload("res://assets/ui/forge/redo.svg")
const ICON_COPY := preload("res://assets/ui/tabler/copy.svg")
const ICON_SKULL := preload("res://assets/ui/tabler/skull.svg")
const ICON_PLACE := preload("res://assets/ui/tabler/map-pin.svg")
const ICON_PICTURE := preload("res://assets/ui/tabler/photo.svg")

## Fog is a tool plus a mode (see FogToolModel). At most one of brush and area
## is armed; with none, clicks drag tokens and a double click pings (035).
var _fog_tool: FogToolModel.Tool = FogToolModel.Tool.NONE
var _fog_mode: FogToolModel.Mode = FogToolModel.Mode.COVER

func _setup_toolbar() -> void:
	_app_icon.texture = ICON_DICE
	_app_icon.modulate = _ACCENT
	_brush_btn.icon = ICON_BRUSH
	_area_btn.icon = ICON_AREA
	_dirty_dot.add_theme_color_override("font_color", Color("e2a33c"))

	_brush_btn.toggled.connect(func(on: bool) -> void:
		_select_tool(FogToolModel.Tool.BRUSH if on else FogToolModel.Tool.NONE))
	_area_btn.toggled.connect(func(on: bool) -> void:
		_select_tool(FogToolModel.Tool.AREA if on else FogToolModel.Tool.NONE))
	# The mode is a radio: one of the two is always chosen.
	_cover_btn.toggled.connect(func(_on: bool) -> void: _set_fog_mode(FogToolModel.Mode.COVER))
	_reveal_btn.toggled.connect(func(_on: bool) -> void: _set_fog_mode(FogToolModel.Mode.REVEAL))

	Session.dirty_changed.connect(func(_dirty: bool) -> void: _update_session_label())
	Session.project_saved.connect(func(_path: String) -> void: _update_session_label())
	Session.project_loaded.connect(_update_session_label)
	Session.project_cleared.connect(_update_session_label)
	_update_session_label()

func _select_tool(tool: FogToolModel.Tool) -> void:
	if tool != FogToolModel.Tool.NONE:
		_set_ruler_armed(false)
	_fog_tool = tool
	_brush_btn.set_pressed_no_signal(tool == FogToolModel.Tool.BRUSH)
	_area_btn.set_pressed_no_signal(tool == FogToolModel.Tool.AREA)
	_apply_fog_tool()

func _set_fog_mode(mode: FogToolModel.Mode) -> void:
	_fog_mode = mode
	_cover_btn.set_pressed_no_signal(mode == FogToolModel.Mode.COVER)
	_reveal_btn.set_pressed_no_signal(mode == FogToolModel.Mode.REVEAL)
	_apply_fog_tool()

func _apply_fog_tool() -> void:
	if _align_map_index >= 0:
		return  # Aligning owns the view; no tool may arm itself underneath it.
	_master_map_view.active_fog_tool = FogToolModel.resolve(_fog_tool, _fog_mode)

## The old toolbar's single-key shortcuts, now each a tool and a mode. Pressing
## the one already in effect disarms it, as toggling the old button did. Keys
## typed into a text field never get here, so naming a player is safe.
func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if _align_map_index >= 0:
		# The whole window is locked while aligning; Esc is the keyboard way out.
		if key.physical_keycode == KEY_ESCAPE:
			_set_align_mode(false, _align_map_index)
			accept_event()
		return
	if key.physical_keycode == KEY_ESCAPE and _master_map_view.is_placing():
		_master_map_view.cancel_placement()
		accept_event()
		return
	if key.physical_keycode == KEY_ESCAPE and not Session.ruler.is_empty():
		Session.clear_ruler()
		accept_event()
		return
	if key.physical_keycode == KEY_ESCAPE and not Session.area.is_empty():
		Session.clear_area()
		accept_event()
		return
	# By letter, not by position: Z and Y trade places on some keyboards.
	if key.is_command_or_control_pressed() and not key.alt_pressed and key.keycode in [KEY_Z, KEY_Y]:
		if key.keycode == KEY_Y or key.shift_pressed:
			Session.redo()
		else:
			Session.undo()
		accept_event()
		return
	if key.ctrl_pressed or key.alt_pressed or key.meta_pressed or key.shift_pressed:
		return
	if key.physical_keycode == KEY_M:
		_set_ruler_armed(not _ruler_armed)
		accept_event()
		return
	var choice := FogToolModel.shortcut(key.physical_keycode)
	if choice.is_empty():
		return
	if _fog_tool == choice[0] and _fog_mode == choice[1]:
		_select_tool(FogToolModel.Tool.NONE)
	else:
		_set_fog_mode(choice[1])
		_select_tool(choice[0])
	accept_event()

func _update_session_label() -> void:
	var name := Session.project_path.get_file().get_basename() if Session.project_path != "" else tr("New project")
	_session_label.text = name
	_session_label.tooltip_text = Session.project_path if Session.project_path != "" else tr("Not saved yet")
	_dirty_dot.visible = Session.is_dirty

# --- Map management ---

func _setup_map_management() -> void:
	# Every map control lives in this panel (feature 022): adding in its header,
	# everything about one map on that map's row.
	_add_map_btn.icon = ICON_PLUS
	_add_map_btn.pressed.connect(func() -> void: _map_file_dialog.popup_centered())
	_add_map_menu.icon = ICON_CHEVRON
	# "+" and its arrow read as one split button.
	_map_header.add_theme_constant_override("separation", 1)
	var add_menu := _add_map_menu.get_popup()
	add_menu.add_icon_item(ICON_PLUS, tr("From image..."), 0)
	add_menu.add_icon_item(ICON_PLUS, tr("From Universal VTT (.uvtt)..."), 1)
	add_menu.id_pressed.connect(func(id: int) -> void:
		if id == 0:
			_map_file_dialog.popup_centered()
		else:
			_on_file_import_uvtt())
	_map_file_dialog.current_dir = _working_dir.path_join("maps")
	_map_file_dialog.file_selected.connect(func(path: String) -> void:
		var map := MapData.new()
		map.image_path = path
		map.name = path.get_file().get_basename()
		Session.add_map(map))
	_remove_map_dialog.confirmed.connect(_on_remove_map_confirmed)
	_rebuild_map_rows()

## Remove a map, after confirmation. Asked from that map's own menu, so it acts
## on the map the master pointed at, not on whichever one happened to be selected.
func _request_remove_map(index: int) -> void:
	if index < 0 or index >= Session.maps.size():
		return
	_pending_remove_map_index = index
	_remove_map_dialog.dialog_text = tr("Remove the map '%s'?") % Session.maps[index].name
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

func _on_map_added(_map: MapData) -> void:
	_rebuild_map_rows()

func _on_map_removed(_index: int) -> void:
	_rebuild_map_rows()

func _on_master_map_switched(_index: int, map: MapData) -> void:
	# null when the last map has just been removed.
	if map != null:
		_sync_grid_spinboxes_to_map(map)
	_master_map_view.cancel_placement()
	_rebuild_enemy_list()
	_rebuild_map_rows()

func _on_player_map_changed(_index: int, _map: MapData) -> void:
	_rebuild_map_rows()

# --- Token icon picker (feature 021) ---
#
# One dialog serves players and enemies alike: the split between class icons and
# monster icons is a hint for ordering, not a rule, since nothing should stop a
# player being a dragon.

var _token_pick_callback := Callable()

func _open_token_picker(current: String, on_pick: Callable) -> void:
	_token_pick_callback = on_pick
	for child in _picker_grid.get_children():
		child.queue_free()
	_picker_grid.add_child(_picker_entry("", current))
	for id in TokenLibrary.ids("player"):
		_picker_grid.add_child(_picker_entry(id, current))
	for id in TokenLibrary.ids("enemy"):
		_picker_grid.add_child(_picker_entry(id, current))
	for id in TokenLibrary.ids("npc"):
		_picker_grid.add_child(_picker_entry(id, current))
	_token_picker_dialog.popup_centered()

func _picker_entry(id: String, current: String) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(84, 84)
	btn.toggle_mode = true
	btn.set_pressed_no_signal(id == current)
	if id == "":
		btn.text = tr("none")
		btn.tooltip_text = tr("No icon: colour only")
	else:
		btn.icon = TokenLibrary.texture(id)
		btn.expand_icon = true
		btn.tooltip_text = TokenLibrary.label(id)
	btn.pressed.connect(func() -> void:
		var callback := _token_pick_callback
		_token_pick_callback = Callable()
		_token_picker_dialog.hide()
		if callback.is_valid():
			callback.call(id))
	return btn

func _show_icon_on(btn: Button, icon_id: String) -> void:
	btn.icon = TokenLibrary.texture(icon_id)
	btn.expand_icon = btn.icon != null
	btn.text = "" if btn.icon != null else "?"

# --- Map rows (feature 020) ---
#
# Each map owns a row carrying the two facts the master keeps needing about it:
# whether the players are looking at it, and whether it is being aligned. They
# used to live in the top bar as a combo and a toggle, which said those things
# about "the current map" and left you to remember which one that was. On the
# row there is nothing to remember.
#
# Rows are rebuilt wholesale on every change. The list is a handful of entries,
# and one build path is worth more here than saving the work.


func _rebuild_map_rows() -> void:
	for child in _map_rows.get_children():
		child.queue_free()
	for index in Session.maps.size():
		_map_rows.add_child(_make_map_row(index, Session.maps[index]))
	_map_list_label.text = tr("Aligning (Esc to finish)") if _align_map_index >= 0 else tr("Maps")

## The row the master is editing is marked by the ROW, not by the name button:
## that button is flat, and a flat Button draws no pressed stylebox, so its
## toggle state was invisible. A lit background with an accent edge also reads
## as a list selection, which is what it is.
func _row_style(selected: bool) -> StyleBox:
	var style: StyleBox
	if selected:
		var flat := StyleBoxFlat.new()
		flat.bg_color = _PANEL_HI
		flat.border_color = _ACCENT
		flat.border_width_left = 3
		flat.corner_radius_top_right = 3
		flat.corner_radius_bottom_right = 3
		style = flat
	else:
		style = StyleBoxEmpty.new()
	# Identical content margins on both, so a name does not shift when the row
	# it sits in becomes the selected one.
	style.content_margin_left = 5
	style.content_margin_right = 2
	style.content_margin_top = 1
	style.content_margin_bottom = 1
	return style

const MAP_MENU_ALIGN := 0
const MAP_MENU_ROTATE := 1
const MAP_MENU_RENAME := 2
const MAP_MENU_REMOVE := 3
const MAP_MENU_FORGE := 4

## One map's row: [eye] name [menu]. The eye comes first and is always there,
## because which map the players see is the thing most often changed mid-game;
## everything else about the map waits behind "..." on the same row.
func _make_map_row(index: int, map: MapData) -> PanelContainer:
	var locked := _align_map_index >= 0
	var aligning_this := index == _align_map_index
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", _row_style(index == Session.master_map_index))
	var row := HBoxContainer.new()
	frame.add_child(row)

	var shown := index == Session.player_map_index
	var eye_btn := _icon_button(ICON_EYE, tr("Shown to the players") if shown else tr("Show this map to the players"))
	# Quiet on every row but one: the map on the players' screen gets the only
	# filled eye, white on the accent. While aligning the row is disabled, which
	# drops the pressed fill, so its icon keeps the accent colour instead - the
	# master must still be able to see which map the players are on.
	eye_btn.theme_type_variation = &"ToolButton"
	eye_btn.set_pressed_no_signal(shown)
	eye_btn.disabled = locked
	eye_btn.add_theme_color_override("icon_disabled_color", _ACCENT if shown else Color(_TEXT_DIM, 0.35))
	eye_btn.toggled.connect(func(on: bool) -> void:
		# There is always exactly one map on the players' screen, so the eye is a
		# radio: un-pressing the active one would mean showing them nothing.
		if on:
			Session.set_player_map(index)
		else:
			eye_btn.set_pressed_no_signal(true))
	row.add_child(eye_btn)

	var name_btn := Button.new()
	name_btn.text = map.name
	name_btn.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	name_btn.flat = true
	name_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_btn.clip_text = true
	name_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_btn.disabled = locked
	name_btn.tooltip_text = tr("Open to edit it (double click to rename it)")
	name_btn.pressed.connect(func() -> void: Session.switch_master_map(index))
	name_btn.gui_input.connect(func(event: InputEvent) -> void:
		var mb := event as InputEventMouseButton
		if mb != null and mb.double_click and mb.button_index == MOUSE_BUTTON_LEFT:
			_on_tab_rename_requested(index, map.name))
	row.add_child(name_btn)

	if aligning_this:
		# Aligning locks the whole window, and it was started from a menu that
		# is now locked too - so the way out is put right here, on the row.
		var done := Button.new()
		done.text = tr("Done")
		done.icon = ICON_CHECK
		done.theme_type_variation = &"PrimaryButton"
		done.tooltip_text = tr("Finish aligning (Esc)")
		done.pressed.connect(func() -> void: _set_align_mode(false, index))
		row.add_child(done)
		return frame

	var more := MenuButton.new()
	more.icon = ICON_DOTS
	more.theme_type_variation = &"ToolButton"
	more.tooltip_text = tr("More actions on this map")
	more.disabled = locked
	var menu := more.get_popup()
	menu.add_icon_item(ICON_ALIGN, tr("Align to the grid"), MAP_MENU_ALIGN)
	menu.add_icon_item(ICON_ROTATE, tr("Rotate 90° (players)"), MAP_MENU_ROTATE)
	menu.add_icon_item(ICON_RENAME, tr("Rename"), MAP_MENU_RENAME)
	if map.forge != null and FeatureFlags.map_forge():
		menu.add_icon_item(ICON_BRUSH, tr("Edit in Map Forge"), MAP_MENU_FORGE)
	menu.add_separator()
	menu.add_icon_item(ICON_TRASH, tr("Remove"), MAP_MENU_REMOVE)
	menu.set_item_icon_modulate(menu.get_item_index(MAP_MENU_REMOVE), Color("ef8b8b"))
	menu.id_pressed.connect(func(id: int) -> void: _on_map_menu(index, id))
	row.add_child(more)
	return frame

func _on_map_menu(index: int, id: int) -> void:
	if index < 0 or index >= Session.maps.size():
		return
	match id:
		MAP_MENU_ALIGN:
			_set_align_mode(true, index)
		MAP_MENU_ROTATE:
			Session.set_map_rotation(index, Session.maps[index].rotation_degrees + 90)
			if index == Session.master_map_index:
				_sync_grid_spinboxes_to_map(Session.maps[index])
		MAP_MENU_RENAME:
			_on_tab_rename_requested(index, Session.maps[index].name)
		MAP_MENU_REMOVE:
			_request_remove_map(index)
		MAP_MENU_FORGE:
			_on_open_map_forge(Session.maps[index].map_id)

func _icon_button(icon: Texture2D, tooltip: String) -> Button:
	var btn := Button.new()
	btn.icon = icon
	btn.toggle_mode = true
	btn.tooltip_text = tooltip
	btn.custom_minimum_size = Vector2(28, 0)
	btn.focus_mode = Control.FOCUS_NONE
	return btn

## Feature 020: aligning takes over the window.
##
## While it is on, every other control is disabled. Each of them would otherwise
## act on a map whose image is sliding out from under it - painting fog onto
## cells that are about to mean somewhere else, placing a token against an
## alignment two drags out of date - and the resulting mess would look like a
## bug rather than a mistake. The only control left live is the align toggle
## that turned it on.
func _set_align_mode(active: bool, map_index: int) -> void:
	if active:
		# You align the map you are looking at.
		if Session.master_map_index != map_index:
			Session.switch_master_map(map_index)
		_set_ruler_armed(false)
		_align_map_index = map_index
		_select_tool(FogToolModel.Tool.NONE)
		_master_map_view.active_fog_tool = MapView.FogTool.NONE
	else:
		_align_map_index = -1
	_master_map_view.align_mode = active
	_set_ui_locked(active)
	_rebuild_map_rows()

func _set_ui_locked(locked: bool) -> void:
	_menu_bar.set_menu_disabled(0, locked)
	_set_branch_enabled(_top_bar, not locked)
	_set_branch_enabled(_right_panel_tabs, not locked)
	_set_branch_enabled(_map_header, not locked)

## Enable or disable every interactive widget under a node. Listing them one by
## one would mean a control added later quietly escaping the lock.
func _set_branch_enabled(node: Node, enabled: bool) -> void:
	for child in node.get_children():
		if child is BaseButton:
			(child as BaseButton).disabled = not enabled
		elif child is LineEdit:
			(child as LineEdit).editable = enabled
		elif child is SpinBox:
			(child as SpinBox).editable = enabled
		elif child is Slider:
			(child as Slider).editable = enabled
		_set_branch_enabled(child, enabled)

func _on_project_cleared() -> void:
	_rebuild_map_rows()
	# Session.audio_tracks has just been emptied: drop its players and rows,
	# which otherwise stayed on screen and could still be started.
	_rebuild_audio()
	_player_rows.clear()
	for child in _player_list_vbox.get_children():
		child.queue_free()
	_stop_all_audio()

func _on_project_loaded() -> void:
	_rebuild_map_rows()
	_rebuild_player_rows()
	_rebuild_audio()
	if not Session.maps.is_empty():
		Session.switch_master_map(Session.master_map_index)
	_rebuild_map_rows()

# --- Grid spinboxes ---

func _setup_grid_spinboxes() -> void:
	for spin in [_offset_x_spin, _offset_y_spin, _cell_px_spin]:
		spin.value_changed.connect(func(_v: float) -> void: _on_grid_spinbox_changed())
	# Map-type selector (feature 008): order matches MapData.MapType enum.
	_map_type_option.add_item(tr("Combat"), MapData.MapType.COMBAT)
	_map_type_option.add_item(tr("Ambient"), MapData.MapType.AMBIENT)
	_map_type_option.item_selected.connect(_on_map_type_selected)
	# Rotation selector (feature 011): item id = degrees.
	for degrees in [0, 90, 180, 270]:
		_rotation_option.add_item("%d°" % degrees, degrees)
	_rotation_option.item_selected.connect(_on_rotation_selected)

## Feature 017: these boxes are the numeric face of the map alignment. They keep
## the wording the master already knows - "how many image pixels make one cell"
## and "where the grid starts on the image" - even though the stored values are
## now a scale and an offset in grid space, which is why both are converted here
## and back again in _on_grid_spinbox_changed.
func _sync_grid_spinboxes_to_map(map: MapData) -> void:
	var px_per_cell := MapData.GRID_CELL_UNIT / map.map_scale if map.map_scale > 0.0 else MapData.DEFAULT_IMAGE_PX_PER_CELL
	var offset_img := -map.map_offset / map.map_scale if map.map_scale > 0.0 else Vector2.ZERO
	_cell_px_spin.set_value_no_signal(px_per_cell)
	_offset_x_spin.set_value_no_signal(offset_img.x)
	_offset_y_spin.set_value_no_signal(offset_img.y)
	_map_type_option.select(_map_type_option.get_item_index(int(map.map_type)))
	_rotation_option.select(_rotation_option.get_item_index(map.rotation_degrees))

func _on_grid_spinbox_changed() -> void:
	if Session.master_map_index < 0:
		return
	var px_per_cell := float(_cell_px_spin.value)
	if px_per_cell <= 0.0:
		return
	var align_scale := MapData.GRID_CELL_UNIT / px_per_cell
	var offset_img := Vector2(float(_offset_x_spin.value), float(_offset_y_spin.value))
	# Every surface showing this map picks the change up from map_alignment_changed.
	Session.set_map_alignment(Session.master_map_index, align_scale, -offset_img * align_scale)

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
	_master_map_view.apply_alignment(map)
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
	_screen_calibrated = calibrated
	_update_calib_status()

var _screen_calibrated := false

func _update_calib_status() -> void:
	if _screen_calibrated:
		_calib_status_label.text = tr("Screen calibrated")
	else:
		_calib_status_label.text = tr("Screen not calibrated: miniatures may not match")

# --- Enemies (feature 010) ---

func _setup_enemy_panel() -> void:
	_master_map_view.placement_finished.connect(_on_placement_finished)
	_add_enemy_btn.pressed.connect(_on_add_enemy_pressed)
	_enemy_name_edit.text_submitted.connect(func(_text: String) -> void: _on_add_enemy_pressed())
	# Feature 039: the add row has the rows' columns - eye (new NPCs start
	# hidden), miniature of the next NPC, name, size, then the Add button.
	var add_row := _enemy_name_edit.get_parent() as HBoxContainer
	add_row.add_theme_constant_override("separation", 2)
	_enemy_hidden_btn.icon = ICON_EYE_OFF
	_enemy_hidden_btn.text = ""
	_enemy_hidden_btn.custom_minimum_size = Vector2(SLOT_ICON_PX, 0)
	add_row.move_child(_enemy_hidden_btn, 0)
	_new_enemy_mini = _miniature(TokenSwatch.Shape.SQUARE, _new_enemy_color, _new_enemy_icon, _new_enemy_attitude)
	add_row.add_child(_new_enemy_mini)
	add_row.move_child(_new_enemy_mini, 1)
	_new_enemy_mini.pressed.connect(func() -> void:
		_open_look_editor(_new_enemy_mini,
			{"color": _new_enemy_color, "icon": _new_enemy_icon, "attitude": _new_enemy_attitude},
			func(look: Dictionary) -> void:
				_new_enemy_color = look["color"]
				_new_enemy_icon = look["icon"]
				_new_enemy_attitude = look["attitude"]
				_new_enemy_mini.fill = _new_enemy_color
				_new_enemy_mini.icon_id = _new_enemy_icon
				_new_enemy_mini.attitude = _new_enemy_attitude))
	_enemy_size_spin.custom_minimum_size = Vector2(SLOT_SIZE_PX, 0)
	Session.enemy_added.connect(func(_mi: int, _e: EnemyData) -> void: _rebuild_enemy_list())
	Session.enemy_removed.connect(func(_mi: int, _e: EnemyData) -> void: _rebuild_enemy_list())
	Session.enemy_updated.connect(func(_e: EnemyData) -> void: _rebuild_enemy_list())
	Session.player_updated.connect(func(_p: PlayerData) -> void: _rebuild_player_rows())
	_rebuild_enemy_list()

func _on_add_enemy_pressed() -> void:
	var enemy_name := _enemy_name_edit.text.strip_edges()
	if enemy_name.is_empty():
		return
	var mi := Session.master_map_index
	if mi < 0 or mi >= Session.maps.size():
		return
	# The form keeps the chosen icon, so a wave of goblins is one pick.
	Session.history.begin("add", enemy_name, Session.maps[mi])
	var enemy := Session.add_enemy(mi, enemy_name, _new_enemy_color,
		int(_enemy_size_spin.value), _new_enemy_icon, _new_enemy_attitude)
	if enemy:
		Session.move_enemy(enemy, _free_cell_or_corner(mi, enemy.size, enemy))
		if _enemy_hidden_btn.button_pressed:
			Session.set_enemy_hidden(enemy, true)
	Session.history.end()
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
	# Feature 039: the same columns as a PC row - eye, miniature, name, size,
	# dead, place, clone, bin - so the two lists read alike.
	var row := _token_row()

	# The eye comes first, like on the map rows: whether the players can see it
	# is what changes mid-game. Lit (crossed eye) while it is hidden.
	var eye := _icon_button(ICON_EYE_OFF if enemy.hidden else ICON_EYE,
		tr("Hidden from the players: click to show it") if enemy.hidden else tr("Hide from the players"))
	eye.theme_type_variation = &"ToolButton"
	eye.set_pressed_no_signal(enemy.hidden)
	eye.toggled.connect(func(on: bool) -> void: Session.set_enemy_hidden(enemy, on))
	row.add_child(eye)

	var mini := _miniature(TokenSwatch.Shape.SQUARE, enemy.color, enemy.icon, enemy.attitude)
	mini.dead = enemy.is_dead
	if enemy.hidden:
		mini.modulate.a = 0.5
	mini.pressed.connect(func() -> void:
		_open_look_editor(mini, {"color": enemy.color, "icon": enemy.icon, "attitude": enemy.attitude},
			func(look: Dictionary) -> void:
				Session.set_enemy_color(enemy, look["color"])
				Session.set_enemy_icon(enemy, look["icon"])
				Session.set_enemy_attitude(enemy, look["attitude"])))
	row.add_child(mini)

	var name_edit := _row_name_edit(enemy.name, func(new_name: String) -> void:
		Session.rename_enemy(enemy, new_name))
	if enemy.hidden:
		name_edit.add_theme_color_override("font_color", _TEXT_DIM)
	row.add_child(name_edit)

	row.add_child(_size_spin(enemy.size, func(value: int) -> void:
		Session.set_enemy_size(enemy, value)))

	var dead_btn := _icon_button(ICON_SKULL,
		tr("Dead: click to bring it back") if enemy.is_dead else tr("Mark as dead"))
	dead_btn.theme_type_variation = &"ToolButton"
	dead_btn.set_pressed_no_signal(enemy.is_dead)
	dead_btn.toggled.connect(func(on: bool) -> void: Session.set_enemy_dead(enemy, on))
	row.add_child(dead_btn)

	row.add_child(_place_button(enemy.name, enemy.size, func(cell: Vector2i) -> bool:
		Session.move_enemy(enemy, cell)
		return true))

	var clone_btn := _icon_button(ICON_COPY, tr("Clone: a copy next to it"))
	clone_btn.toggle_mode = false
	clone_btn.theme_type_variation = &"ToolButton"
	clone_btn.pressed.connect(func() -> void:
		Session.history.begin("add", enemy.name, Session.maps[map_index])
		var clone := Session.clone_enemy(map_index, enemy)
		if clone:
			# Next to the enemy it copies, not where the view is centred.
			var cell: Variant = _free_cell(map_index, clone.size, clone,
				enemy.cell + Vector2i(enemy.size / 2, enemy.size / 2))
			if cell != null:
				Session.move_enemy(clone, cell)
		Session.history.end())
	row.add_child(clone_btn)

	var remove_btn := _remove_button(tr("Remove"))
	remove_btn.pressed.connect(func() -> void:
		Session.remove_enemy(map_index, enemy))
	row.add_child(remove_btn)
	return row

# --- Rows of tokens: shared columns (feature 039) ---
#
# A PC row and an NPC row have the same columns at the same widths; where a PC
# has nothing (eye, size, dead) an empty slot of that width keeps the rest in
# line. The NPC add row follows the same columns.

const SLOT_ICON_PX := 28.0
const SLOT_SIZE_PX := 66.0
const BIN_GAP_PX := 6.0

func _token_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	return row

func _empty_slot(width: float) -> Control:
	var slot := Control.new()
	slot.custom_minimum_size = Vector2(width, 0)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return slot

func _size_spin(value: int, on_change: Callable) -> SpinBox:
	var spin := SpinBox.new()
	spin.min_value = ENEMY_SIZE_MIN
	spin.max_value = ENEMY_SIZE_MAX
	spin.value = value
	spin.prefix = "×"
	spin.custom_minimum_size = Vector2(SLOT_SIZE_PX, 0)
	spin.tooltip_text = tr("Size in cells")
	spin.value_changed.connect(func(v: float) -> void: on_change.call(int(v)))
	return spin

func _miniature(shape: TokenSwatch.Shape, color: Color, icon_id: String, attitude := "") -> TokenSwatch:
	var mini := TokenSwatch.new()
	mini.shape = shape
	mini.fill = color
	mini.icon_id = icon_id
	mini.attitude = attitude
	mini.custom_minimum_size = Vector2(SLOT_ICON_PX, 26)
	mini.tooltip_text = tr("Colour, icon and attitude: click to change") if attitude != "" \
		else tr("Colour and icon: click to change")
	return mini

# --- Look editor (feature 039) ---
#
# One popup for how a token looks: colour, icon and - for an NPC - attitude.
# Icon and attitude apply at once; the colour when the popup closes, since
# every change rebuilds the list and the picker would be redrawn mid-drag.

var _look_popup: PopupPanel = null
var _look_picker: ColorPicker = null
var _look_attitude_row: HBoxContainer = null
var _look_attitude_label: Label = null
var _look_grid: GridContainer = null
var _look: Dictionary = {}
var _look_on_change := Callable()
var _look_colour_changed := false

func _build_look_popup() -> void:
	_look_popup = PopupPanel.new()
	_look_popup.popup_hide.connect(func() -> void:
		if _look_colour_changed and _look_on_change.is_valid():
			_look_on_change.call(_look.duplicate())
		_look_colour_changed = false
		_look_on_change = Callable())
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_look_popup.add_child(box)

	_look_picker = ColorPicker.new()
	_look_picker.edit_alpha = false
	_look_picker.picker_shape = ColorPicker.SHAPE_HSV_RECTANGLE
	_look_picker.sampler_visible = false
	_look_picker.color_modes_visible = false
	_look_picker.sliders_visible = false
	_look_picker.presets_visible = false
	_look_picker.can_add_swatches = false
	_look_picker.color_changed.connect(func(color: Color) -> void:
		_look["color"] = color
		_look_colour_changed = true)
	box.add_child(_look_picker)

	_look_attitude_label = Label.new()
	box.add_child(_look_attitude_label)
	_look_attitude_row = HBoxContainer.new()
	box.add_child(_look_attitude_row)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 170)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_look_grid = GridContainer.new()
	_look_grid.columns = 8
	scroll.add_child(_look_grid)
	add_child(_look_popup)

## Open the editor under `anchor`. `look` holds color, icon and, for an NPC,
## attitude; `on_change(look)` receives the whole look after each change.
func _open_look_editor(anchor: Control, look: Dictionary, on_change: Callable) -> void:
	if _look_popup == null:
		_build_look_popup()
	_look = look.duplicate()
	_look_on_change = on_change
	_look_colour_changed = false
	_look_picker.color = look["color"]
	var with_attitude := look.has("attitude")
	_look_attitude_label.visible = with_attitude
	_look_attitude_row.visible = with_attitude
	_look_attitude_label.text = tr("Attitude")
	_fill_look_attitudes()
	_fill_look_icons()
	_look_popup.reset_size()
	var at := anchor.get_global_rect()
	var view := get_viewport_rect().size
	var pos := Vector2(at.position.x, at.end.y + 4)
	var popup_size := Vector2(_look_popup.get_contents_minimum_size())
	pos.x = clampf(pos.x, 0, maxf(0, view.x - popup_size.x))
	if pos.y + popup_size.y > view.y:
		pos.y = maxf(0, at.position.y - popup_size.y - 4)
	# Not embedded, the popup is a window of its own, placed in screen terms.
	var origin := Vector2i.ZERO if get_viewport().gui_embed_subwindows else get_window().position
	_look_popup.popup(Rect2i(Vector2i(pos) + origin, Vector2i.ZERO))

func _apply_look() -> void:
	if _look_on_change.is_valid():
		_look_on_change.call(_look.duplicate())
	_look_colour_changed = false
	_fill_look_attitudes()
	_fill_look_icons()

func _fill_look_attitudes() -> void:
	for child in _look_attitude_row.get_children():
		child.queue_free()
	if not _look.has("attitude"):
		return
	for attitude in Attitude.NAMES:
		var btn := Button.new()
		btn.text = Attitude.label(attitude)
		btn.toggle_mode = true
		btn.focus_mode = Control.FOCUS_NONE
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.set_pressed_no_signal(_look["attitude"] == attitude)
		btn.add_theme_color_override("font_color", Attitude.edge_color(attitude))
		btn.add_theme_color_override("font_pressed_color", Attitude.edge_color(attitude).lightened(0.3))
		btn.pressed.connect(func() -> void:
			_look["attitude"] = attitude
			_apply_look())
		_look_attitude_row.add_child(btn)

func _fill_look_icons() -> void:
	for child in _look_grid.get_children():
		child.queue_free()
	# The kind of token first: people for a PC, foes and folk for an NPC.
	var kinds := ["enemy", "npc", "player"] if _look.has("attitude") else ["player", "npc", "enemy"]
	var ids := PackedStringArray([""])
	for kind in kinds:
		ids.append_array(TokenLibrary.ids(kind))
	for id in ids:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(36, 36)
		btn.toggle_mode = true
		btn.focus_mode = Control.FOCUS_NONE
		btn.set_pressed_no_signal(_look["icon"] == id)
		if id == "":
			btn.text = "∅"
			btn.tooltip_text = tr("No icon: colour only")
		else:
			btn.icon = TokenLibrary.texture(id)
			btn.expand_icon = true
			btn.tooltip_text = TokenLibrary.label(id)
		btn.pressed.connect(func() -> void:
			_look["icon"] = id
			_apply_look())
		_look_grid.add_child(btn)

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
	_rebuild_map_rows()
	_rename_tab_index = -1

# --- Player panel ---

func _setup_player_panel() -> void:
	_add_player_btn.pressed.connect(_on_add_player_pressed)
	_player_name_dialog.confirmed.connect(_on_player_name_confirmed)
	_player_token_browse_btn.pressed.connect(func() -> void:
		_player_token_file_dialog.popup_centered())
	_player_token_file_dialog.file_selected.connect(_on_player_token_selected)
	_player_icon_btn.pressed.connect(func() -> void:
		_open_token_picker(_new_player_icon, func(id: String) -> void:
			_new_player_icon = id
			_show_icon_on(_player_icon_btn, id)
			_player_icon_name.text = TokenLibrary.label(id) if id != "" else tr("(none)")))
	_remove_player_dialog.confirmed.connect(_on_remove_player_confirmed)

func _on_add_player_pressed() -> void:
	_player_name_edit.text = ""
	_player_token_path_label.text = tr("(none)")
	_pending_token_path = ""
	_new_player_icon = ""
	_show_icon_on(_player_icon_btn, "")
	_player_icon_name.text = tr("(none)")
	_player_name_dialog.popup_centered()

func _on_player_token_selected(path: String) -> void:
	_pending_token_path = path
	_player_token_path_label.text = path.get_file()

func _on_player_name_confirmed() -> void:
	var name_text := _player_name_edit.text.strip_edges()
	if name_text.is_empty():
		name_text = tr("PC")
	var player := PlayerData.create(name_text, _pending_token_path)
	player.icon = _new_player_icon
	# Auto-place on current master map.
	var map := Session.current_map()
	if map != null:
		var cell := _free_cell_or_corner(Session.master_map_index, 1, player)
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

func _rebuild_player_rows() -> void:
	_player_rows.clear()
	for child in _player_list_vbox.get_children():
		child.queue_free()
	for player in Session.players:
		_add_player_row(player)

func _add_player_row(player: PlayerData) -> void:
	# Feature 039: the NPC row's columns; a PC has no eye, size or dead, so
	# those are empty slots and everything after them lines up.
	var row := _token_row()
	row.add_child(_empty_slot(SLOT_ICON_PX))

	var mini := _miniature(TokenSwatch.Shape.DISC, player.token_color, player.icon)
	mini.pressed.connect(func() -> void:
		_open_look_editor(mini, {"color": player.token_color, "icon": player.icon},
			func(look: Dictionary) -> void:
				player.icon = look["icon"]
				Session.set_player_color(player, look["color"])
				Session.update_player(player)))
	row.add_child(mini)

	row.add_child(_row_name_edit(player.player_name, func(new_name: String) -> void:
		player.player_name = new_name.strip_edges()
		Session.update_player(player)))

	row.add_child(_empty_slot(SLOT_SIZE_PX))
	row.add_child(_empty_slot(SLOT_ICON_PX))

	row.add_child(_place_button(player.player_name, 1, func(cell: Vector2i) -> bool:
		return _place_player_at(player, cell)))

	# In the clone column: the picture of their own, shown on the button.
	var picture_btn := _icon_button(ICON_PICTURE, tr("A picture of your own for the token"))
	picture_btn.toggle_mode = false
	picture_btn.theme_type_variation = &"ToolButton"
	_show_picture_on(picture_btn, player.token_path)
	picture_btn.pressed.connect(func() -> void: _on_change_token(player, picture_btn))
	row.add_child(picture_btn)

	var remove_btn := _remove_button(tr("Remove PC"))
	remove_btn.pressed.connect(func() -> void: _on_request_remove_player(player))
	row.add_child(remove_btn)

	_player_list_vbox.add_child(row)
	_player_rows[player] = {"row": row}

## A name edited in place, flat like a label until clicked. `on_commit` gets
## the text on Enter or when the field loses focus; an empty one is put back.
func _row_name_edit(current: String, on_commit: Callable) -> LineEdit:
	var edit := LineEdit.new()
	edit.text = current
	edit.flat = true
	edit.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.custom_minimum_size = Vector2(60, 0)
	edit.tooltip_text = tr("Click to rename")
	var commit := func() -> void:
		if edit.text.strip_edges().is_empty():
			edit.text = current
		elif edit.text.strip_edges() != current:
			on_commit.call(edit.text)
	edit.text_submitted.connect(func(_text: String) -> void: edit.release_focus())
	edit.focus_exited.connect(commit)
	return edit

func _remove_button(tooltip: String) -> Button:
	var btn := _icon_button(ICON_TRASH, tooltip)
	# A little apart from the rest, so it is not pressed by mistake.
	btn.custom_minimum_size = Vector2(SLOT_ICON_PX + BIN_GAP_PX, 0)
	btn.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	btn.toggle_mode = false
	btn.theme_type_variation = &"ToolButton"
	return btn

# --- Placing by click (feature 037) ---

## The pin on a row: press it, then click the map where the token goes. Lit
## while the map waits for that click.
func _place_button(who: String, size: int, on_cell: Callable) -> Button:
	var btn := _icon_button(ICON_PLACE, tr("Place on the map: click a cell"))
	btn.theme_type_variation = &"ToolButton"
	btn.toggled.connect(func(on: bool) -> void:
		if on:
			_begin_placing(who, size, on_cell, btn)
		elif _placing_button == btn:
			_master_map_view.cancel_placement())
	return btn

var _placing_button: Button = null
var _placement_hint: PanelContainer = null
var _placement_label: Label = null

func _begin_placing(who: String, size: int, on_cell: Callable, btn: Button) -> void:
	_begin_pick(tr("Click a cell of the map to place %s\nRight click or Esc to cancel") % who, size, on_cell, btn)

## Wait for a click on the master's map: cross cursor, a note on the map, and
## `btn` (if any) lit until the click comes or the master gives up.
func _begin_pick(hint: String, size: int, on_cell: Callable, btn: Button) -> void:
	if Session.current_map() == null:
		if btn:
			btn.set_pressed_no_signal(false)
		return
	if _placing_button != null and is_instance_valid(_placing_button) and _placing_button != btn:
		_placing_button.set_pressed_no_signal(false)
	_placing_button = btn
	_master_map_view.begin_placement(size, on_cell)
	_map_container.mouse_default_cursor_shape = Control.CURSOR_CROSS
	_show_placement_hint(hint)

func _on_placement_finished(_done: bool) -> void:
	if _placing_button != null and is_instance_valid(_placing_button):
		_placing_button.set_pressed_no_signal(false)
	_placing_button = null
	_map_container.mouse_default_cursor_shape = Control.CURSOR_CROSS if _ruler_armed else Control.CURSOR_ARROW
	if _placement_hint:
		_placement_hint.hide()

## A note at the top of the map while it waits for the click.
func _show_placement_hint(text: String) -> void:
	if _placement_hint == null:
		_placement_hint = PanelContainer.new()
		_placement_hint.top_level = true
		_placement_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.1, 0.12, 0.15, 0.92)
		box.border_color = _ACCENT
		box.set_border_width_all(1)
		box.set_corner_radius_all(6)
		box.set_content_margin_all(8)
		_placement_hint.add_theme_stylebox_override("panel", box)
		_placement_label = Label.new()
		_placement_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_placement_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_placement_hint.add_child(_placement_label)
		add_child(_placement_hint)
	_placement_label.text = text
	_placement_hint.show()
	_placement_hint.reset_size()
	# Centred once it has taken the size of its text.
	_place_hint_on_map.call_deferred()

func _place_hint_on_map() -> void:
	if _placement_hint == null:
		return
	_placement_hint.reset_size()
	var area := _map_container.get_global_rect()
	_placement_hint.global_position = Vector2(
		area.position.x + maxf(8.0, (area.size.x - _placement_hint.size.x) * 0.5), area.position.y + 12)

## A PC goes where the master clicked, unless another PC already stands there.
func _place_player_at(player: PlayerData, cell: Vector2i) -> bool:
	var map := Session.current_map()
	if map == null:
		return false
	for other in Session.players:
		if other != player and other.positions.get(map.map_id) == cell:
			return false
	Session.move_player(player, map.map_id, cell)
	return true

func _on_change_token(player: PlayerData, picture_btn: Button) -> void:
	# Use a one-shot lambda to capture which player and button to update.
	var dialog := FileDialog.new()
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.filters = PackedStringArray(["*.png,*.jpg,*.jpeg,*.webp"])
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	add_child(dialog)
	dialog.file_selected.connect(func(path: String) -> void:
		player.token_path = path
		_show_picture_on(picture_btn, path)
		Session.mark_dirty()
		# Refresh map view tokens.
		Session.player_moved.emit(player)
		dialog.queue_free()
	)
	dialog.canceled.connect(func() -> void: dialog.queue_free())
	dialog.popup_centered(Vector2i(640, 480))

## The PC's own picture on its button, or the plain picture icon without one.
func _show_picture_on(btn: Button, path: String) -> void:
	btn.icon = ICON_PICTURE
	btn.expand_icon = false
	if path == "":
		return
	var image := Image.load_from_file(path)
	if image == null:
		return
	image.resize(20, 20, Image.INTERPOLATE_BILINEAR)
	btn.icon = ImageTexture.create_from_image(image)

func _on_request_remove_player(player: PlayerData) -> void:
	_pending_remove_player = player
	_remove_player_dialog.popup_centered()

func _on_remove_player_confirmed() -> void:
	if _pending_remove_player == null:
		return
	Session.remove_player(_pending_remove_player)
	_pending_remove_player = null

## Where to put a token automatically on a map: the first spot its whole
## footprint fits without touching anyone (see TokenPlacement). Returns null
## when there is no room. Bounds come from the map image as the master view
## shows it, falling back to a small patch at the origin with no image loaded.
func _free_cell(map_index: int, size: int, placing: Object = null, target: Variant = null) -> Variant:
	if map_index < 0 or map_index >= Session.maps.size():
		return null
	var map := Session.maps[map_index]
	var bounds := _master_map_view.map_cell_rect()
	if bounds.size == Vector2i.ZERO:
		bounds = Rect2i(Vector2i.ZERO, Vector2i(20, 20))
	# Feature 028: where the master is looking, or as near to it as there is
	# room - not the map's top-left corner.
	var aim: Vector2i = target if target is Vector2i else _master_map_view.view_center_cell()
	return TokenPlacement.nearest_free_cell(bounds, size,
		TokenPlacement.occupied_cells(map, Session.players, placing), aim)

## Same, but always answers: with no room left the token goes to the map's
## first cell rather than nowhere, so it can at least be seen and dragged.
func _free_cell_or_corner(map_index: int, size: int, placing: Object = null) -> Vector2i:
	var cell: Variant = _free_cell(map_index, size, placing)
	if cell != null:
		return cell
	var bounds := _master_map_view.map_cell_rect()
	return bounds.position if bounds.size != Vector2i.ZERO else Vector2i.ZERO

# --- Player window ---

func _setup_player_window() -> void:
	_player_window_content = PLAYER_WINDOW_SCENE.instantiate() as PlayerWindowContent
	_player_window.add_child(_player_window_content)

	_setup_player_menu()
	var screen := PlayerScreens.default_screen(DisplayServer.get_screen_count(), get_window().current_screen)
	if screen >= 0:
		_set_player_fullscreen(screen)
	else:
		_set_player_windowed(0)

	# A full-screen window has no close button, but Alt+F4 still reaches it: the
	# players' screen must never vanish, so it comes back as a window instead.
	_player_window.close_requested.connect(func() -> void: _set_player_windowed(0))
	_player_window.size_changed.connect(_update_player_screen_metrics)
	_player_window.window_input.connect(_on_player_window_input)
	_player_window.show()
	_update_player_screen_metrics()

## Feature 022: the usual way to set up is to drag the window onto the projector
## and then make it full screen there - with F11, as in browsers, or a double
## click, which works without finding a keyboard. Either again goes back to a
## window on the same screen.
func _on_player_window_input(event: InputEvent) -> void:
	var toggle := false
	if event is InputEventKey:
		var key := event as InputEventKey
		toggle = key.pressed and not key.echo and key.keycode == KEY_F11
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		toggle = mb.pressed and mb.double_click and mb.button_index == MOUSE_BUTTON_LEFT
	if not toggle:
		return
	_player_window.set_input_as_handled()
	var screen := _player_window.current_screen
	if _player_window_is_fullscreen():
		_set_player_windowed(screen)
	else:
		_set_player_fullscreen(screen)

## Feature 022: borderless full screen on `screen`, over the Windows taskbar.
## Leaving full screen first is what lets the window move to another monitor.
func _set_player_fullscreen(screen: int) -> void:
	_player_window.mode = Window.MODE_WINDOWED
	_player_window.current_screen = screen
	_player_window.mode = Window.MODE_FULLSCREEN
	_player_window.show()
	_update_player_screen_metrics()

## An ordinary window, half the size of `screen`, in its bottom-right quarter.
func _set_player_windowed(screen: int) -> void:
	_player_window.mode = Window.MODE_WINDOWED
	var origin := DisplayServer.screen_get_position(screen)
	var screen_size := DisplayServer.screen_get_size(screen)
	_player_window.size = screen_size / 2
	_player_window.position = origin + screen_size / 2
	_player_window.show()
	_update_player_screen_metrics()

# --- "Giocatori" menu (feature 022) ---

const MENU_ID_PLAYER_WINDOWED := 1000
var _player_menu: PopupMenu = null

func _setup_player_menu() -> void:
	_player_menu = PopupMenu.new()
	_player_menu.name = "PlayerMenu"
	_menu_bar.add_child(_player_menu)
	_menu_bar.set_menu_title(_menu_bar.get_menu_count() - 1, tr("Players"))
	# Filled on every opening: a projector may have been plugged in since.
	_player_menu.about_to_popup.connect(_fill_player_menu)
	_player_menu.id_pressed.connect(_on_player_menu)

func _set_player_menu_title() -> void:
	for i in _menu_bar.get_menu_count():
		if _menu_bar.get_menu_popup(i) == _player_menu:
			_menu_bar.set_menu_title(i, tr("Players"))

func _player_window_is_fullscreen() -> bool:
	return _player_window.mode == Window.MODE_FULLSCREEN \
		or _player_window.mode == Window.MODE_EXCLUSIVE_FULLSCREEN

func _fill_player_menu() -> void:
	_player_menu.clear()
	var full := _player_window_is_fullscreen()
	var master_screen := get_window().current_screen
	for i in DisplayServer.get_screen_count():
		_player_menu.add_radio_check_item(
			PlayerScreens.label(i, DisplayServer.screen_get_size(i), i == master_screen), i)
		_player_menu.set_item_checked(_player_menu.get_item_index(i), full and _player_window.current_screen == i)
	_player_menu.add_separator()
	_player_menu.add_radio_check_item(tr("Windowed"), MENU_ID_PLAYER_WINDOWED)
	_player_menu.set_item_checked(_player_menu.get_item_index(MENU_ID_PLAYER_WINDOWED), not full)

func _on_player_menu(id: int) -> void:
	if id == MENU_ID_PLAYER_WINDOWED:
		_set_player_windowed(_player_window.current_screen)
	elif id >= 0 and id < DisplayServer.get_screen_count():
		_set_player_fullscreen(id)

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
	# Map Forge is work in progress, shipped behind a flag (see FeatureFlags).
	# Removing the entry rather than disabling it: a greyed-out tool nobody can
	# use is only a question the master has to ask.
	if not FeatureFlags.map_forge():
		var forge_entry := _file_menu.get_item_index(MENU_ID_MAP_FORGE)
		if forge_entry >= 0:
			_file_menu.remove_item(forge_entry)
	_file_menu.id_pressed.connect(_on_file_menu_id_pressed)
	_discard_dialog.confirmed.connect(_execute_discard)
	_save_file_dialog.file_selected.connect(_on_save_path_selected)
	_open_file_dialog.file_selected.connect(_on_open_path_selected)
	_uvtt_file_dialog.file_selected.connect(_on_uvtt_path_selected)

func _on_file_menu_id_pressed(id: int) -> void:
	match id:
		0: _on_file_new()
		1: _on_file_open()
		2: _on_file_save()
		3: _on_file_save_as()
		MENU_ID_EXIT: _on_file_exit()
		5: _on_open_map_forge()
		7: _on_file_credits()
		MENU_ID_AUTOSAVE: _set_autosave(not SessionPrefs.autosave())

## The icon set is CC BY 3.0, which obliges us to name its authors. A menu entry
## is the least intrusive place that still counts as showing it (feature 021).
func _on_file_credits() -> void:
	_credits_text.text = TokenLibrary.credits()
	_credits_dialog.popup_centered()

## Feature 019: import a Universal VTT battlemap (.uvtt / .dd2vtt / .df2vtt),
## the format Dungeondraft and friends export. It arrives as an ordinary map, so
## the project format is untouched - and already aligned, because such a file
## states how many image pixels one grid cell spans.
func _on_file_import_uvtt() -> void:
	_uvtt_file_dialog.popup_centered_ratio(0.7)

func _on_uvtt_path_selected(path: String) -> void:
	var result := UvttImport.import_file(path)
	var error := str(result["error"])
	if error != "":
		_show_message(tr("Import failed"), error)
		return
	var map: MapData = result["map"]
	Session.add_map(map)
	Session.switch_master_map(Session.maps.size() - 1)
	var report := str(result["report"])
	_show_message(tr("Map imported"), "%s\n\n%s" % [map.name, report])

## Feature 018: open the map drawing tool in its own window - on a new drawing,
## or (feature 025) on the drawing of the map with this id. Maps are followed by
## id, not index: removing another map while the window is open shifts indices.
func _on_open_map_forge(map_id := "") -> void:
	if not FeatureFlags.map_forge():
		return
	if _forge_window != null and is_instance_valid(_forge_window):
		# One drawing at a time: switching under unsaved work would lose it.
		_forge_window.grab_focus()
		return
	_forge = MAP_FORGE_SCENE.instantiate() as MapForge
	_forge_map_id = ""
	_forge_window = Window.new()
	_forge_window.size = Vector2i(1680, 1240)
	_forge_window.close_requested.connect(_request_close_map_forge)
	_forge_window.add_child(_forge)
	_forge_discard_dialog = ConfirmationDialog.new()
	_forge_window.add_child(_forge_discard_dialog)
	_forge_discard_dialog.confirmed.connect(_close_map_forge)
	add_child(_forge_window)
	var index := _map_index_by_id(map_id)
	if index >= 0 and Session.maps[index].forge != null:
		_forge.open_document(Session.maps[index].forge.duplicate_document())
		_forge_map_id = map_id
		_forge.editing_map = true
	_forge.save_requested.connect(_save_forge_map)
	_update_forge_title()
	_forge_window.popup_centered()

var _forge: MapForge = null
var _forge_map_id := ""
var _forge_discard_dialog: ConfirmationDialog = null

func _map_index_by_id(map_id: String) -> int:
	if map_id == "":
		return -1
	for i in Session.maps.size():
		if Session.maps[i].map_id == map_id:
			return i
	return -1

func _update_forge_title() -> void:
	if _forge_window == null or not is_instance_valid(_forge_window):
		return
	var index := _map_index_by_id(_forge_map_id)
	_forge_window.title = tr("Map Forge") if index < 0 else "%s - %s" % [tr("Map Forge"), Session.maps[index].name]

## "Add to project" / "Update map": the drawing and a fresh image of it become
## the map. A map that was removed meanwhile comes back as a new one rather than
## the work being lost.
func _save_forge_map() -> void:
	var forge := _forge
	var image: Image = await forge.render_image()
	if forge != _forge:
		return  # Window closed while rendering.
	var document := forge.document()
	var index := _map_index_by_id(_forge_map_id)
	var owner_id := _forge_map_id if index >= 0 else "%d" % Time.get_ticks_msec()
	var path := ForgeMaps.new_image_path(owner_id)
	var err := image.save_png(path)
	if err != OK:
		_show_error(tr("Could not write '%s': %s") % [path.get_file(), error_string(err)])
		return
	if index >= 0:
		Session.update_forge_map(index, document, path, image.get_width())
	else:
		var map := ForgeMaps.make_map(document, path, tr("Drawn map %d") % (_forge_map_count() + 1), image.get_width())
		Session.add_map(map)
		index = Session.maps.size() - 1
		_forge_map_id = map.map_id
		forge.editing_map = true
	Session.switch_master_map(index)
	_update_forge_title()
	forge.mark_saved(tr("Saved in the project as '%s'.") % Session.maps[index].name)

func _forge_map_count() -> int:
	var count := 0
	for map in Session.maps:
		if map.forge != null:
			count += 1
	return count

func _request_close_map_forge() -> void:
	if _forge != null and _forge.is_modified():
		_forge_discard_dialog.title = tr("Unsaved changes")
		_forge_discard_dialog.dialog_text = tr("The drawing has changes that are not in the project. Close it anyway?")
		_forge_discard_dialog.ok_button_text = tr("Discard")
		_forge_discard_dialog.popup_centered()
		return
	_close_map_forge()

func _close_map_forge() -> void:
	if _forge_window != null and is_instance_valid(_forge_window):
		_forge_window.queue_free()
	_forge_window = null
	_forge = null
	_forge_map_id = ""

func _on_file_new() -> void:
	_confirm_discard_changes(func() -> void:
		Session.new_project()
		# A new project starts with the audio folder's tracks, as the app does at
		# launch - not with an empty mixer.
		_load_audio_folder()
		_rebuild_audio())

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
	_save_layout()
	# Nothing unsaved but how the maps are framed: keep it quietly (028).
	var err := Session.keep_framing()
	if err != "":
		push_warning("Could not keep the framing: %s" % err)
	_confirm_discard_changes(func() -> void: get_tree().quit())

func _on_save_path_selected(path: String) -> void:
	_do_save(path)

func _on_open_path_selected(path: String) -> void:
	var err := Session.load_project(path)
	if err != "":
		_show_error(tr("Could not open '%s'.\n\n%s") % [path.get_file(), err])

func _do_save(path: String) -> void:
	var err := Session.save_project(path)
	if err != "":
		_show_error(tr("Save failed: the previous file was not touched.\n\n%s") % err)

func _confirm_discard_changes(on_confirmed: Callable) -> void:
	# What is being saved right now is not unsaved.
	Session.finish_autosave()
	if not Session.is_dirty:
		on_confirmed.call()
		return
	# The handler is connected once, in _setup_file_menu. A one-shot connection
	# made here survived a cancelled dialog, and the next request then failed
	# with "already connected".
	_on_discard_confirmed = on_confirmed
	_discard_dialog.popup_centered()

func _execute_discard() -> void:
	_on_discard_confirmed.call()

func _show_error(message: String) -> void:
	_show_message(tr("Error"), message)

func _show_message(title: String, message: String) -> void:
	_error_dialog.title = title
	_error_dialog.dialog_text = message
	_error_dialog.popup_centered()

# --- Audio ---

func _setup_audio() -> void:
	_load_audio_folder()
	# Connected once here: _rebuild_audio runs on every add, remove and load, and
	# reconnecting from there hit "already connected" on every call after the first.
	_audio_panel.track_toggled.connect(_on_track_toggled)
	_audio_panel.volume_changed.connect(_on_volume_changed)
	_audio_panel.track_removed.connect(_on_audio_track_removed)
	_rebuild_audio()
	_add_track_btn.pressed.connect(func() -> void:
		_audio_track_file_dialog.current_dir = _working_dir.path_join("audio")
		_audio_track_file_dialog.popup_centered())
	_audio_track_file_dialog.file_selected.connect(_on_audio_track_selected)

func _load_audio_folder() -> void:
	if Session.audio_tracks.is_empty():
		_ensure_audio_dir()
		Session.audio_tracks = AudioTrackData.make_from_directory(
				_working_dir.path_join("audio"))

func _on_audio_track_selected(path: String) -> void:
	var track := AudioTrackData.new()
	track.label = path.get_file().get_basename()
	track.audio_path = path
	Session.audio_tracks.append(track)
	Session.mark_dirty()
	_rebuild_audio()

## Bring the players and the mixer rows in line with Session.audio_tracks.
##
## Players are kept per track, not recreated. Recreating them stopped everything
## (adding a second track silenced the first while its button still said "on")
## and, once that was patched over, restarted the music from the top instead -
## both of which look exactly like audio breaking. Now a track that was already
## there is not touched at all, and only added or removed tracks gain or lose a
## player. The player is also the source of truth for what is playing, so a
## project reopened with stale flags shows silence as silence.
func _rebuild_audio() -> void:
	for track in _audio_players.keys():
		if not Session.audio_tracks.has(track):
			var gone := _audio_players[track] as AudioStreamPlayer
			if gone != null:
				gone.stop()
				gone.queue_free()
			_audio_players.erase(track)
	for track in Session.audio_tracks:
		if not _audio_players.has(track):
			var player := AudioStreamPlayer.new()
			add_child(player)
			_audio_players[track] = player
			player.finished.connect(_on_audio_finished.bind(track))
		track.is_playing = (_audio_players[track] as AudioStreamPlayer).playing
	_audio_panel.setup(Session.audio_tracks)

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
	if not track.is_playing:
		player.stop()
		return
	if not _start_track(track):
		# Say why, and put the button back: a silent failure behind a button that
		# shows "playing" is exactly the report this was written to fix.
		track.is_playing = false
		_audio_panel.setup(Session.audio_tracks)
		_show_message(tr("Audio"), tr("Could not play '%s'.\n\nSupported formats: %s.") % [
			track.audio_path.get_file() if track.audio_path != "" else track.label,
			", ".join(AudioTrackData.SUPPORTED_AUDIO_EXTS).to_upper()])

## Load the track if needed and play it at its slider's volume. Returns false
## when the file cannot be decoded.
func _start_track(track: AudioTrackData) -> bool:
	var player := _audio_players.get(track) as AudioStreamPlayer
	if player == null:
		return false
	if player.stream == null:
		player.stream = AudioTrackData.load_stream(track.audio_path)
		if player.stream == null:
			push_warning("AudioTrack '%s': cannot decode '%s'" % [track.label, track.audio_path])
			return false
	# The slider's value applies from the first note. Before, a track started at
	# full volume whatever the slider said, until the slider was touched.
	_apply_volume(player, track.volume)
	player.play()
	return true

func _on_volume_changed(track: AudioTrackData, value: float) -> void:
	var player := _audio_players.get(track) as AudioStreamPlayer
	if player != null:
		_apply_volume(player, value)

func _apply_volume(player: AudioStreamPlayer, value: float) -> void:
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

# --- Centre on the players (feature 022) ---

func _setup_center_players() -> void:
	_center_players_button.pressed.connect(_center_on_players)
	var refresh := func(_a = null, _b = null, _c = null) -> void: _update_center_players_button()
	Session.player_map_changed.connect(refresh)
	Session.player_added.connect(refresh)
	Session.player_removed.connect(refresh)
	Session.player_moved.connect(refresh)
	Session.project_loaded.connect(refresh)
	Session.project_cleared.connect(refresh)
	_update_center_players_button()

## Usable only when some player stands on the map the players are shown.
func _update_center_players_button() -> void:
	var idx := Session.player_map_index
	var any := false
	if idx >= 0 and idx < Session.maps.size():
		var map_id := Session.maps[idx].map_id
		for player in Session.players:
			if player.positions.has(map_id):
				any = true
				break
	_center_players_button.disabled = not any

## Pan the players' view onto the middle of their group. One shot rather than
## following them: a view that kept re-centring would fight every manual pan.
## The preview always shows the players' map, so its extent is the one to use.
func _center_on_players() -> void:
	var idx := Session.player_map_index
	if idx < 0 or idx >= Session.maps.size():
		return
	var map := Session.maps[idx]
	var origin := _preview_map_view.map_origin
	var size := _preview_map_view.map_size_px
	var center: Variant = PlayerFrame.group_center(map, Session.players, origin, size)
	if center == null:
		return
	var visible := PlayerFrame.visible_size(map, size, Session.player_viewport_px,
		Session.player_physical_ppcm, Session.player_zoom_factor)
	if visible != Vector2.ZERO:
		center = PlayerFrame.clamp_center(center, visible, size)
	Session.set_player_pan(center)

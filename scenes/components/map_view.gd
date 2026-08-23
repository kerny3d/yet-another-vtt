extends Node2D
class_name MapView
## MapView is the core rendering component for a VTT map.
##
## It displays:
##   1. The map background image
##   2. A square grid overlay
##   3. Player tokens
##   4. A fog-of-war layer
##
## MapView is shared between the master window and the player window.
## The only difference is the FogLayer's render_mode:
##   - Master window: FogLayer.MASTER (semi-transparent)
##   - Player window: FogLayer.PLAYER (opaque gray)
##
## Pan and zoom are applied to this node's position and scale.
## The viewport container above this node clips the visible region.

enum FogTool { NONE, PAINT_SINGLE, ERASE_SINGLE, PAINT_AREA, ERASE_AREA }

@export var fog_render_mode: FogLayer.RenderMode = FogLayer.RenderMode.MASTER

## True only for the master's small preview MapView. A preview cannot render a
## combat map at true physical scale (its screen differs from the players'), so
## it instead frames the same map region the players see (feature 008).
@export var is_master_preview: bool = false

@onready var _map_sprite: Sprite2D = $MapSprite
@onready var _grid: GridOverlay = $GridOverlay
@onready var _token_layer: Node2D = $TokenLayer
@onready var _fog: FogLayer = $FogLayer
@onready var _area_drag_overlay: Node2D = $AreaDragOverlay
@onready var _ping_layer: Node2D = $PingLayer

var active_fog_tool: FogTool = FogTool.NONE

## Feature 013: when true (master Ping tool active), a left-click pings instead of
## dragging tokens or painting fog.
var ping_mode: bool = false

var _cell_px: int = 70
var _map_size_px: Vector2 = Vector2.ZERO
var _grid_offset: Vector2 = Vector2.ZERO

var _fit_scale: float = 1.0

var map_size_px: Vector2:
	get: return _map_size_px

# The token currently being dragged on the master editing view (player or enemy).
var _dragging_token: TokenNode = null
var _drag_offset: Vector2 = Vector2.ZERO
var _drag_start_cell: Vector2i = Vector2i(-1, -1)

var _area_drag_active: bool = false
var _area_drag_start_cell: Vector2i = Vector2i.ZERO
var _area_drag_end_cell: Vector2i = Vector2i.ZERO

var _panning: bool = false

# Index of the map this view is currently showing (-1 = none).
var _current_map_index: int = -1

const ZOOM_STEP := 1.1
const ZOOM_MIN := 0.25
const ZOOM_MAX := 8.0

## Physical-scale constants (feature 008).
## A combat map cell is rendered at exactly this many centimetres on the
## physical player screen; conversions go through pixels-per-cm.
const CM_PER_COMBAT_CELL := 2.5
const CM_PER_INCH := 2.54
const CALIBRATION_REFERENCE_CM := 10.0

const TOKEN_SCENE := preload("res://scenes/components/token.tscn")
const PING_SCENE := preload("res://scenes/components/ping_marker.tscn")

func _ready() -> void:
	_fog.render_mode = fog_render_mode
	_area_drag_overlay.draw.connect(_draw_area_drag)

	if fog_render_mode == FogLayer.RenderMode.MASTER:
		Session.master_map_switched.connect(_on_map_switched)
	else:
		Session.player_map_changed.connect(_on_map_switched)

	Session.player_added.connect(_on_player_added)
	Session.player_removed.connect(_on_player_removed)
	Session.player_moved.connect(_on_player_moved)
	Session.player_updated.connect(_on_player_updated)
	Session.ping_placed.connect(_on_ping_placed)
	Session.enemy_added.connect(_on_enemy_added)
	Session.enemy_removed.connect(_on_enemy_removed)
	Session.enemy_moved.connect(_on_enemy_moved)
	Session.enemy_updated.connect(_on_enemy_updated)
	Session.fog_rect_changed.connect(_on_fog_rect_changed)
	if fog_render_mode == FogLayer.RenderMode.PLAYER:
		Session.player_zoom_changed.connect(_on_player_zoom_changed)
		Session.player_pan_changed.connect(_on_player_pan_changed)
		Session.player_physical_scale_changed.connect(_on_player_physical_scale_changed)
		Session.map_rotation_changed.connect(_on_map_rotation_changed)

	if fog_render_mode == FogLayer.RenderMode.MASTER:
		var map := Session.current_map()
		if map:
			_current_map_index = Session.master_map_index
			_load_map(map)
	else:
		var idx := Session.player_map_index
		if idx >= 0 and idx < Session.maps.size():
			_current_map_index = idx
			_load_map(Session.maps[idx])

# --- Map loading ---

func _on_map_switched(index: int, map: MapData) -> void:
	_current_map_index = index
	if map == null:
		_clear_map()
		return
	_load_map(map)
	if fog_render_mode != FogLayer.RenderMode.MASTER:
		if _is_combat_map():
			call_deferred("_render_combat")
		else:
			call_deferred("fit_to_viewport")

## The MapData this view is currently showing, or null.
func _current_map() -> MapData:
	if _current_map_index >= 0 and _current_map_index < Session.maps.size():
		return Session.maps[_current_map_index]
	return null

func _is_combat_map() -> bool:
	var map := _current_map()
	return map != null and int(map.map_type) == MapData.MapType.COMBAT

func _clear_map() -> void:
	_map_sprite.texture = null
	_map_size_px = Vector2.ZERO
	for child in _token_layer.get_children():
		child.queue_free()
	_clear_pings()
	_rebuild_grid()

func _load_map(map: MapData) -> void:
	position = Vector2.ZERO
	scale = Vector2.ONE
	rotation = _view_rotation_rad()
	_cell_px = map.grid_cell_px
	_grid_offset = Vector2(map.grid_offset_x, map.grid_offset_y)
	_fog.cell_size_px = _cell_px
	_fog.grid_offset = _grid_offset

	var prev_error := get_node_or_null("LoadError")
	if prev_error:
		prev_error.queue_free()

	if map.image_path != "":
		var tex := _load_texture(map.image_path)
		if tex:
			_map_sprite.texture = tex
			_map_size_px = Vector2(tex.get_width(), tex.get_height())
			_map_sprite.offset = _map_size_px * 0.5
		else:
			_map_sprite.texture = null
			_map_size_px = Vector2.ZERO
			var error_label := Label.new()
			error_label.name = "LoadError"
			error_label.text = "⚠ Could not load: %s" % map.image_path.get_file()
			add_child(error_label)

	_rebuild_grid()
	_clamp_pan()
	_rebuild_players()
	_rebuild_enemies()
	_clear_pings()

func _clamp_pan() -> void:
	if _map_size_px == Vector2.ZERO:
		return
	var vp := Vector2(get_viewport().size)
	var effective := _map_size_px * scale.x
	var excess := vp - effective
	position.x = excess.x * 0.5 if excess.x >= 0.0 else clampf(position.x, excess.x, 0.0)
	position.y = excess.y * 0.5 if excess.y >= 0.0 else clampf(position.y, excess.y, 0.0)

func _apply_zoom(factor: float, cursor_vp: Vector2) -> void:
	var new_scale_val := clampf(scale.x * factor, ZOOM_MIN, ZOOM_MAX)
	if is_equal_approx(new_scale_val, scale.x):
		return
	var cursor_local := to_local(cursor_vp)
	scale = Vector2(new_scale_val, new_scale_val)
	position = cursor_vp - cursor_local * new_scale_val
	_clamp_pan()

func _rebuild_grid() -> void:
	var map: MapData = null
	if _current_map_index >= 0 and _current_map_index < Session.maps.size():
		map = Session.maps[_current_map_index]
	_grid.cell_size_px = _cell_px
	_grid.map_size_px = _map_size_px
	_grid.offset = _grid_offset
	_grid.columns = map.grid_columns if map else 0
	_grid.rows = map.grid_rows if map else 0
	# Feature 008: the grid is a combat concept; ambient maps hide it.
	_grid.visible = map == null or int(map.map_type) == MapData.MapType.COMBAT
	_grid.queue_redraw()

func _rebuild_players() -> void:
	for child in _token_layer.get_children():
		child.queue_free()
	if _current_map_index < 0 or _current_map_index >= Session.maps.size():
		return
	var map_id := Session.maps[_current_map_index].map_id
	for player in Session.players:
		if player.positions.has(map_id):
			_spawn_player(player)

# --- Players ---

func _on_player_added(player: PlayerData) -> void:
	if _current_map_index < 0 or _current_map_index >= Session.maps.size():
		return
	var map_id := Session.maps[_current_map_index].map_id
	if player.positions.has(map_id):
		_spawn_player(player)

func _on_player_removed(player: PlayerData) -> void:
	if _dragging_token and _dragging_token.data == player:
		_dragging_token = null
		_drag_offset = Vector2.ZERO
		_drag_start_cell = Vector2i(-1, -1)
	for child in _token_layer.get_children():
		var t := child as TokenNode
		if t and t.data == player:
			t.queue_free()
			return

func _on_player_moved(player: PlayerData) -> void:
	if _current_map_index < 0 or _current_map_index >= Session.maps.size():
		return
	var map_id := Session.maps[_current_map_index].map_id
	for child in _token_layer.get_children():
		var t := child as TokenNode
		if t and t.data == player:
			t.setup(player, _cell_px, _show_token_initials())
			if player.positions.has(map_id):
				t.move_to_cell(player.positions[map_id], _cell_px, _grid_offset)
			return
	# Player had no token on this map yet — spawn one if they now have a position here.
	if player.positions.has(map_id):
		_spawn_player(player)

## Feature 009: only the actual Player Display shows in-token initials; the
## master editing view and the master preview show full names.
func _show_token_initials() -> bool:
	return fog_render_mode == FogLayer.RenderMode.PLAYER and not is_master_preview

## Re-render a token after its player's display attributes (e.g. name) changed.
func _on_player_updated(player: PlayerData) -> void:
	for child in _token_layer.get_children():
		var t := child as TokenNode
		if t and t.data == player:
			t.setup(player, _cell_px, _show_token_initials())
			return

# --- Ping marker (feature 013) ---
#
# Markers live in PingLayer, which is the last child of MapView (above FogLayer),
# so they draw over the fog. They are positioned in normalized map coordinates, so
# every surface (player, preview, master editing) places them at the same map point
# under any pan / physical scale / rotation.
func _on_ping_placed(map_index: int, norm_pos: Vector2) -> void:
	if map_index != _current_map_index or _map_size_px == Vector2.ZERO:
		return
	var marker := PING_SCENE.instantiate() as PingMarker
	_ping_layer.add_child(marker)
	marker.position = norm_pos * _map_size_px
	marker.start(_cell_px)

func _clear_pings() -> void:
	for child in _ping_layer.get_children():
		child.queue_free()

func _on_fog_rect_changed(map_index: int) -> void:
	if map_index == _current_map_index:
		_fog.queue_redraw()

func _spawn_player(player: PlayerData) -> void:
	var map_id := Session.maps[_current_map_index].map_id
	var node := TOKEN_SCENE.instantiate() as TokenNode
	_token_layer.add_child(node)
	node.setup(player, _cell_px, _show_token_initials())
	node.move_to_cell(player.positions[map_id], _cell_px, _grid_offset)

# --- Enemies (feature 010) ---
#
# Enemy tokens live in _token_layer, which sits BELOW the FogLayer. In player
# render mode the fog is opaque, so an enemy on a fog-covered cell is hidden.
# Crucially — unlike always-visible player tokens — enemies are never registered
# in FogLayer's reveal exception, so they NEVER punch a hole in the fog: they
# stay concealed until the master manually erases the fog over their cell.

## Enemy names are shown only on the master's surfaces (editing view + preview),
## never on the actual Player Display.
func _show_enemy_name() -> bool:
	return fog_render_mode == FogLayer.RenderMode.MASTER or is_master_preview

func _rebuild_enemies() -> void:
	if _current_map_index < 0 or _current_map_index >= Session.maps.size():
		return
	for enemy in Session.maps[_current_map_index].enemies:
		_spawn_enemy(enemy)

func _spawn_enemy(enemy: EnemyData) -> void:
	var node := TOKEN_SCENE.instantiate() as TokenNode
	_token_layer.add_child(node)
	node.setup_enemy(enemy, _cell_px, _show_enemy_name())
	node.move_to_cell(enemy.cell, _cell_px, _grid_offset, enemy.size)

func _enemy_token(enemy: EnemyData) -> TokenNode:
	for child in _token_layer.get_children():
		var t := child as TokenNode
		if t and t.is_enemy() and t.enemy == enemy:
			return t
	return null

func _on_enemy_added(map_index: int, enemy: EnemyData) -> void:
	if map_index == _current_map_index:
		_spawn_enemy(enemy)

func _on_enemy_removed(map_index: int, enemy: EnemyData) -> void:
	if _dragging_token and _dragging_token.enemy == enemy:
		_dragging_token = null
	var t := _enemy_token(enemy)
	if t:
		t.queue_free()

func _on_enemy_moved(enemy: EnemyData) -> void:
	var t := _enemy_token(enemy)
	if t:
		t.move_to_cell(enemy.cell, _cell_px, _grid_offset, enemy.size)

func _on_enemy_updated(enemy: EnemyData) -> void:
	var t := _enemy_token(enemy)
	if t:
		t.setup_enemy(enemy, _cell_px, _show_enemy_name())
		t.move_to_cell(enemy.cell, _cell_px, _grid_offset, enemy.size)

# --- Grid helpers ---

## Apply updated grid configuration from map without reloading the image or resetting pan/zoom.
func apply_grid_config(map: MapData) -> void:
	_cell_px = map.grid_cell_px
	_grid_offset = Vector2(map.grid_offset_x, map.grid_offset_y)
	_fog.cell_size_px = _cell_px
	_fog.grid_offset = _grid_offset
	_fog.queue_redraw()
	_rebuild_grid()
	_rebuild_players()
	_rebuild_enemies()

func _is_valid_drop(cell: Vector2i, map_id: String) -> bool:
	# Feature 014: an N×N enemy must fit its whole footprint; the top-left is `cell`
	# and the bottom-right is cell + (N-1, N-1). Players/1×1 use N = 1.
	var footprint := 1
	if _dragging_token and _dragging_token.is_enemy():
		footprint = _dragging_token.enemy.size
	var far := cell + Vector2i(footprint - 1, footprint - 1)
	# Reject if outside map bounds (when explicit grid size is set).
	if _current_map_index >= 0 and _current_map_index < Session.maps.size():
		var map := Session.maps[_current_map_index]
		if map.grid_columns > 0 and (cell.x < 0 or far.x >= map.grid_columns):
			return false
		if map.grid_rows > 0 and (cell.y < 0 or far.y >= map.grid_rows):
			return false
	# Also reject if the footprint is outside the image area.
	if _map_size_px != Vector2.ZERO and _cell_px > 0:
		var max_col := int(_map_size_px.x / _cell_px)
		var max_row := int(_map_size_px.y / _cell_px)
		if cell.x < 0 or far.x >= max_col or cell.y < 0 or far.y >= max_row:
			return false
	# Reject if occupied by another player. Enemies may share a cell with players
	# and are allowed to stack, so occupancy only constrains player drags.
	if _dragging_token == null or not _dragging_token.is_enemy():
		for player in Session.players:
			if _dragging_token and player == _dragging_token.data:
				continue
			if player.positions.get(map_id) == cell:
				return false
	return true

func _load_texture(path: String) -> Texture2D:
	if path.begins_with("res://"):
		return load(path) as Texture2D
	var image := Image.load_from_file(path)
	if image == null:
		return null
	return ImageTexture.create_from_image(image)

func _fog_cell_at(local_pos: Vector2) -> Vector2i:
	return Vector2i(
		floori((local_pos.x - _grid_offset.x) / _cell_px),
		floori((local_pos.y - _grid_offset.y) / _cell_px)
	)

# --- Area drag overlay drawing ---

func _draw_area_drag() -> void:
	if not _area_drag_active:
		return
	var tl := Vector2(
		_grid_offset.x + min(_area_drag_start_cell.x, _area_drag_end_cell.x) * _cell_px,
		_grid_offset.y + min(_area_drag_start_cell.y, _area_drag_end_cell.y) * _cell_px
	)
	var br := Vector2(
		_grid_offset.x + (max(_area_drag_start_cell.x, _area_drag_end_cell.x) + 1) * _cell_px,
		_grid_offset.y + (max(_area_drag_start_cell.y, _area_drag_end_cell.y) + 1) * _cell_px
	)
	var rect := Rect2(tl, br - tl)
	var is_erase := active_fog_tool == FogTool.ERASE_AREA
	var color := Color(0.2, 0.6, 1.0, 0.35) if not is_erase else Color(1.0, 0.4, 0.2, 0.35)
	_area_drag_overlay.draw_rect(rect, color)
	_area_drag_overlay.draw_rect(rect, Color(color.r, color.g, color.b, 0.9), false, 2.0)

# --- Input ---

## Scale and center the map to fill the current viewport exactly (used by player window).
# --- Rotation (feature 011) ---
#
# Rotation is a display transform applied only to player-facing views (PLAYER
# render mode = player window + preview); the MASTER editing view stays upright.
# A map-local point maps to viewport space as
#     world = position + R(θ)·(scale·local)
# so framing solves `position = viewport_center − R(θ)·(scale·center_map)`.
# At 90°/270° the visible region's width and height swap, captured by the
# oriented viewport size.

func _view_rotation_rad() -> float:
	if fog_render_mode != FogLayer.RenderMode.PLAYER:
		return 0.0
	var map := _current_map()
	return deg_to_rad(map.rotation_degrees) if map else 0.0

## Viewport size mapped into map axes: swapped at 90°/270°, unchanged at 0°/180°.
func _oriented_viewport_size() -> Vector2:
	var vp := Vector2(get_viewport().size)
	var quarter := 0
	var map := _current_map()
	if fog_render_mode == FogLayer.RenderMode.PLAYER and map:
		quarter = (int(round(map.rotation_degrees / 90.0)) % 4 + 4) % 4
	if quarter == 1 or quarter == 3:
		return Vector2(vp.y, vp.x)
	return vp

func fit_to_viewport() -> void:
	if _map_size_px == Vector2.ZERO:
		return
	var vp := _oriented_viewport_size()
	if vp.x == 0.0 or vp.y == 0.0:
		return
	var fit: float = min(vp.x / _map_size_px.x, vp.y / _map_size_px.y)
	_fit_scale = fit
	scale = Vector2(fit, fit)
	apply_player_pan(Session.player_view_center)

func apply_player_zoom_factor(factor: float) -> void:
	if _fit_scale <= 0.0 or _map_size_px == Vector2.ZERO:
		return
	scale = Vector2(_fit_scale * factor, _fit_scale * factor)
	apply_player_pan(Session.player_view_center)

## Feature 008: scale a combat map so one grid cell measures CM_PER_COMBAT_CELL
## on the physical player screen. The Node2D scale converts a source-image cell
## (grid_cell_px) into physical on-screen pixels (player_physical_ppcm cm⁻¹).
func apply_combat_physical_scale() -> void:
	if _map_size_px == Vector2.ZERO or _cell_px <= 0:
		return
	var ppcm := Session.player_physical_ppcm
	if ppcm <= 0.0:
		return
	var physical_cell_px := ppcm * CM_PER_COMBAT_CELL
	var combat_scale := physical_cell_px / float(_cell_px)
	scale = Vector2(combat_scale, combat_scale)
	apply_player_pan(Session.player_view_center)

## Combat rendering entry point: the real player window uses true physical scale;
## the master preview frames the players' visible region instead. Feature 008.
func _render_combat() -> void:
	if is_master_preview:
		apply_preview_framing()
	else:
		apply_combat_physical_scale()

## Frame the same map rectangle the players currently see (their on-screen size
## divided by the combat physical scale), fitted into this preview viewport.
func apply_preview_framing() -> void:
	if _map_size_px == Vector2.ZERO or _cell_px <= 0:
		return
	var ppcm := Session.player_physical_ppcm
	var player_vp := Session.player_viewport_px
	if ppcm <= 0.0 or player_vp == Vector2.ZERO:
		return
	var combat_scale := (ppcm * CM_PER_COMBAT_CELL) / float(_cell_px)
	# Orient the player window's on-screen size the same way this preview rotates,
	# so the framed region matches what the players actually see (feature 011).
	var quarter := (int(round(_current_map().rotation_degrees / 90.0)) % 4 + 4) % 4 if _current_map() else 0
	var oriented_player_vp := Vector2(player_vp.y, player_vp.x) if (quarter == 1 or quarter == 3) else player_vp
	var visible_map_px := oriented_player_vp / combat_scale
	var vp := _oriented_viewport_size()
	if visible_map_px.x <= 0.0 or visible_map_px.y <= 0.0:
		return
	var preview_scale: float = min(vp.x / visible_map_px.x, vp.y / visible_map_px.y)
	scale = Vector2(preview_scale, preview_scale)
	apply_player_pan(Session.player_view_center)

## Frame the map so `norm_center` (normalized map point) sits at the viewport
## center, accounting for the view rotation. Clamps the center so the map still
## covers the viewport where it is larger than the visible region.
func apply_player_pan(norm_center: Vector2) -> void:
	if _map_size_px == Vector2.ZERO or scale.x <= 0.0:
		return
	var theta := _view_rotation_rad()
	rotation = theta
	# Visible region size in map units (oriented viewport back-projected by scale).
	var visible_map := _oriented_viewport_size() / scale.x
	var half_norm := (visible_map / _map_size_px) * 0.5
	var clamped := Vector2(
		0.5 if half_norm.x >= 0.5 else clampf(norm_center.x, half_norm.x, 1.0 - half_norm.x),
		0.5 if half_norm.y >= 0.5 else clampf(norm_center.y, half_norm.y, 1.0 - half_norm.y)
	)
	var center_map := _map_size_px * clamped
	var vp := Vector2(get_viewport().size)
	position = vp * 0.5 - (center_map * scale.x).rotated(theta)

## Feature 008: re-apply the correct render for the current map type (used by a
## PLAYER-mode view — preview or player window — when the map type changes).
func refresh_render() -> void:
	if fog_render_mode == FogLayer.RenderMode.MASTER:
		return
	_rebuild_grid()
	if _is_combat_map():
		_render_combat()
	else:
		fit_to_viewport()
		apply_player_zoom_factor(Session.player_zoom_factor)

func _on_player_zoom_changed(factor: float) -> void:
	# Feature 008: free zoom applies only to ambient maps; a combat map's scale
	# is fixed by the physical calibration and must never be overridden.
	if _is_combat_map():
		return
	apply_player_zoom_factor(factor)

func _on_player_pan_changed(norm_center: Vector2) -> void:
	apply_player_pan(norm_center)

func _on_player_physical_scale_changed(_ppcm: float, _calibrated: bool) -> void:
	if _is_combat_map():
		_render_combat()

## Feature 011: the player-facing map's rotation changed — re-apply orientation
## and reframe. Only affects PLAYER-mode views showing that map.
func _on_map_rotation_changed(map_index: int, _degrees: int) -> void:
	if map_index == _current_map_index:
		refresh_render()

func _unhandled_input(event: InputEvent) -> void:
	if fog_render_mode != FogLayer.RenderMode.MASTER:
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_panning = mb.pressed
			get_viewport().set_input_as_handled()
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_apply_zoom(ZOOM_STEP, get_viewport().get_mouse_position())
			get_viewport().set_input_as_handled()
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_apply_zoom(1.0 / ZOOM_STEP, get_viewport().get_mouse_position())
			get_viewport().set_input_as_handled()
			return

	if event is InputEventMouseMotion and _panning:
		position += (event as InputEventMouseMotion).relative
		_clamp_pan()
		get_viewport().set_input_as_handled()
		return

	if fog_render_mode != FogLayer.RenderMode.MASTER:
		return
	if _cell_px <= 0:
		return

	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and ke.keycode == KEY_ESCAPE and _area_drag_active:
			_area_drag_active = false
			_area_drag_overlay.queue_redraw()
			get_viewport().set_input_as_handled()
			return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_handle_left_press(mb.global_position)
			else:
				_handle_left_release()
			get_viewport().set_input_as_handled()

	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if mm.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_handle_left_drag(mm.global_position)
			get_viewport().set_input_as_handled()

func _handle_left_press(global_pos: Vector2) -> void:
	var local_pos := to_local(global_pos)

	# Feature 013: Ping tool takes precedence over drag/fog when active.
	if ping_mode:
		if _map_size_px != Vector2.ZERO:
			Session.ping(_current_map_index, local_pos / _map_size_px)
		return

	match active_fog_tool:
		FogTool.PAINT_AREA, FogTool.ERASE_AREA:
			if _map_size_px != Vector2.ZERO:
				_area_drag_active = true
				_area_drag_start_cell = _fog_cell_at(local_pos)
				_area_drag_end_cell = _area_drag_start_cell
				_area_drag_overlay.queue_redraw()
			return
		FogTool.PAINT_SINGLE:
			if _map_size_px != Vector2.ZERO:
				Session.paint_fog(_current_map_index, _fog_cell_at(local_pos), true)
			return
		FogTool.ERASE_SINGLE:
			if _map_size_px != Vector2.ZERO:
				Session.paint_fog(_current_map_index, _fog_cell_at(local_pos), false)
			return

	# No fog tool — try token drag.
	if _current_map_index < 0 or _current_map_index >= Session.maps.size():
		return
	var map_id := Session.maps[_current_map_index].map_id
	for child in _token_layer.get_children():
		var t := child as TokenNode
		if t == null:
			continue
		var half := _cell_px * 0.5
		if (local_pos - t.position).length() <= half:
			_dragging_token = t
			_drag_offset = local_pos - t.position
			# Record start cell for snap-back on invalid drop.
			if t.is_enemy():
				_drag_start_cell = t.enemy.cell
			else:
				_drag_start_cell = t.data.positions.get(map_id, Vector2i(-1, -1))
			return

func _handle_left_drag(global_pos: Vector2) -> void:
	var local_pos := to_local(global_pos)

	match active_fog_tool:
		FogTool.PAINT_AREA, FogTool.ERASE_AREA:
			if _area_drag_active:
				_area_drag_end_cell = _fog_cell_at(local_pos)
				_area_drag_overlay.queue_redraw()
			return
		FogTool.PAINT_SINGLE:
			if _map_size_px != Vector2.ZERO:
				Session.paint_fog(_current_map_index, _fog_cell_at(local_pos), true)
			return
		FogTool.ERASE_SINGLE:
			if _map_size_px != Vector2.ZERO:
				Session.paint_fog(_current_map_index, _fog_cell_at(local_pos), false)
			return

	if _dragging_token != null:
		_dragging_token.position = local_pos - _drag_offset

func _handle_left_release() -> void:
	match active_fog_tool:
		FogTool.PAINT_AREA, FogTool.ERASE_AREA:
			if _area_drag_active and _current_map_index >= 0:
				var tl := Vector2i(
					min(_area_drag_start_cell.x, _area_drag_end_cell.x),
					min(_area_drag_start_cell.y, _area_drag_end_cell.y)
				)
				var br := Vector2i(
					max(_area_drag_start_cell.x, _area_drag_end_cell.x),
					max(_area_drag_start_cell.y, _area_drag_end_cell.y)
				)
				var hidden := active_fog_tool == FogTool.PAINT_AREA
				Session.paint_fog_rect(_current_map_index, tl, br, hidden)
			_area_drag_active = false
			_area_drag_overlay.queue_redraw()
			return

	if _dragging_token == null:
		return
	if _current_map_index < 0 or _current_map_index >= Session.maps.size():
		_dragging_token = null
		return
	var map_id := Session.maps[_current_map_index].map_id
	var t := _dragging_token
	# Feature 014: for an N×N enemy the node sits at the block center, so derive the
	# top-left cell from the block's top-left corner; players use the cell under the token.
	var target_cell: Vector2i
	var size := 1
	if t.is_enemy():
		size = t.enemy.size
		var rel := (t.position - _grid_offset - Vector2(size, size) * (_cell_px * 0.5)) / float(_cell_px)
		target_cell = Vector2i(roundi(rel.x), roundi(rel.y))
	else:
		target_cell = _fog_cell_at(t.position)
	if _is_valid_drop(target_cell, map_id):
		if t.is_enemy():
			Session.move_enemy(t.enemy, target_cell)
		else:
			Session.move_player(t.data, map_id, target_cell)
	elif _drag_start_cell != Vector2i(-1, -1):
		# Snap back to original cell.
		t.move_to_cell(_drag_start_cell, _cell_px, _grid_offset, size)
	_dragging_token = null
	_drag_offset = Vector2.ZERO
	_drag_start_cell = Vector2i(-1, -1)

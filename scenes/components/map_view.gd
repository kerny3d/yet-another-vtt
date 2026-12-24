extends Node2D
class_name MapView
## MapView is the core rendering component for a VTT map.
##
## It displays:
##   1. The map background image
##   2. The global square grid overlay
##   3. Player tokens
##   4. A fog-of-war layer
##
## COORDINATE SPACE (feature 017): this node's local space IS grid space. The
## grid is global and fixed - cell (c, r) always covers (c, r) * GRID_CELL_UNIT -
## while the map IMAGE is the thing that moves: it is a child sprite carrying the
## map's alignment (scale = map_scale, position = map_offset). So cells, fog and
## tokens never shift when the master realigns a map; only the picture does.
##
## MapView is shared between the master window and the player window.
## The only difference is the FogLayer's render_mode:
##   - Master window: FogLayer.MASTER (semi-transparent)
##   - Player window: FogLayer.PLAYER (opaque gray)
##
## Pan and zoom are applied to this node's position and scale.
## The viewport container above this node clips the visible region.

enum FogTool { NONE, PAINT_SINGLE, ERASE_SINGLE, PAINT_AREA, ERASE_AREA }

## How opaque a hidden enemy is on the master's view (feature 028).
const HIDDEN_ENEMY_ALPHA := 0.45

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

## The hour's light and the fires (feature 031), right over the picture.
var _lighting := LightLayer.new()

var active_fog_tool: FogTool = FogTool.NONE
## The fog action of the stroke in progress: active_fog_tool, or its opposite
## when Alt was held as the stroke began (feature 022). Fixed for the whole
## stroke, so letting go of Alt half way does not flip it mid-drag.
var _stroke_tool: FogTool = FogTool.NONE

## Feature 013: when true (master Ping tool active), a left-click pings instead of
## dragging tokens or painting fog.

## Feature 035 (032 before): with no fog tool chosen, a double click pings -
## on an empty spot or on a token. A press that moves further than this (in
## screen pixels) is a drag instead.
const CLICK_SLOP_PX := 6.0

## Feature 037: placing by click. While a placement is pending the next left
## click on the master's map puts the token there instead of doing anything
## else; the right button gives up. `done` is true when something was placed.
signal placement_finished(done: bool)
var _placement: Callable = Callable()
var _placement_size := 1
var _click_pending := false
var _click_start := Vector2.ZERO

## Feature 017: when true (master Align tool active), dragging moves the map image
## under the fixed grid and the wheel scales it, instead of the usual editing
## interactions. Strictly opt-in: with it off, nothing can move the image.
var align_mode: bool = false

var _align_dragging: bool = false
var _align_grab_offset: Vector2 = Vector2.ZERO

## Grid-space units per cell. Mirrors MapData so the grid, the fog and the
## tokens all agree on one lattice.
const GRID_CELL_UNIT := MapData.GRID_CELL_UNIT

## Size of the source image in its own pixels.
var _image_size_px: Vector2 = Vector2.ZERO
## Top-left corner of the image in grid space (= the map's alignment offset).
var _map_origin: Vector2 = Vector2.ZERO
## Size of the image in grid space (image pixels scaled by the alignment).
var _map_size_px: Vector2 = Vector2.ZERO

var _fit_scale: float = 1.0

var map_size_px: Vector2:
	get: return _map_size_px

## Top-left corner of the map image in grid space.
var map_origin: Vector2:
	get: return _map_origin

# The token currently being dragged on the master editing view (player or enemy).
var _dragging_token: TokenNode = null
var _drag_offset: Vector2 = Vector2.ZERO
var _drag_start_cell: Vector2i = Vector2i.ZERO
## Whether _drag_start_cell holds a real cell. A flag rather than a (-1, -1)
## sentinel: with the global grid a map can start at negative cells, and a
## token standing on (-1, -1) would not snap back after an invalid drop.
var _has_drag_start := false

var _area_drag_active: bool = false
var _area_drag_start_cell: Vector2i = Vector2i.ZERO
var _area_drag_end_cell: Vector2i = Vector2i.ZERO

var _panning: bool = false

## Feature 022: the players' screen outlined on the master's main view, the rest
## dimmed - drawn only there, never on a player-facing view. Empty when the
## master is looking at a map other than the players' one, or the player window's
## size is not known yet.
var _player_frame := Rect2()
var _player_frame_overlay: Node2D = null
var _frame_dragging := false
var _frame_grab_offset := Vector2.ZERO

const PLAYER_FRAME_COLOR := Color("4a90d9")
const PLAYER_FRAME_DIM := Color(0, 0, 0, 0.45)
const PLAYER_FRAME_WIDTH_PX := 2.0
## How close to the outline, in screen pixels, a press grabs the frame.
const PLAYER_FRAME_GRAB_PX := 8.0
const PLAYER_FRAME_TAB_FONT := 13
const PLAYER_FRAME_TAB_PAD := Vector2(8, 3)

# Index of the map this view is currently showing (-1 = none).
var _current_map_index: int = -1
var _area_preview := AreaLayer.new()
## Feature 041: with the Ruler tool a drag measures instead of anything else.
var ruler_mode := false
var _ruler_dragging := false
var _ruler_layer := RulerLayer.new()
## Feature 047: the circle of the ruler's length, under the area and the tokens.
var _ruler_area := AreaLayer.new()
## Feature 044: dragging a handle - the area's, or the ruler's tip.
var _area_grip_dragging := false
var _area_grip_cell := Vector2i.ZERO
const HANDLE_HIT_FRACTION := 0.38

const ZOOM_STEP := 1.1
const ZOOM_MIN := 0.25
const ZOOM_MAX := 8.0

## Feature 017: how much one wheel notch resizes the map image while aligning.
## Finer than the view zoom, because aligning is a precision task.
const ALIGN_SCALE_STEP := 1.02

## Physical-scale constants (feature 008).
## A combat map cell is rendered at exactly this many centimetres on the
## physical player screen; conversions go through pixels-per-cm.
const CM_PER_COMBAT_CELL := 2.5
const CM_PER_INCH := 2.54
const CALIBRATION_REFERENCE_CM := 10.0

## On-screen thickness of the grid lines on the player display (feature 022).
const PLAYER_GRID_LINE_PX := 2.0

const TOKEN_SCENE := preload("res://scenes/components/token.tscn")
const PING_SCENE := preload("res://scenes/components/ping_marker.tscn")

func _notification(what: int) -> void:
	# The players' frame carries a word (feature 023).
	if what == NOTIFICATION_TRANSLATION_CHANGED and _player_frame_overlay != null:
		_player_frame_overlay.queue_redraw()

func _ready() -> void:
	_fog.render_mode = fog_render_mode
	# The projected grid is seen from across a table, often through a projector
	# that rescales the picture: two pixels survive that where one may not.
	if fog_render_mode == FogLayer.RenderMode.PLAYER and not is_master_preview:
		_grid.line_width_px = PLAYER_GRID_LINE_PX
	_area_drag_overlay.draw.connect(_draw_area_drag)
	add_child(_lighting)
	move_child(_lighting, _map_sprite.get_index() + 1)
	# Feature 040: under the tokens, so the shape never hides who stands in it.
	add_child(_area_preview)
	move_child(_area_preview, _token_layer.get_index())
	# Above tokens and fog, below the pings.
	add_child(_ruler_layer)
	move_child(_ruler_layer, _ping_layer.get_index())
	_ruler_area.fill = RulerLayer.AREA_FILL
	_ruler_area.edge = RulerLayer.AREA_EDGE
	_ruler_area.dashed = true
	add_child(_ruler_area)
	move_child(_ruler_area, _area_preview.get_index())
	# The area's handle above the ruler: where they meet, it is the one taken.
	add_child(_area_preview.grip)
	move_child(_area_preview.grip, _ping_layer.get_index())
	_ruler_layer.show_handle = _edits_measures()
	_area_preview.grip.show_handle = _edits_measures()
	Session.area_changed.connect(_refresh_area)
	Session.diagonal_rule_changed.connect(_refresh_area)
	Session.player_moved.connect(func(_p: PlayerData) -> void: _refresh_area())
	Session.enemy_moved.connect(func(_e: EnemyData) -> void: _refresh_area())
	Session.enemy_updated.connect(func(_e: EnemyData) -> void: _refresh_area())
	Session.map_alignment_changed.connect(func(_i: int) -> void: _refresh_area())
	Session.ruler_changed.connect(_refresh_ruler)
	Session.diagonal_rule_changed.connect(_refresh_ruler)
	Session.map_alignment_changed.connect(func(_i: int) -> void: _refresh_ruler())
	Session.map_time_changed.connect(_on_map_time_changed)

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
	Session.map_alignment_changed.connect(_on_map_alignment_changed)
	Session.map_image_changed.connect(_on_map_image_changed)
	if fog_render_mode == FogLayer.RenderMode.PLAYER:
		Session.player_zoom_changed.connect(_on_player_zoom_changed)
		Session.player_pan_changed.connect(_on_player_pan_changed)
		Session.player_physical_scale_changed.connect(_on_player_physical_scale_changed)
		Session.map_rotation_changed.connect(_on_map_rotation_changed)
	else:
		_setup_player_frame()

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
	_refresh_ruler()
	_refresh_area()

# --- Ruler and its area (features 041-042) ---

func ruler_layer() -> RulerLayer:
	return _ruler_layer

func area_layer() -> AreaLayer:
	return _area_preview

## The ruler, shown on the map it belongs to; to the players only if they can
## see where it started (not a hidden NPC).
func _refresh_ruler() -> void:
	var ruler: Dictionary = Session.ruler
	if ruler.is_empty() or int(ruler["map_index"]) != _current_map_index \
			or (_for_players() and not ruler["players_see"]):
		_ruler_layer.clear()
		_ruler_area.clear()
		return
	var origin: Array = ruler["origin"]
	var start := Vector2.ZERO
	for c in origin:
		start += Vector2(c) + Vector2(0.5, 0.5)
	start /= origin.size()
	var metres := Session.ruler_metres()
	_ruler_layer.set_line(start, ruler["to"], metres, GRID_CELL_UNIT)
	if metres <= 0.0:
		_ruler_area.clear()
	else:
		_ruler_area.set_cells(AreaOfEffect.cells(origin, metres, Session.diagonal_rule,
			map_cell_rect(), true), "", GRID_CELL_UNIT)

func ruler_area_layer() -> AreaLayer:
	return _ruler_area

# --- Area (features 040, 044) ---

func area_grip() -> AreaLayer.Grip:
	return _area_preview.grip

## Shown when it belongs to the map on this view; on the players' screen only
## if they may see where it starts (not the range of a hidden NPC).
func _refresh_area() -> void:
	var area: Dictionary = Session.area
	if area.is_empty() or int(area["map_index"]) != _current_map_index:
		_area_preview.clear()
		return
	var origin := Session.area_origin()
	if origin["cells"].is_empty() or (_for_players() and not origin["players_see"]):
		_area_preview.clear()
		return
	var metres := float(area["metres"])
	var cells := AreaOfEffect.cells(origin["cells"], metres, Session.diagonal_rule,
		map_cell_rect(), true)
	_area_preview.set_cells(cells, "%d m" % int(metres), GRID_CELL_UNIT)

func _for_players() -> bool:
	return fog_render_mode == FogLayer.RenderMode.PLAYER or is_master_preview

## Only the master's own map has handles to take.
func _edits_measures() -> bool:
	return fog_render_mode == FogLayer.RenderMode.MASTER and not is_master_preview

func _near(local_pos: Vector2, point: Vector2) -> bool:
	return local_pos.distance_to(point) <= GRID_CELL_UNIT * HANDLE_HIT_FRACTION

func _on_area_grip(local_pos: Vector2) -> bool:
	return _edits_measures() and _area_preview.grip.is_showing() \
		and _near(local_pos, _area_preview.grip.point())

func _on_ruler_tip(local_pos: Vector2) -> bool:
	return _edits_measures() and _ruler_layer.is_showing() \
		and _near(local_pos, _ruler_layer.tip_point())

func _on_ruler_arrow(local_pos: Vector2) -> bool:
	if not _edits_measures() or not _ruler_layer.is_showing():
		return false
	var a := _ruler_layer.start_point()
	var b := _ruler_layer.tip_point()
	var closest := Geometry2D.get_closest_point_to_segment(local_pos, a, b)
	return local_pos.distance_to(closest) <= GRID_CELL_UNIT * HANDLE_HIT_FRACTION * 0.6 \
		or _near(local_pos, a)

## A right click on a handle or on the arrow takes that one away; anywhere
## else it pans, as before. True when it took something away.
func _handle_right_press(global_pos: Vector2) -> bool:
	var local_pos := to_local(global_pos)
	if _on_area_grip(local_pos):
		Session.clear_area()
		return true
	if _on_ruler_tip(local_pos) or _on_ruler_arrow(local_pos):
		Session.clear_ruler()
		return true
	return false

# --- Map loading ---

func _on_map_switched(index: int, map: MapData) -> void:
	_current_map_index = index
	_refresh_ruler()
	_refresh_area()
	if map == null:
		_clear_map()
		return
	_load_map(map)
	_refresh_ruler()
	_refresh_area()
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
	_lighting.clear()
	_lighting.set_area(Rect2())
	_map_sprite.texture = null
	_image_size_px = Vector2.ZERO
	_map_size_px = Vector2.ZERO
	_map_origin = Vector2.ZERO
	for child in _token_layer.get_children():
		child.queue_free()
	_clear_pings()
	_rebuild_grid()
	_update_player_frame()

func _load_map(map: MapData) -> void:
	position = Vector2.ZERO
	scale = Vector2.ONE
	rotation = _view_rotation_rad()
	_fog.cell_size_px = int(GRID_CELL_UNIT)

	var prev_error := get_node_or_null("LoadError")
	if prev_error:
		prev_error.queue_free()

	_map_sprite.texture = null
	_image_size_px = Vector2.ZERO
	if map.image_path != "":
		var tex := _load_texture(map.image_path)
		if tex:
			_map_sprite.texture = tex
			_image_size_px = Vector2(tex.get_width(), tex.get_height())
			# Shift the sprite so its top-left - not its center - sits at the node
			# position, which is what the alignment offset addresses.
			_map_sprite.offset = _image_size_px * 0.5
		else:
			var error_label := Label.new()
			error_label.name = "LoadError"
			error_label.text = tr("⚠ Could not load: %s") % map.image_path.get_file()
			add_child(error_label)

	apply_alignment(map)
	_clamp_pan()
	_clear_pings()
	if _records_master_view() and map.master_zoom > 0.0:
		# The viewport may not have its size yet while a project is opening.
		_restore_master_view.call_deferred(map)

## Feature 028: the master's editing view remembers, per map, how it was
## framed - the preview and the players' views are framed by other means.
func _records_master_view() -> bool:
	return fog_render_mode == FogLayer.RenderMode.MASTER and not is_master_preview

func _restore_master_view(map: MapData) -> void:
	if not is_inside_tree() or _current_map() != map or map.master_zoom <= 0.0:
		return
	var zoom := clampf(map.master_zoom, ZOOM_MIN, ZOOM_MAX)
	scale = Vector2(zoom, zoom)
	position = Vector2(get_viewport().size) * 0.5 - map.master_center * zoom
	_clamp_pan()
	if _player_frame_overlay:
		_player_frame_overlay.queue_redraw()

func _record_master_view() -> void:
	if not _records_master_view() or _current_map() == null or not is_inside_tree():
		return
	Session.set_master_view(_current_map_index, scale.x, to_local(Vector2(get_viewport().size) * 0.5))

## The cell at the centre of the master's view: where new tokens go (028).
func view_center_cell() -> Vector2i:
	var centre := to_local(Vector2(get_viewport().size) * 0.5)
	return Vector2i(floori(centre.x / GRID_CELL_UNIT), floori(centre.y / GRID_CELL_UNIT))

func _clamp_pan() -> void:
	if not is_inside_tree():
		return  # Torn down (e.g. the player window closing): no viewport to frame against.
	if _map_size_px == Vector2.ZERO:
		return
	var vp := Vector2(get_viewport().size)
	var effective := _map_size_px * scale.x
	var excess := vp - effective
	# The image no longer starts at the local origin, so the whole valid range of
	# positions is shifted by where its top-left lands on screen.
	var base := -_map_origin * scale.x
	position.x = base.x + excess.x * 0.5 if excess.x >= 0.0 else clampf(position.x, base.x + excess.x, base.x)
	position.y = base.y + excess.y * 0.5 if excess.y >= 0.0 else clampf(position.y, base.y + excess.y, base.y)

func _apply_zoom(factor: float, cursor_vp: Vector2) -> void:
	var new_scale_val := clampf(scale.x * factor, ZOOM_MIN, ZOOM_MAX)
	if is_equal_approx(new_scale_val, scale.x):
		return
	var cursor_local := to_local(cursor_vp)
	scale = Vector2(new_scale_val, new_scale_val)
	position = cursor_vp - cursor_local * new_scale_val
	_clamp_pan()
	_record_master_view()
	if _player_frame_overlay:
		_player_frame_overlay.queue_redraw()  # Outline and tab keep their screen size.

## Feature 017: resize the map image about the point under the cursor, so the map
## feature the master is looking at stays put while the scale is dialled in.
## Solving `cursor = offset' + (cursor - offset) * s'/s` for the new offset gives
## the expression below.
func _scale_map_about_cursor(factor: float) -> void:
	var map := _current_map()
	if map == null or map.map_scale <= 0.0:
		return
	var new_scale := clampf(map.map_scale * factor, MapData.MAP_SCALE_MIN, MapData.MAP_SCALE_MAX)
	if is_equal_approx(new_scale, map.map_scale):
		return
	var cursor_local := to_local(get_viewport().get_mouse_position())
	var new_offset := cursor_local - (cursor_local - map.map_offset) * (new_scale / map.map_scale)
	Session.set_map_alignment(_current_map_index, new_scale, new_offset)

func _rebuild_grid() -> void:
	var map: MapData = null
	if _current_map_index >= 0 and _current_map_index < Session.maps.size():
		map = Session.maps[_current_map_index]
	_grid.cell_size_px = int(GRID_CELL_UNIT)
	_grid.map_origin = _map_origin
	_grid.map_size_px = _map_size_px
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
		_has_drag_start = false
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
		if t and t.data == player and not t.is_queued_for_deletion():
			# Its placement here was undone (feature 052).
			if not player.positions.has(map_id):
				if _dragging_token == t:
					_dragging_token = null
				t.queue_free()
				return
			t.setup(player, int(GRID_CELL_UNIT), _show_token_initials())
			if player.positions.has(map_id):
				t.move_to_cell(player.positions[map_id], int(GRID_CELL_UNIT))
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
			t.setup(player, int(GRID_CELL_UNIT), _show_token_initials())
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
	marker.position = _map_origin + norm_pos * _map_size_px
	marker.start(int(GRID_CELL_UNIT))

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
	node.setup(player, int(GRID_CELL_UNIT), _show_token_initials())
	node.move_to_cell(player.positions[map_id], int(GRID_CELL_UNIT))

# --- Enemies (feature 010) ---
#
# Enemy tokens live in _token_layer, which sits BELOW the FogLayer. In player
# render mode the fog is opaque, so an enemy on a fog-covered cell is hidden.
# Crucially — unlike always-visible player tokens — enemies are never registered
# in FogLayer's reveal exception, so they NEVER punch a hole in the fog: they
# stay concealed until the master manually erases the fog over their cell.

## Enemy names are shown only on the master's surfaces (editing view + preview),
## never on the actual Player Display.
## The master reads every name; the players only those of who is not hostile
## (feature 033) - the innkeeper introduces themselves, the ambush does not.
func _show_enemy_name(enemy: EnemyData) -> bool:
	return fog_render_mode == FogLayer.RenderMode.MASTER or is_master_preview \
		or Attitude.name_known(enemy.attitude)

func _rebuild_enemies() -> void:
	if _current_map_index < 0 or _current_map_index >= Session.maps.size():
		return
	for enemy in Session.maps[_current_map_index].enemies:
		_spawn_enemy(enemy)

func _spawn_enemy(enemy: EnemyData) -> void:
	var node := TOKEN_SCENE.instantiate() as TokenNode
	_token_layer.add_child(node)
	node.setup_enemy(enemy, int(GRID_CELL_UNIT), _show_enemy_name(enemy))
	node.move_to_cell(enemy.cell, int(GRID_CELL_UNIT), Vector2.ZERO, enemy.size)
	_apply_enemy_visibility(node, enemy)

## Feature 028: a hidden enemy does not exist for the players - nor on the
## master's preview of their screen; the master's own view shows it faded.
func _apply_enemy_visibility(node: TokenNode, enemy: EnemyData) -> void:
	if fog_render_mode == FogLayer.RenderMode.MASTER and not is_master_preview:
		node.visible = true
		node.modulate.a = HIDDEN_ENEMY_ALPHA if enemy.hidden else 1.0
	else:
		node.visible = not enemy.hidden
		node.modulate.a = 1.0

## Feature 024: where the miniatures stand on this view, as circles in this
## viewport's pixels ({center, radius}), for the dice to bounce off. Only what
## the players can see: an enemy still under the fog would give itself away by
## dice bouncing off nothing.
func miniature_circles() -> Array:
	var out := []
	if _current_map_index < 0 or _current_map_index >= Session.maps.size():
		return out
	var fog := Session.maps[_current_map_index].fog
	for child in _token_layer.get_children():
		var t := child as TokenNode
		if t == null or t.is_queued_for_deletion() or not t.visible:
			continue
		var cells := 1
		if t.is_enemy():
			cells = t.enemy.size
			if fog != null and not _any_cell_revealed(fog, t.enemy.cell, cells):
				continue
		var xform := t.get_global_transform_with_canvas()
		out.append({
			"center": xform.origin,
			"radius": GRID_CELL_UNIT * cells * 0.42 * xform.x.length(),
		})
	return out

static func _any_cell_revealed(fog: FogData, cell: Vector2i, cells: int) -> bool:
	for dx in cells:
		for dy in cells:
			if not fog.is_hidden(cell + Vector2i(dx, dy)):
				return true
	return false

func _enemy_token(enemy: EnemyData) -> TokenNode:
	for child in _token_layer.get_children():
		var t := child as TokenNode
		if t and t.is_enemy() and t.enemy == enemy and not t.is_queued_for_deletion():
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
		t.move_to_cell(enemy.cell, int(GRID_CELL_UNIT), Vector2.ZERO, enemy.size)

func _on_enemy_updated(enemy: EnemyData) -> void:
	var t := _enemy_token(enemy)
	if t:
		t.setup_enemy(enemy, int(GRID_CELL_UNIT), _show_enemy_name(enemy))
		t.move_to_cell(enemy.cell, int(GRID_CELL_UNIT), Vector2.ZERO, enemy.size)
		_apply_enemy_visibility(t, enemy)

# --- Alignment helpers (feature 017) ---

## Place the map image under the fixed grid, without reloading it or disturbing
## pan/zoom. The grid, the fog and the tokens are deliberately untouched: they
## live on the global lattice, and only the picture moves.
func apply_alignment(map: MapData) -> void:
	_map_sprite.scale = Vector2(map.map_scale, map.map_scale)
	_map_sprite.position = map.map_offset
	_map_origin = map.map_offset
	_map_size_px = _image_size_px * map.map_scale
	_refresh_lighting(map)
	_fog.queue_redraw()
	_rebuild_grid()
	_rebuild_players()
	_rebuild_enemies()
	_update_player_frame()

## Feature 031: the time of day over the picture, and the fires of a map drawn
## in Map Forge, placed where its cells fall under the grid. The master's own
## view shows the night lighter, to keep working in it.
func lighting() -> LightLayer:
	return _lighting

func _refresh_lighting(map: MapData) -> void:
	_lighting.set_area(Rect2(_map_origin, _map_size_px))
	var strength := TimeOfDay.MASTER_STRENGTH if _records_master_view() else 1.0
	_lighting.set_time(map.time_of_day, strength)
	if map.forge != null and _map_size_px.x > 0.0:
		_lighting.set_lights(map.forge.lights(), _map_size_px.x / map.forge.size_cells.x, _map_origin)
	else:
		_lighting.clear()

func _on_map_time_changed(map_index: int, _time_of_day: String) -> void:
	if map_index == _current_map_index and _current_map() != null:
		_refresh_lighting(_current_map())

## The cells the map image actually covers, used to bound token placement.
## Only whole cells count, so a token can never be dropped half off the picture.
func map_cell_rect() -> Rect2i:
	if _map_size_px == Vector2.ZERO:
		return Rect2i()
	var first := Vector2i(
		ceili(_map_origin.x / GRID_CELL_UNIT),
		ceili(_map_origin.y / GRID_CELL_UNIT)
	)
	var past_last := Vector2i(
		floori((_map_origin.x + _map_size_px.x) / GRID_CELL_UNIT),
		floori((_map_origin.y + _map_size_px.y) / GRID_CELL_UNIT)
	)
	return Rect2i(first, Vector2i(maxi(0, past_last.x - first.x), maxi(0, past_last.y - first.y)))

## Feature 017: some map's alignment changed - re-place the image if it is the one
## we are showing, and reframe on player-facing views, whose framing depends on
## the extent that just changed.
## Feature 025: a Map Forge map was redrawn. Only the picture changes - the view
## keeps its pan and zoom, so the master is not thrown back to a corner.
func _on_map_image_changed(map_index: int) -> void:
	if map_index != _current_map_index:
		return
	var map := _current_map()
	if map == null:
		return
	var tex := _load_texture(map.image_path)
	if tex != null:
		_map_sprite.texture = tex
		_image_size_px = Vector2(tex.get_width(), tex.get_height())
		_map_sprite.offset = _image_size_px * 0.5
	_on_map_alignment_changed(map_index)

func _on_map_alignment_changed(map_index: int) -> void:
	if map_index != _current_map_index:
		return
	var map := _current_map()
	if map == null:
		return
	apply_alignment(map)
	if fog_render_mode == FogLayer.RenderMode.MASTER:
		_clamp_pan()
	else:
		refresh_render()

func _is_valid_drop(cell: Vector2i, map_id: String) -> bool:
	# Feature 014: an N×N enemy must fit its whole footprint; the top-left is `cell`
	# and the bottom-right is cell + (N-1, N-1). Players/1×1 use N = 1.
	var footprint := 1
	if _dragging_token and _dragging_token.is_enemy():
		footprint = _dragging_token.enemy.size
	var far := cell + Vector2i(footprint - 1, footprint - 1)
	# Feature 017: the bounds are the cells the image covers - there is no per-map
	# column/row count any more, the picture itself is the boundary.
	var bounds := map_cell_rect()
	if bounds.size != Vector2i.ZERO:
		if cell.x < bounds.position.x or far.x >= bounds.position.x + bounds.size.x:
			return false
		if cell.y < bounds.position.y or far.y >= bounds.position.y + bounds.size.y:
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
		floori(local_pos.x / GRID_CELL_UNIT),
		floori(local_pos.y / GRID_CELL_UNIT)
	)

# --- Area drag overlay drawing ---

func _draw_area_drag() -> void:
	if not _area_drag_active:
		return
	var tl := Vector2(
		min(_area_drag_start_cell.x, _area_drag_end_cell.x) * GRID_CELL_UNIT,
		min(_area_drag_start_cell.y, _area_drag_end_cell.y) * GRID_CELL_UNIT
	)
	var br := Vector2(
		(max(_area_drag_start_cell.x, _area_drag_end_cell.x) + 1) * GRID_CELL_UNIT,
		(max(_area_drag_start_cell.y, _area_drag_end_cell.y) + 1) * GRID_CELL_UNIT
	)
	var rect := Rect2(tl, br - tl)
	var is_erase := _stroke_tool == FogTool.ERASE_AREA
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
	if not is_inside_tree():
		return Vector2.ZERO
	var vp := Vector2(get_viewport().size)
	var quarter := 0
	var map := _current_map()
	if fog_render_mode == FogLayer.RenderMode.PLAYER and map:
		quarter = (int(round(map.rotation_degrees / 90.0)) % 4 + 4) % 4
	if quarter == 1 or quarter == 3:
		return Vector2(vp.y, vp.x)
	return vp

func fit_to_viewport() -> void:
	if not is_inside_tree():
		return  # Torn down (e.g. the player window closing): no viewport to frame against.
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
## on the physical player screen. Since feature 017 the grid is global, so this
## converts one grid-unit cell into physical on-screen pixels and no longer
## depends on the map at all - which is exactly why the cell keeps its size
## when the master switches maps.
func apply_combat_physical_scale() -> void:
	if _map_size_px == Vector2.ZERO:
		return
	var ppcm := Session.player_physical_ppcm
	if ppcm <= 0.0:
		return
	var physical_cell_px := ppcm * CM_PER_COMBAT_CELL
	var combat_scale := physical_cell_px / GRID_CELL_UNIT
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
	if not is_inside_tree():
		return  # Torn down (e.g. the player window closing): no viewport to frame against.
	if _map_size_px == Vector2.ZERO:
		return
	var ppcm := Session.player_physical_ppcm
	var player_vp := Session.player_viewport_px
	if ppcm <= 0.0 or player_vp == Vector2.ZERO:
		return
	var combat_scale := (ppcm * CM_PER_COMBAT_CELL) / GRID_CELL_UNIT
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
	if not is_inside_tree():
		return  # Torn down (e.g. the player window closing): no viewport to frame against.
	if _map_size_px == Vector2.ZERO or scale.x <= 0.0:
		return
	var theta := _view_rotation_rad()
	rotation = theta
	# Visible region size in map units (oriented viewport back-projected by scale).
	var visible_map := _oriented_viewport_size() / scale.x
	# The same clamp the master's frame of this view uses (feature 022).
	var clamped := PlayerFrame.clamp_center(norm_center, visible_map, _map_size_px)
	var center_map := _map_origin + _map_size_px * clamped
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

	if is_placing() and event is InputEventMouseButton:
		var pb := event as InputEventMouseButton
		if pb.button_index == MOUSE_BUTTON_LEFT or pb.button_index == MOUSE_BUTTON_RIGHT:
			if pb.pressed:
				if pb.button_index == MOUSE_BUTTON_RIGHT:
					cancel_placement()
				else:
					_place_at(to_local(pb.global_position))
			get_viewport().set_input_as_handled()
			return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed and not align_mode and _handle_right_press(mb.global_position):
				get_viewport().set_input_as_handled()
				return
			_panning = mb.pressed
			get_viewport().set_input_as_handled()
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			if align_mode:
				_scale_map_about_cursor(ALIGN_SCALE_STEP)
			else:
				_apply_zoom(ZOOM_STEP, get_viewport().get_mouse_position())
			get_viewport().set_input_as_handled()
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if align_mode:
				_scale_map_about_cursor(1.0 / ALIGN_SCALE_STEP)
			else:
				_apply_zoom(1.0 / ZOOM_STEP, get_viewport().get_mouse_position())
			get_viewport().set_input_as_handled()
			return

	if event is InputEventMouseMotion and _panning:
		position += (event as InputEventMouseMotion).relative
		_clamp_pan()
		_record_master_view()
		get_viewport().set_input_as_handled()
		return

	if fog_render_mode != FogLayer.RenderMode.MASTER:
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
				_handle_left_press(mb.global_position, mb.double_click)
			else:
				_handle_left_release()
			get_viewport().set_input_as_handled()

	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if mm.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_handle_left_drag(mm.global_position)
			get_viewport().set_input_as_handled()

## Wait for a click on the map to place a token of `size` x `size` cells.
## `on_cell(top_left: Vector2i) -> bool` does the placing; returning false (an
## occupied cell, say) keeps waiting for another click.
func begin_placement(size: int, on_cell: Callable) -> void:
	if is_placing():
		cancel_placement()
	_placement = on_cell
	_placement_size = maxi(1, size)

func is_placing() -> bool:
	return _placement.is_valid()

func cancel_placement() -> void:
	if not is_placing():
		return
	_placement = Callable()
	placement_finished.emit(false)

## The block of cells whose centre is nearest the click, kept inside the map.
func placement_cell_at(local_pos: Vector2, size: int) -> Vector2i:
	var cell := Vector2i(
		floori(local_pos.x / GRID_CELL_UNIT - (size - 1) * 0.5),
		floori(local_pos.y / GRID_CELL_UNIT - (size - 1) * 0.5))
	var bounds := map_cell_rect()
	if bounds.size != Vector2i.ZERO:
		cell.x = clampi(cell.x, bounds.position.x, maxi(bounds.position.x, bounds.end.x - size))
		cell.y = clampi(cell.y, bounds.position.y, maxi(bounds.position.y, bounds.end.y - size))
	return cell

func _place_at(local_pos: Vector2) -> void:
	var on_cell := _placement
	if not on_cell.call(placement_cell_at(local_pos, _placement_size)):
		return
	_placement = Callable()
	placement_finished.emit(true)

func _handle_left_press(global_pos: Vector2, double_click := false) -> void:
	var local_pos := to_local(global_pos)

	# Feature 017: the Align tool takes precedence over every other interaction -
	# while aligning, a drag moves the picture, not what sits on the grid.
	if align_mode:
		if _map_size_px != Vector2.ZERO:
			_align_dragging = true
			_align_grab_offset = local_pos - _map_origin
		return

	# Feature 044: the handles come before everything else - the area's first,
	# as it lies above the ruler.
	if _on_area_grip(local_pos):
		_area_grip_dragging = true
		_area_grip_cell = _fog_cell_at(local_pos)
		return
	if _on_ruler_tip(local_pos):
		_ruler_dragging = true
		return

	# Feature 041: the ruler measures from the cell pressed; nothing else
	# happens under it.
	if ruler_mode:
		var start := _fog_cell_at(local_pos)
		_ruler_dragging = true
		Session.set_ruler(_current_map_index, start, start)
		return

	# Feature 022: the players' frame is grabbed by its outline or its tab, so the
	# inside of the frame keeps working as usual for fog, pings and tokens.
	if _is_on_player_frame(local_pos):
		_frame_dragging = true
		_frame_grab_offset = local_pos - _player_frame.get_center()
		return

	_stroke_tool = FogToolModel.inverted(active_fog_tool) if Input.is_key_pressed(KEY_ALT) else active_fog_tool
	# Feature 052: a stroke is one step to undo, however many cells it covers.
	if _stroke_tool in [FogTool.PAINT_SINGLE, FogTool.ERASE_SINGLE]:
		Session.history.begin("fog", "", _current_map())
	match _stroke_tool:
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
	# A double click points the spot out, if the button comes back up there.
	_click_pending = double_click
	_click_start = global_pos
	var map_id := Session.maps[_current_map_index].map_id
	for child in _token_layer.get_children():
		var t := child as TokenNode
		if t == null:
			continue
		var half := GRID_CELL_UNIT * 0.5
		if (local_pos - t.position).length() <= half:
			_dragging_token = t
			_drag_offset = local_pos - t.position
			# Record start cell for snap-back on invalid drop.
			if t.is_enemy():
				_drag_start_cell = t.enemy.cell
				_has_drag_start = true
			else:
				_has_drag_start = t.data.positions.has(map_id)
				_drag_start_cell = t.data.positions.get(map_id, Vector2i.ZERO)
			return

func _handle_left_drag(global_pos: Vector2) -> void:
	var local_pos := to_local(global_pos)

	if _align_dragging:
		# Move the image live for immediate feedback; the alignment is only
		# committed to the Session on release.
		_map_origin = local_pos - _align_grab_offset
		_map_sprite.position = _map_origin
		_rebuild_grid()
		return

	if _area_grip_dragging:
		var cell := _fog_cell_at(local_pos)
		if cell != _area_grip_cell:
			Session.move_area_by(cell - _area_grip_cell)
			_area_grip_cell = cell
		return

	if _ruler_dragging:
		var end := _fog_cell_at(local_pos)
		Session.move_ruler_end(end)
		return

	if _frame_dragging:
		_drag_player_frame_to(local_pos - _frame_grab_offset)
		return

	match _stroke_tool:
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

	if _click_pending and global_pos.distance_to(_click_start) > CLICK_SLOP_PX:
		_click_pending = false

func _handle_left_release() -> void:
	Session.history.end()
	if _area_grip_dragging:
		_area_grip_dragging = false
		return
	if _ruler_dragging:
		_ruler_dragging = false
		return

	if _click_pending:
		_click_pending = false
		if _map_size_px != Vector2.ZERO:
			Session.ping(_current_map_index, (to_local(_click_start) - _map_origin) / _map_size_px)
		# A token under the double click was picked up: put it back as it was.
		if _dragging_token != null:
			var t := _dragging_token
			var size := t.enemy.size if t.is_enemy() else 1
			if _has_drag_start:
				t.move_to_cell(_drag_start_cell, int(GRID_CELL_UNIT), Vector2.ZERO, size)
			_dragging_token = null
			_drag_offset = Vector2.ZERO
			_has_drag_start = false
		return

	if _align_dragging:
		_align_dragging = false
		var aligned := _current_map()
		if aligned:
			Session.set_map_alignment(_current_map_index, aligned.map_scale, _map_origin)
		return

	if _frame_dragging:
		_frame_dragging = false
		return

	match _stroke_tool:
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
				var hidden := _stroke_tool == FogTool.PAINT_AREA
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
		var rel := (t.position - Vector2(size, size) * (GRID_CELL_UNIT * 0.5)) / GRID_CELL_UNIT
		target_cell = Vector2i(roundi(rel.x), roundi(rel.y))
	else:
		target_cell = _fog_cell_at(t.position)
	if _is_valid_drop(target_cell, map_id):
		if t.is_enemy():
			Session.move_enemy(t.enemy, target_cell)
		else:
			Session.move_player(t.data, map_id, target_cell)
	elif _has_drag_start:
		# Snap back to original cell.
		t.move_to_cell(_drag_start_cell, int(GRID_CELL_UNIT), Vector2.ZERO, size)
	_dragging_token = null
	_drag_offset = Vector2.ZERO
	_has_drag_start = false

# --- Players' frame (feature 022) ---
#
# Drawn in grid space on its own layer above the fog, so it follows the master's
# pan and zoom for free; only the outline width and the tab are kept at a fixed
# screen size, by redrawing on zoom.

func _setup_player_frame() -> void:
	if is_master_preview:
		return
	_player_frame_overlay = Node2D.new()
	_player_frame_overlay.name = "PlayerFrameOverlay"
	add_child(_player_frame_overlay)
	move_child(_player_frame_overlay, _ping_layer.get_index())
	_player_frame_overlay.draw.connect(_draw_player_frame)
	Session.player_pan_changed.connect(func(_c: Vector2) -> void: _update_player_frame())
	Session.player_zoom_changed.connect(func(_f: float) -> void: _update_player_frame())
	# Also announced when the player window moves screen or is resized.
	Session.player_physical_scale_changed.connect(func(_p: float, _c: bool) -> void: _update_player_frame())
	Session.map_rotation_changed.connect(func(_i: int, _d: int) -> void: _update_player_frame())
	Session.player_map_changed.connect(func(_i: int, _m: MapData) -> void: _update_player_frame())

## Recompute the players' region; empty unless this view shows the players' map.
func _update_player_frame() -> void:
	if _player_frame_overlay == null:
		return
	var map := _current_map()
	if map == null or _current_map_index != Session.player_map_index:
		_player_frame = Rect2()
	else:
		_player_frame = PlayerFrame.region(map, _map_origin, _map_size_px, Session.player_view_center,
			Session.player_viewport_px, Session.player_physical_ppcm, Session.player_zoom_factor)
	if _player_frame == Rect2():
		_frame_dragging = false
	_player_frame_overlay.queue_redraw()

## Pan the players' view so its centre lands on `center` (grid space), stored
## already clamped: the view cannot go further, and an unclamped value would
## leave a dead zone to drag back through.
func _drag_player_frame_to(center: Vector2) -> void:
	if _map_size_px == Vector2.ZERO or _player_frame == Rect2():
		return
	var norm := PlayerFrame.norm_center(center, _map_origin, _map_size_px)
	Session.set_player_pan(PlayerFrame.clamp_center(norm, _player_frame.size, _map_size_px))

## The tab's rectangle in grid space, sitting on the frame's top-left corner.
func _player_frame_tab_rect() -> Rect2:
	var font := ThemeDB.fallback_font
	var text_size := font.get_string_size(tr("Players"), HORIZONTAL_ALIGNMENT_LEFT, -1, PLAYER_FRAME_TAB_FONT)
	var size_px := Vector2(text_size.x, font.get_height(PLAYER_FRAME_TAB_FONT)) + PLAYER_FRAME_TAB_PAD * 2.0
	var tab_size := size_px / scale.x
	return Rect2(_player_frame.position - Vector2(0, tab_size.y), tab_size)

func _is_on_player_frame(local_pos: Vector2) -> bool:
	if _player_frame == Rect2() or scale.x <= 0.0:
		return false
	if _player_frame_tab_rect().has_point(local_pos):
		return true
	var tolerance := PLAYER_FRAME_GRAB_PX / scale.x
	var outer := _player_frame.grow(tolerance)
	var inner := _player_frame.grow(-tolerance)
	return outer.has_point(local_pos) and not inner.has_point(local_pos)

func _draw_player_frame() -> void:
	if _player_frame == Rect2() or scale.x <= 0.0:
		return
	var o := _player_frame_overlay
	var f := _player_frame
	# Dim everything outside: four bands around the frame, far enough to cover
	# any view of the map.
	var far := 1000000.0
	o.draw_rect(Rect2(f.position.x - far, f.position.y - far, f.size.x + far * 2.0, far), PLAYER_FRAME_DIM)
	o.draw_rect(Rect2(f.position.x - far, f.end.y, f.size.x + far * 2.0, far), PLAYER_FRAME_DIM)
	o.draw_rect(Rect2(f.position.x - far, f.position.y, far, f.size.y), PLAYER_FRAME_DIM)
	o.draw_rect(Rect2(f.end.x, f.position.y, far, f.size.y), PLAYER_FRAME_DIM)
	o.draw_rect(f, PLAYER_FRAME_COLOR, false, PLAYER_FRAME_WIDTH_PX / scale.x)
	var tab := _player_frame_tab_rect()
	o.draw_rect(tab, PLAYER_FRAME_COLOR)
	# Text at a fixed screen size: undo the view's scale around the tab.
	var font := ThemeDB.fallback_font
	o.draw_set_transform(tab.position, 0.0, Vector2.ONE / scale.x)
	o.draw_string(font, Vector2(PLAYER_FRAME_TAB_PAD.x, PLAYER_FRAME_TAB_PAD.y + font.get_ascent(PLAYER_FRAME_TAB_FONT)),
		tr("Players"), HORIZONTAL_ALIGNMENT_LEFT, -1, PLAYER_FRAME_TAB_FONT, Color.WHITE)
	o.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

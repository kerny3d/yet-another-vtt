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

@export var fog_render_mode: FogLayer.RenderMode = FogLayer.RenderMode.MASTER

@onready var _map_sprite: Sprite2D = $MapSprite
@onready var _grid: GridOverlay = $GridOverlay
@onready var _token_layer: Node2D = $TokenLayer
@onready var _fog: FogLayer = $FogLayer

var _cell_px: int = 70
var _map_size_px: Vector2 = Vector2.ZERO
var _grid_offset: Vector2 = Vector2.ZERO

var _dragging_token: TokenData = null
var _drag_offset: Vector2 = Vector2.ZERO

var _panning: bool = false

const ZOOM_STEP := 1.1
const ZOOM_MIN := 0.25
const ZOOM_MAX := 8.0

const TOKEN_SCENE := preload("res://scenes/components/token.tscn")

func _ready() -> void:
	_fog.render_mode = fog_render_mode
	Session.map_switched.connect(_on_map_switched)
	Session.token_added.connect(_on_token_added)
	Session.token_moved.connect(_on_token_moved)

	var map := Session.current_map()
	if map:
		_load_map(map)

# --- Map loading ---

func _on_map_switched(_index: int, map: MapData) -> void:
	_load_map(map)

func _load_map(map: MapData) -> void:
	position = Vector2.ZERO
	scale = Vector2.ONE
	_cell_px = map.grid_cell_px
	_grid_offset = Vector2(map.grid_offset_x, map.grid_offset_y)
	_fog.cell_size_px = _cell_px
	_fog.grid_offset = _grid_offset

	# Clear any previous error label.
	var prev_error := get_node_or_null("LoadError")
	if prev_error:
		prev_error.queue_free()

	if map.image_path != "":
		var tex := load(map.image_path) as Texture2D
		if tex:
			_map_sprite.texture = tex
			_map_size_px = Vector2(tex.get_width(), tex.get_height())
			_map_sprite.offset = _map_size_px * 0.5
		else:
			# Show a visible error label so the master knows the load failed.
			_map_sprite.texture = null
			_map_size_px = Vector2.ZERO
			var error_label := Label.new()
			error_label.name = "LoadError"
			error_label.text = "⚠ Could not load: %s" % map.image_path.get_file()
			add_child(error_label)

	_rebuild_grid()
	_clamp_pan()
	_rebuild_tokens()

func _clamp_pan() -> void:
	if _map_size_px == Vector2.ZERO:
		return
	var vp := Vector2(get_viewport().size)
	# Effective size accounts for current zoom level.
	var effective := _map_size_px * scale.x
	var excess := vp - effective
	# If the map is wider/taller than the viewport, restrict pan so no empty
	# space appears at the edges. If the map is smaller, center it.
	position.x = excess.x * 0.5 if excess.x >= 0.0 else clampf(position.x, excess.x, 0.0)
	position.y = excess.y * 0.5 if excess.y >= 0.0 else clampf(position.y, excess.y, 0.0)

func _apply_zoom(factor: float, cursor_vp: Vector2) -> void:
	var new_scale_val := clampf(scale.x * factor, ZOOM_MIN, ZOOM_MAX)
	if is_equal_approx(new_scale_val, scale.x):
		return
	# Keep the point under the cursor fixed in the viewport while zooming.
	var cursor_local := to_local(cursor_vp)
	scale = Vector2(new_scale_val, new_scale_val)
	position = cursor_vp - cursor_local * new_scale_val
	_clamp_pan()

func _rebuild_grid() -> void:
	var map := Session.current_map()
	_grid.cell_size_px = _cell_px
	_grid.map_size_px = _map_size_px
	_grid.offset = _grid_offset
	_grid.columns = map.grid_columns if map else 0
	_grid.rows = map.grid_rows if map else 0
	_grid.queue_redraw()

func _rebuild_tokens() -> void:
	for child in _token_layer.get_children():
		child.queue_free()
	for token in Session.tokens:
		_spawn_token(token)

# --- Tokens ---

func _on_token_added(token: TokenData) -> void:
	_spawn_token(token)

func _on_token_moved(token: TokenData) -> void:
	for child in _token_layer.get_children():
		var t := child as TokenNode
		if t and t.data == token:
			t.move_to_cell(token.map_position, _cell_px, _grid_offset)
			return

func _spawn_token(token: TokenData) -> void:
	var node := TOKEN_SCENE.instantiate() as TokenNode
	_token_layer.add_child(node)
	node.setup(token, _cell_px)
	node.move_to_cell(token.map_position, _cell_px, _grid_offset)

# --- Grid helpers ---

func _fog_cell_at(local_pos: Vector2) -> Vector2i:
	# floori() handles negative coords correctly; int() would truncate toward zero.
	return Vector2i(
		floori((local_pos.x - _grid_offset.x) / _cell_px),
		floori((local_pos.y - _grid_offset.y) / _cell_px)
	)

# --- Input ---

func _unhandled_input(event: InputEvent) -> void:
	# Right-click drag and scroll zoom: available in all render modes so
	# both the master map and the player preview are independently controllable.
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

	# Left-click: master-only fog painting and token drag.
	if fog_render_mode != FogLayer.RenderMode.MASTER:
		return
	if _cell_px <= 0:
		return

	var master := get_tree().root.get_node_or_null("MasterWindow") as MasterWindow
	if master == null:
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_handle_left_press(mb.global_position, master)
			else:
				_handle_left_release()
			get_viewport().set_input_as_handled()

	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if mm.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_handle_left_drag(mm.global_position, master)
			get_viewport().set_input_as_handled()

func _handle_left_press(global_pos: Vector2, master: MasterWindow) -> void:
	var local_pos := to_local(global_pos)

	# Token drag takes priority over fog painting.
	if not master.fog_tool_active:
		for child in _token_layer.get_children():
			var t := child as TokenNode
			if t == null:
				continue
			var half := _cell_px * 0.5
			var token_center := t.position
			if (local_pos - token_center).length() <= half:
				_dragging_token = t.data
				_drag_offset = local_pos - token_center
				return

	# Fog painting.
	if master.fog_tool_active and _map_size_px != Vector2.ZERO:
		Session.paint_fog(Session.current_map_index, _fog_cell_at(local_pos), not master.fog_erase_mode)

func _handle_left_drag(global_pos: Vector2, master: MasterWindow) -> void:
	var local_pos := to_local(global_pos)

	if _dragging_token != null:
		# Move the visual token node to follow the cursor.
		for child in _token_layer.get_children():
			var t := child as TokenNode
			if t and t.data == _dragging_token:
				t.position = local_pos - _drag_offset
				break
		return

	if master.fog_tool_active and _map_size_px != Vector2.ZERO:
		Session.paint_fog(Session.current_map_index, _fog_cell_at(local_pos), not master.fog_erase_mode)

func _handle_left_release() -> void:
	if _dragging_token == null:
		return
	# Find the current visual position and snap to nearest cell.
	for child in _token_layer.get_children():
		var t := child as TokenNode
		if t and t.data == _dragging_token:
			Session.move_token(_dragging_token, _fog_cell_at(t.position))
			break
	_dragging_token = null
	_drag_offset = Vector2.ZERO

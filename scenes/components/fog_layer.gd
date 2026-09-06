extends Node2D
class_name FogLayer
## FogLayer renders the fog of war on top of the map.
##
## The rendering mode controls what the fog looks like:
##   MASTER — semi-transparent colored overlay (master can see through it)
##   PLAYER — fully opaque gray (players cannot see through it)
##
## FogLayer reads fog state from Session and redraws when Session emits
## fog_changed. It does not store fog state itself; Session owns that.

enum RenderMode { MASTER, PLAYER }

@export var render_mode: RenderMode = RenderMode.MASTER:
	set(value):
		render_mode = value
		if is_node_ready():
			_reconnect_map_signal()

## Size of one cell of the global grid (feature 017). Cell (c, r) covers
## (c, r) * cell_size_px — the lattice starts at the origin, with no offset.
@export var cell_size_px: int = 100

const MASTER_FOG_COLOR := Color(0.2, 0.4, 0.8, 0.4)
const PLAYER_FOG_COLOR := Color(0.25, 0.25, 0.25, 1.0)

var _hidden_cells: Array[Vector2i] = []
var _current_map_index: int = -1

func _ready() -> void:
	Session.fog_changed.connect(_on_fog_changed)
	Session.fog_rect_changed.connect(_on_fog_rect_changed)
	_reconnect_map_signal()

func _reconnect_map_signal() -> void:
	if Session.master_map_switched.is_connected(_on_map_switched):
		Session.master_map_switched.disconnect(_on_map_switched)
	if Session.player_map_changed.is_connected(_on_map_switched):
		Session.player_map_changed.disconnect(_on_map_switched)
	if render_mode == RenderMode.MASTER:
		Session.master_map_switched.connect(_on_map_switched)
		_current_map_index = Session.master_map_index
	else:
		Session.player_map_changed.connect(_on_map_switched)
		_current_map_index = Session.player_map_index
	_refresh_from_session()

func _on_fog_changed(map_index: int, _cell: Vector2i, _hidden: bool) -> void:
	if map_index == _current_map_index:
		_refresh_from_session()

func _on_fog_rect_changed(map_index: int) -> void:
	if map_index == _current_map_index:
		_refresh_from_session()

func _on_map_switched(index: int, _map: MapData) -> void:
	_current_map_index = index
	_refresh_from_session()

func _refresh_from_session() -> void:
	if _current_map_index < 0 or _current_map_index >= Session.maps.size():
		_hidden_cells = []
	else:
		_hidden_cells = Session.maps[_current_map_index].fog.all_hidden_cells()
	queue_redraw()

func _draw() -> void:
	var color := MASTER_FOG_COLOR if render_mode == RenderMode.MASTER else PLAYER_FOG_COLOR
	if _current_map_index < 0 or _current_map_index >= Session.maps.size():
		return
	var map_id := Session.maps[_current_map_index].map_id
	for cell in _hidden_cells:
		if render_mode == RenderMode.PLAYER and _has_always_visible_player(cell, map_id):
			continue
		var rect := Rect2(
			cell.x * cell_size_px,
			cell.y * cell_size_px,
			cell_size_px,
			cell_size_px
		)
		draw_rect(rect, color)

func _has_always_visible_player(cell: Vector2i, map_id: String) -> bool:
	for player in Session.players:
		if player.always_visible and player.positions.get(map_id) == cell:
			return true
	return false

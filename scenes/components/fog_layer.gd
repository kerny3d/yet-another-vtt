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

@export var render_mode: RenderMode = RenderMode.MASTER

## How many pixels wide/tall one grid cell is at scale 1.0.
## Must match the MapView's grid_cell_px.
@export var cell_size_px: int = 70

## Pixel origin of the grid; must match MapView's _grid_offset.
@export var grid_offset: Vector2 = Vector2.ZERO

## Color used in MASTER mode: visible but not opaque.
const MASTER_FOG_COLOR := Color(0.2, 0.4, 0.8, 0.4)

## Color used in PLAYER mode: fully opaque gray.
const PLAYER_FOG_COLOR := Color(0.25, 0.25, 0.25, 1.0)

## Cached set of hidden cells for the current map.
## Refreshed whenever Session.fog_changed fires or the map switches.
var _hidden_cells: Array[Vector2i] = []

func _ready() -> void:
	Session.fog_changed.connect(_on_fog_changed)
	Session.map_switched.connect(_on_map_switched)
	_refresh_from_session()

func _on_fog_changed(map_index: int, _cell: Vector2i, _hidden: bool) -> void:
	if map_index == Session.current_map_index:
		_refresh_from_session()

func _on_map_switched(index: int, _map: MapData) -> void:
	_refresh_from_session()

func _refresh_from_session() -> void:
	var map := Session.current_map()
	if map == null:
		_hidden_cells = []
	else:
		_hidden_cells = map.fog.all_hidden_cells()
	queue_redraw()

func _draw() -> void:
	var color := MASTER_FOG_COLOR if render_mode == RenderMode.MASTER else PLAYER_FOG_COLOR
	for cell in _hidden_cells:
		if render_mode == RenderMode.PLAYER and _has_always_visible_token(cell):
			continue
		var rect := Rect2(
			grid_offset.x + cell.x * cell_size_px,
			grid_offset.y + cell.y * cell_size_px,
			cell_size_px,
			cell_size_px
		)
		draw_rect(rect, color)

func _has_always_visible_token(cell: Vector2i) -> bool:
	for token in Session.tokens:
		if token.always_visible and token.map_position == cell:
			return true
	return false

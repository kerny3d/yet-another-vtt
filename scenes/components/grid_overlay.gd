extends Node2D
class_name GridOverlay
## Draws the GLOBAL square grid (feature 017).
##
## The lattice is a property of the table, not of any map: its cell is
## cell_size_px units wide and cell (c, r) always starts at (c, r) * cell_size_px.
## Nothing here can move or resize it — a map is placed UNDER it by its own
## alignment. All this node decides is how far to extend the lines, which is the
## rectangle the current map image covers.
##
## Usage:
##   grid.cell_size_px = 100                 # = MapData.GRID_CELL_UNIT
##   grid.map_origin   = Vector2(-30, -20)   # image top-left, in grid space
##   grid.map_size_px  = Vector2(1400, 980)  # image extent, in grid space

@export var cell_size_px: int = 100 :
	set(v):
		cell_size_px = v
		queue_redraw()

## Top-left corner of the map image in grid space.
@export var map_origin: Vector2 = Vector2.ZERO :
	set(v):
		map_origin = v
		queue_redraw()

## Size of the map image in grid space.
@export var map_size_px: Vector2 = Vector2.ZERO :
	set(v):
		map_size_px = v
		queue_redraw()

const LINE_COLOR := Color(1.0, 1.0, 1.0, 0.25)

## Thickness of the lines ON SCREEN, in pixels, whatever the zoom or the
## calibration (feature 022). They used to be one grid unit thick, i.e. as many
## pixels as the view's scale: on a projector that is a third of a pixel, and a
## line thinner than a pixel is drawn only where it crosses a pixel centre - so
## whole rows or columns vanished, and which ones changed with the calibration.
## A whole number keeps every line the same width.
@export var line_width_px: float = 1.0 :
	set(v):
		line_width_px = v
		queue_redraw()

## The view scale the lines were last drawn for; a new one means a redraw.
var _drawn_scale := 0.0

## The local width that measures `width_px` on screen in a view scaled by `view_scale`.
static func local_width(width_px: float, view_scale: float) -> float:
	return width_px / view_scale if view_scale > 0.0 else width_px

## How much this node is scaled on screen. The basis length, not scale.x, so a
## view rotated by 90 degrees (feature 011) reads the same.
func _view_scale() -> float:
	return get_global_transform().x.length()

func current_local_width() -> float:
	return local_width(line_width_px, _view_scale())

## Pan, zoom and calibration all scale the parent MapView, not this node, so
## the change is noticed here rather than announced by every caller.
func _process(_delta: float) -> void:
	if visible and not is_equal_approx(_view_scale(), _drawn_scale):
		queue_redraw()

func _draw() -> void:
	_drawn_scale = _view_scale()
	if cell_size_px <= 0 or map_size_px == Vector2.ZERO:
		return
	var width := current_local_width()

	# Cover the image with whole cells: snap outwards to lattice multiples so the
	# drawn area never cuts a cell in half.
	var first_col := floori(map_origin.x / cell_size_px)
	var first_row := floori(map_origin.y / cell_size_px)
	var last_col := ceili((map_origin.x + map_size_px.x) / cell_size_px)
	var last_row := ceili((map_origin.y + map_size_px.y) / cell_size_px)

	var left := first_col * cell_size_px
	var top := first_row * cell_size_px
	var right := last_col * cell_size_px
	var bottom := last_row * cell_size_px

	for c in range(first_col, last_col + 1):
		var x := c * cell_size_px
		draw_line(Vector2(x, top), Vector2(x, bottom), LINE_COLOR, width)

	for r in range(first_row, last_row + 1):
		var y := r * cell_size_px
		draw_line(Vector2(left, y), Vector2(right, y), LINE_COLOR, width)

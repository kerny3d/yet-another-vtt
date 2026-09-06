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
const LINE_WIDTH := 1.0

func _draw() -> void:
	if cell_size_px <= 0 or map_size_px == Vector2.ZERO:
		return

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
		draw_line(Vector2(x, top), Vector2(x, bottom), LINE_COLOR, LINE_WIDTH)

	for r in range(first_row, last_row + 1):
		var y := r * cell_size_px
		draw_line(Vector2(left, y), Vector2(right, y), LINE_COLOR, LINE_WIDTH)

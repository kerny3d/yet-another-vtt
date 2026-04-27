extends Node2D
class_name GridOverlay
## Draws square grid lines procedurally over the map.
##
## Usage:
##   grid.cell_size_px = 70
##   grid.map_size_px  = Vector2(1400, 980)
##   grid.offset       = Vector2(30, 20)   # grid origin offset in pixels
##   grid.columns      = 20                # 0 = auto from map_size_px
##   grid.rows         = 15                # 0 = auto from map_size_px

@export var cell_size_px: int = 70 :
	set(v):
		cell_size_px = v
		queue_redraw()

@export var map_size_px: Vector2 = Vector2.ZERO :
	set(v):
		map_size_px = v
		queue_redraw()

## Pixel coordinate of the top-left corner of the first grid cell.
@export var offset: Vector2 = Vector2.ZERO :
	set(v):
		offset = v
		queue_redraw()

## Explicit column count. 0 = auto from (map_size_px.x - offset.x) / cell_size_px.
@export var columns: int = 0 :
	set(v):
		columns = v
		queue_redraw()

## Explicit row count. 0 = auto from (map_size_px.y - offset.y) / cell_size_px.
@export var rows: int = 0 :
	set(v):
		rows = v
		queue_redraw()

const LINE_COLOR := Color(1.0, 1.0, 1.0, 0.25)
const LINE_WIDTH := 1.0

func _draw() -> void:
	if cell_size_px <= 0:
		return

	var cols: int
	if columns > 0:
		cols = columns
	elif map_size_px != Vector2.ZERO:
		cols = ceili((map_size_px.x - offset.x) / cell_size_px)
	else:
		return

	var rows_: int
	if rows > 0:
		rows_ = rows
	elif map_size_px != Vector2.ZERO:
		rows_ = ceili((map_size_px.y - offset.y) / cell_size_px)
	else:
		return

	var grid_w := cols * cell_size_px
	var grid_h := rows_ * cell_size_px

	for c in range(cols + 1):
		var x := offset.x + c * cell_size_px
		draw_line(Vector2(x, offset.y), Vector2(x, offset.y + grid_h), LINE_COLOR, LINE_WIDTH)

	for r in range(rows_ + 1):
		var y := offset.y + r * cell_size_px
		draw_line(Vector2(offset.x, y), Vector2(offset.x + grid_w, y), LINE_COLOR, LINE_WIDTH)

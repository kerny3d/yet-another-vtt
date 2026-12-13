class_name AreaLayer
extends Node2D
## The cells inside a range or an area preview (feature 040), drawn on the map
## under the tokens: a light wash over each cell, a firm line round the whole
## shape, and the distance written above it.

const FILL := Color(1.0, 0.55, 0.12, 0.24)
const EDGE := Color(1.0, 0.62, 0.2, 0.95)
const EDGE_FRACTION := 0.05
const LABEL_FRACTION := 0.34

var _cells := {}
var _label := ""
var _cell_px := 100.0

func set_cells(cells: Array, label: String, cell_px: float) -> void:
	_cells.clear()
	for c in cells:
		_cells[c] = true
	_label = label if not cells.is_empty() else ""
	_cell_px = cell_px
	queue_redraw()

func clear() -> void:
	set_cells([], "", _cell_px)

func cell_count() -> int:
	return _cells.size()

func has_cell(cell: Vector2i) -> bool:
	return _cells.has(cell)

func label_text() -> String:
	return _label

func _draw() -> void:
	if _cells.is_empty():
		return
	var s := _cell_px
	var width := s * EDGE_FRACTION
	var top := Vector2i(0, 1 << 30)
	for c in _cells:
		var cell: Vector2i = c
		draw_rect(Rect2(Vector2(cell) * s, Vector2(s, s)), FILL)
		if cell.y < top.y or (cell.y == top.y and cell.x < top.x):
			top = cell
		var p := Vector2(cell) * s
		# The outline is every side a cell does not share with another one.
		if not _cells.has(cell + Vector2i.UP):
			draw_line(p, p + Vector2(s, 0), EDGE, width)
		if not _cells.has(cell + Vector2i.DOWN):
			draw_line(p + Vector2(0, s), p + Vector2(s, s), EDGE, width)
		if not _cells.has(cell + Vector2i.LEFT):
			draw_line(p, p + Vector2(0, s), EDGE, width)
		if not _cells.has(cell + Vector2i.RIGHT):
			draw_line(p + Vector2(s, 0), p + Vector2(s, s), EDGE, width)
	if _label != "":
		var font := ThemeDB.fallback_font
		var size := int(s * LABEL_FRACTION)
		var text_size := font.get_string_size(_label, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
		var at := Vector2(top) * s + Vector2(s * 0.5 - text_size.x * 0.5, -s * 0.12)
		font.draw_string_outline(get_canvas_item(), at, _label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, int(size * 0.18), Color(0, 0, 0, 0.85))
		font.draw_string(get_canvas_item(), at, _label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, EDGE)

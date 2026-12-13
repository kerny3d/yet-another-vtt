class_name AreaLayer
extends Node2D
## The cells inside a range or an area preview (features 040, 044), drawn on
## the map under the tokens: a light wash over each cell and a firm line round
## the whole shape. Its `grip` - the handle on the top cell, with the distance
## beside it - is a node of its own, which the map puts above the ruler: where
## the two handles meet, the area's is the one under the mouse.

const FILL := Color(1.0, 0.55, 0.12, 0.24)
const EDGE := Color(1.0, 0.62, 0.2, 0.95)
const EDGE_FRACTION := 0.05
const LABEL_FRACTION := 0.34

## The colours of the shape: orange for the area, the ruler's own for the
## circle the ruler draws (feature 047).
var fill := FILL
var edge := EDGE
## Feature 048: the ruler's circle is only a dashed outline, so where it
## crosses the area the two colours do not mix.
var dashed := false
var _cells := {}
var _label := ""
var _cell_px := 100.0
var grip := Grip.new()

## The handle and the distance, on the top cell. The players see the distance
## only; the handle is the master's.
class Grip extends Node2D:
	const RADIUS_FRACTION := 0.2
	var show_handle := false
	var _point := Vector2.ZERO
	var _label := ""
	var _cell_px := 100.0
	var _showing := false

	func set_at(point: Vector2, label: String, cell_px: float) -> void:
		_point = point
		_label = label
		_cell_px = cell_px
		_showing = true
		queue_redraw()

	func clear() -> void:
		_showing = false
		queue_redraw()

	func is_showing() -> bool:
		return _showing

	func shows_handle() -> bool:
		return _showing and show_handle

	func point() -> Vector2:
		return _point

	func _draw() -> void:
		if not _showing:
			return
		var s := _cell_px
		var r := s * RADIUS_FRACTION
		if show_handle:
			draw_circle(_point, r * 1.25, Color(0, 0, 0, 0.6))
			draw_circle(_point, r, EDGE)
			draw_circle(_point, r * 0.45, Color(0.12, 0.08, 0.04))
		if _label == "":
			return
		var font := ThemeDB.fallback_font
		var size := int(s * LABEL_FRACTION)
		var at := _point + Vector2((r * 1.5) if show_handle else -font.get_string_size(_label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5,
			font.get_ascent(size) * 0.35)
		font.draw_string_outline(get_canvas_item(), at, _label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, int(size * 0.18), Color(0, 0, 0, 0.85))
		font.draw_string(get_canvas_item(), at, _label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, EDGE)

func set_cells(cells: Array, label: String, cell_px: float) -> void:
	_cells.clear()
	for c in cells:
		_cells[c] = true
	_label = label if not cells.is_empty() else ""
	_cell_px = cell_px
	if cells.is_empty():
		grip.clear()
	else:
		grip.set_at(grip_point(cells, cell_px), _label, cell_px)
	queue_redraw()

## The centre of the top cell - the middle of the top row, for a shape whose
## top is flat (a large token's range).
static func grip_point(cells: Array, cell_px: float) -> Vector2:
	var top := 1 << 30
	for c in cells:
		top = mini(top, c.y)
	var left := 1 << 30
	var right := -(1 << 30)
	for c in cells:
		if c.y == top:
			left = mini(left, c.x)
			right = maxi(right, c.x)
	return Vector2((left + right + 1) * 0.5, top + 0.5) * cell_px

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
	var sides: Array = []
	for c in _cells:
		var cell: Vector2i = c
		var p := Vector2(cell) * s
		if fill.a > 0.0:
			draw_rect(Rect2(p, Vector2(s, s)), fill)
		# The outline is every side a cell does not share with another one.
		if not _cells.has(cell + Vector2i.UP):
			sides.append([p, p + Vector2(s, 0)])
		if not _cells.has(cell + Vector2i.DOWN):
			sides.append([p + Vector2(0, s), p + Vector2(s, s)])
		if not _cells.has(cell + Vector2i.LEFT):
			sides.append([p, p + Vector2(0, s)])
		if not _cells.has(cell + Vector2i.RIGHT):
			sides.append([p + Vector2(s, 0), p + Vector2(s, s)])
	for side in sides:
		if dashed:
			# A dark line under the dashes keeps them readable on any map.
			draw_line(side[0], side[1], Color(0, 0, 0, 0.45), width * 1.6)
			draw_dashed_line(side[0], side[1], edge, width * 1.1, s * 0.22, true)
		else:
			draw_line(side[0], side[1], edge, width)

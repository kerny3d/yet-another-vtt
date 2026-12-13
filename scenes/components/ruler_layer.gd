class_name RulerLayer
extends Node2D
## The ruler (features 041-043): an arrow from the centre of a cell - or of a
## token - to the centre of another cell, that cell outlined, and its length - walked on the grid with
## the project's diagonal rule - in metres and cells. Drawn above everything
## on the map, so it reads over tokens and fog alike.

const LINE := Color(0.35, 0.85, 1.0, 0.95)
const SHADOW := Color(0, 0, 0, 0.6)
## Features 047-048: the circle the ruler draws - a dashed outline in its own
## colour, empty inside so it never muddies the orange area it crosses.
const AREA_FILL := Color(0.35, 0.85, 1.0, 0.0)
const AREA_EDGE := Color(0.45, 0.9, 1.0, 1.0)
const LINE_FRACTION := 0.06
const LABEL_FRACTION := 0.32
## The arrow head, as a fraction of a cell: long enough to read at a glance.
const HEAD_FRACTION := 0.45

## Where the line starts, in cells: a cell's centre, or a token's.
var _start := Vector2.ZERO
var _to := Vector2i.ZERO
var _metres := 0.0
var _showing := false
var _cell_px := 100.0
## Feature 044: the master's handle on the tip, to drag the end.
var show_handle := false
const HANDLE_FRACTION := 0.2

func set_line(start: Vector2, to: Vector2i, metres: float, cell_px: float) -> void:
	_start = start
	_to = to
	_metres = metres
	_cell_px = cell_px
	_showing = true
	queue_redraw()

func clear() -> void:
	_showing = false
	queue_redraw()

func is_showing() -> bool:
	return _showing

## Where the arrow starts and where its tip is, in the map's units.
func start_point() -> Vector2:
	return _start * _cell_px

func tip_point() -> Vector2:
	return (Vector2(_to) + Vector2(0.5, 0.5)) * _cell_px

func distance_m() -> float:
	return _metres if _showing else 0.0

## "7,5 m · 5 cells": metres - with the language's decimal mark, and no
## decimals when there are none - then cells. `pattern` and `one_pattern`
## (for a single cell) come translated; English when not given.
static func length_text(metres: float, decimal_mark: String,
		pattern := "%s m · %d cells", one_pattern := "%s m · 1 cell") -> String:
	var m := ("%d" % int(metres)) if is_equal_approx(metres, roundf(metres)) else ("%.1f" % metres).replace(".", decimal_mark)
	var cells := roundi(metres / AreaOfEffect.CELL_M)
	return one_pattern % m if cells == 1 else pattern % [m, cells]

## The arrow head at `to`, pointing away from `from`: tip, then the two back
## corners. Empty when the two points coincide (nothing to point at). The head
## is never longer than the line itself.
static func arrow_head(from: Vector2, to: Vector2, length: float) -> PackedVector2Array:
	var d := to - from
	if d.length() < 0.001:
		return PackedVector2Array()
	var l := minf(length, d.length())
	var dir := d.normalized()
	var back := to - dir * l
	var side := Vector2(-dir.y, dir.x) * l * 0.55
	return PackedVector2Array([to, back + side, back - side])

func _draw() -> void:
	if not _showing:
		return
	var s := _cell_px
	var a := _start * s
	var b := (Vector2(_to) + Vector2(0.5, 0.5)) * s
	var width := s * LINE_FRACTION
	draw_rect(Rect2(Vector2(_to) * s, Vector2(s, s)).grow(-width * 0.5), LINE, false, width * 0.6)
	# An arrow: a ringed dot where it starts, a head where it arrives. The
	# shaft stops at the head's base so the tip stays sharp.
	var head_len := s * HEAD_FRACTION
	var head := arrow_head(a, b, head_len)
	var shaft_end := b
	if head.size() == 3:
		shaft_end = (head[1] + head[2]) * 0.5
	draw_line(a, shaft_end, SHADOW, width * 1.8, true)
	draw_line(a, shaft_end, LINE, width, true)
	draw_circle(a, width * 2.4, SHADOW)
	draw_circle(a, width * 1.6, LINE)
	draw_arc(a, width * 3.2, 0.0, TAU, 32, LINE, width * 0.6, true)
	if head.size() == 3:
		var shadow := PackedVector2Array()
		var centre := (head[0] + head[1] + head[2]) / 3.0
		for p in head:
			shadow.append(centre + (p - centre) * 1.25)
		draw_colored_polygon(shadow, SHADOW)
		draw_colored_polygon(head, LINE)
	if show_handle:
		var r := s * HANDLE_FRACTION
		draw_arc(b, r, 0.0, TAU, 32, SHADOW, width * 1.2, true)
		draw_arc(b, r, 0.0, TAU, 32, Color.WHITE, width * 0.6, true)
	var decimal_mark := "," if TranslationServer.get_locale().begins_with("it") else "."
	var text := length_text(_metres, decimal_mark,
		TranslationServer.translate("%s m · %d cells"), TranslationServer.translate("%s m · 1 cell"))
	var font := ThemeDB.fallback_font
	var size := int(s * LABEL_FRACTION)
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	# Centred on the middle of the line, inside the area it draws: beside the
	# far end it could fall off the players' screen.
	var box_size := text_size + Vector2(s * 0.24, s * 0.12)
	var box := Rect2((a + b) * 0.5 - box_size * 0.5 - Vector2(0, s * 0.45), box_size)
	draw_rect(box, Color(0.06, 0.08, 0.1, 0.88))
	draw_rect(box, LINE, false, maxf(1.0, width * 0.3))
	font.draw_string(get_canvas_item(), box.position + Vector2(s * 0.12, s * 0.06 + font.get_ascent(size)),
		text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, LINE)

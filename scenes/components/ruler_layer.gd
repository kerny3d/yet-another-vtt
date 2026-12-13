class_name RulerLayer
extends Node2D
## The ruler (features 041-042): a line from the centre of a cell - or of a
## token - to the centre of another cell, that cell outlined, and its length - walked on the grid with
## the project's diagonal rule - in metres and cells. Drawn above everything
## on the map, so it reads over tokens and fog alike.

const LINE := Color(0.35, 0.85, 1.0, 0.95)
const SHADOW := Color(0, 0, 0, 0.6)
const LINE_FRACTION := 0.06
const LABEL_FRACTION := 0.32

## Where the line starts, in cells: a cell's centre, or a token's.
var _start := Vector2.ZERO
var _to := Vector2i.ZERO
var _metres := 0.0
var _showing := false
var _cell_px := 100.0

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

func _draw() -> void:
	if not _showing:
		return
	var s := _cell_px
	var a := _start * s
	var b := (Vector2(_to) + Vector2(0.5, 0.5)) * s
	var width := s * LINE_FRACTION
	draw_rect(Rect2(Vector2(_to) * s, Vector2(s, s)).grow(-width * 0.5), LINE, false, width * 0.6)
	draw_line(a, b, SHADOW, width * 1.8, true)
	draw_line(a, b, LINE, width, true)
	draw_circle(a, width * 1.3, LINE)
	draw_circle(b, width * 1.3, LINE)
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

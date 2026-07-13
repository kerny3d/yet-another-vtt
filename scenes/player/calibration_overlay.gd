extends Control
class_name CalibrationReferenceOverlay
## Draws a horizontal reference segment of a known physical length on the player
## screen, so the master can measure it with a real ruler and calibrate the
## screen's pixels-per-cm (feature 008). Hidden unless the master starts
## calibration.

const SEGMENT_WIDTH := 3.0
const TICK_HALF_HEIGHT := 15.0
const LABEL_FONT_SIZE := 24
const LABEL_OFFSET_Y := 30.0

var _ppcm: float = 0.0

## Set the pixels-per-cm used to draw the reference and redraw.
func set_ppcm(ppcm: float) -> void:
	_ppcm = ppcm
	queue_redraw()

func _draw() -> void:
	if _ppcm <= 0.0:
		return
	var length_px := _ppcm * MapView.CALIBRATION_REFERENCE_CM
	var center := size * 0.5
	var half := length_px * 0.5
	var left := Vector2(center.x - half, center.y)
	var right := Vector2(center.x + half, center.y)
	var col := Color.WHITE
	draw_line(left, right, col, SEGMENT_WIDTH)
	draw_line(left + Vector2(0, -TICK_HALF_HEIGHT), left + Vector2(0, TICK_HALF_HEIGHT), col, SEGMENT_WIDTH)
	draw_line(right + Vector2(0, -TICK_HALF_HEIGHT), right + Vector2(0, TICK_HALF_HEIGHT), col, SEGMENT_WIDTH)
	var font := ThemeDB.fallback_font
	var label := "%.0f cm" % MapView.CALIBRATION_REFERENCE_CM
	draw_string(font, Vector2(center.x - half, center.y - LABEL_OFFSET_Y),
			label, HORIZONTAL_ALIGNMENT_CENTER, length_px, LABEL_FONT_SIZE, col)

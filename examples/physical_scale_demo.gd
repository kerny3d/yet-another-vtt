extends Control
## Minimal, runnable demonstration of the physical-scale conversion used by
## combat maps (feature 008). Open examples/physical_scale_demo.tscn and run it.
##
## The idea: a screen's calibration tells us how many pixels equal one
## centimetre (pixels_per_cm). A combat cell must be exactly 2.5 cm on that
## screen, so its side in pixels is:
##
##     cell_side_px = pixels_per_cm * 2.5
##
## A map image draws its own grid at `source_cell_px` pixels per cell, so to put
## that cell on screen at the physical size we scale the map view by:
##
##     scale = (pixels_per_cm * 2.5) / source_cell_px
##
## This scene draws one cell at the physical size for an example calibration so
## the relationship is visible, not just described.

const CM_PER_COMBAT_CELL := 2.5

## Example inputs (in a real session these come from calibration + the map).
@export var pixels_per_cm: float = 37.8  # ~96 dpi screen (96 / 2.54)
@export var source_cell_px: int = 70     # the map image's own grid cell size

func _draw() -> void:
	var cell_side_px := pixels_per_cm * CM_PER_COMBAT_CELL
	var view_scale := cell_side_px / float(source_cell_px)
	var origin := Vector2(40, 60)
	var rect := Rect2(origin, Vector2(cell_side_px, cell_side_px))
	draw_rect(rect, Color(0.2, 0.6, 1.0, 0.25))
	draw_rect(rect, Color.WHITE, false, 2.0)

	var font := ThemeDB.fallback_font
	var lines := [
		"pixels_per_cm = %.2f" % pixels_per_cm,
		"source_cell_px = %d" % source_cell_px,
		"cell_side_px = pixels_per_cm * %.1f = %.1f" % [CM_PER_COMBAT_CELL, cell_side_px],
		"map view scale = %.3f" % view_scale,
		"(the square above is one %.1f cm combat cell)" % CM_PER_COMBAT_CELL,
	]
	var y := origin.y + cell_side_px + 30.0
	for line in lines:
		draw_string(font, Vector2(40, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
		y += 26.0

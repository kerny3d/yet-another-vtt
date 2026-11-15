extends VttTestCase
## Grid lines must stay visible at any calibration (feature 022). They were one
## grid unit thick, so on screen they measured the view's scale in pixels: on a
## projector calibrated to ~13 px/cm a cell is ~32 px and a line 0.32 px, which
## the rasteriser draws only where it happens to cross a pixel centre - whole
## rows or columns of the grid vanished, and which ones changed with the
## calibration.

const PROJECTOR_PPCM := 12.8

func _combat_scale(ppcm: float) -> float:
	return ppcm * MapView.CM_PER_COMBAT_CELL / MapView.GRID_CELL_UNIT

func test_lines_keep_their_screen_thickness_at_any_scale() -> void:
	for ppcm in [PROJECTOR_PPCM, 20.0, 40.0, 80.0]:
		var view_scale := _combat_scale(ppcm)
		var on_screen := GridOverlay.local_width(2.0, view_scale) * view_scale
		check(is_equal_approx(on_screen, 2.0), "%s px/cm: riga di %s px sullo schermo" % [ppcm, on_screen])

func test_the_grid_in_a_scaled_view_is_drawn_at_least_one_pixel_wide() -> void:
	var view := Node2D.new()
	var grid := GridOverlay.new()
	view.add_child(grid)
	host.add_child(view)
	view.scale = Vector2.ONE * _combat_scale(PROJECTOR_PPCM)
	var on_screen := grid.current_local_width() * view.scale.x
	check(on_screen >= 1.0, "al proiettore la riga e' di %s px" % on_screen)
	view.queue_free()

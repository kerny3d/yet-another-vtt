extends Node2D
class_name PingMarker
## A momentary "look here" marker placed by the master (feature 013).
##
## It draws a bright circle at its origin and fades out over PING_DURATION, then
## frees itself. It is a child of a MapView's PingLayer, so it inherits the map
## transform (pan, physical scale, rotation) and is positioned in map-pixel space.

const PING_DURATION := 4.0
## Marker radius as a fraction of the cell size.
const PING_RADIUS_CELL_FRACTION := 0.5
const RING_WIDTH := 3.0
const FILL_COLOR := Color(1.0, 0.9, 0.2, 0.35)
const RING_COLOR := Color(1.0, 0.85, 0.1, 0.95)

var _radius: float = 0.0

## Size the marker from the cell size and start the fade-and-free lifetime.
func start(cell_size_px: int) -> void:
	_radius = cell_size_px * PING_RADIUS_CELL_FRACTION
	queue_redraw()
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, PING_DURATION).from(1.0)
	tween.tween_callback(queue_free)

func _draw() -> void:
	if _radius <= 0.0:
		return
	draw_circle(Vector2.ZERO, _radius, FILL_COLOR)
	draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 48, RING_COLOR, RING_WIDTH)

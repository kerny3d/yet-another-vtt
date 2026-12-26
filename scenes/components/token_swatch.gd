class_name TokenSwatch
extends Button
## A token in miniature (feature 039): the button that stands for how a PC or
## an NPC looks on the map - its colour, its icon, and for an NPC the edge of
## its attitude - drawn the way TokenNode draws it, so the list and the map
## read the same. Pressing it is up to the owner (it opens the editor).

enum Shape { DISC, SQUARE }

var shape: Shape = Shape.SQUARE:
	set(value):
		shape = value
		queue_redraw()
var fill: Color = Color.GRAY:
	set(value):
		fill = value
		queue_redraw()
var icon_id: String = "":
	set(value):
		icon_id = value
		_icon = TokenLibrary.texture(icon_id)
		queue_redraw()
## "" for a PC; hostile, neutral or ally for an NPC.
var attitude: String = "":
	set(value):
		attitude = value
		queue_redraw()
var dead := false:
	set(value):
		dead = value
		queue_redraw()

## Held here, not only while drawing: drawing keeps no reference, and an icon
## nobody else holds would be freed and show as a plain square.
var _icon: Texture2D = null

const EDGE_PX := 2.5

func _init() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(26, 26)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _draw() -> void:
	var side := minf(size.x, size.y) - 2.0
	var rect := Rect2((size - Vector2(side, side)) * 0.5, Vector2(side, side))
	var colour := fill
	if dead:
		var grey := clampf(fill.get_luminance(), 0.30, 0.46)
		colour = Color(grey, grey, grey)
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.anti_aliasing = true
	if shape == Shape.DISC:
		box.set_corner_radius_all(int(side))
		box.border_color = Color(0, 0, 0, 0.5)
		box.set_border_width_all(1)
	else:
		box.border_color = Attitude.edge_color(attitude) if attitude != "" else Color(0, 0, 0, 0.5)
		box.set_border_width_all(int(EDGE_PX))
		if Attitude.rounded(attitude):
			box.set_corner_radius_all(int(side * 0.28))
	if is_hovered():
		box.shadow_color = Color(1, 1, 1, 0.35)
		box.shadow_size = 2
	draw_style_box(box, rect)
	if _icon != null:
		var ink := Color.BLACK if colour.get_luminance() > 0.55 else Color.WHITE
		var icon_side := side * 0.66
		draw_texture_rect(_icon, Rect2(rect.get_center() - Vector2(icon_side, icon_side) * 0.5,
			Vector2(icon_side, icon_side)), false, ink.lerp(Color(0.35, 0.35, 0.35), 0.5) if dead else ink)
	if dead:
		var x := Color(0.1, 0, 0)
		var r := rect.grow(-3)
		draw_line(r.position, r.end, x, 2.0)
		draw_line(Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), x, 2.0)

func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_ENTER or what == NOTIFICATION_MOUSE_EXIT:
		queue_redraw()

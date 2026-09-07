extends RefCounted
class_name ForgeFeature
## One editable object on the Map Forge board (feature 018).
##
## There is deliberately ONE kind of object, however it was created. Clicking
## corners with the area tool and painting freehand with a brush both end up
## here, as a ring of anchors: that is what makes everything on the board
## selectable and editable by the same handles, instead of the tool that drew a
## thing deciding forever what can be done to it afterwards.
##
## What the master edits is the ANCHORS. What gets drawn is the outline computed
## from them, which is then perturbed by noise at render time - so moving a
## handle moves the shape without ever freezing the natural edge into the data.

const DEFAULT_TENSION := 0.25

## "area" (a closed region filled with terrain) or "path" (a stroke: river, road).
var mode: String = "area"
## Which terrain or stroke type, keyed into ForgePalette.
var key: String = ""

## The editable handles. An area closes back to the first; a path does not.
var anchors := PackedVector2Array()
## Per-anchor curve weight: 0 is a hard corner, larger bulges the curve out.
## One entry per anchor, kept in step with `anchors`.
var tensions := PackedFloat32Array()
## Straight segments between anchors, or a smooth curve through them. The area
## tool starts sharp (you clicked corners); a painted area starts smooth
## (you never clicked anything, so there are no corners to respect).
var smooth: bool = false

## Per-object randomness. Two areas with the same shape and different seeds get
## different trees and a differently wobbling border, which is the cheapest
## useful edit there is.
var seed: int = 1
## Multiplies how tightly stamps are packed. 1.0 is the terrain's own default.
var density: float = 1.0

static func make(p_mode: String, p_key: String, p_anchors: PackedVector2Array,
		p_seed: int, p_smooth := false) -> ForgeFeature:
	var f := ForgeFeature.new()
	f.mode = p_mode
	f.key = p_key
	f.anchors = p_anchors
	f.smooth = p_smooth
	f.seed = p_seed
	f.reset_tensions()
	return f

func reset_tensions() -> void:
	tensions = PackedFloat32Array()
	for _i in anchors.size():
		tensions.append(DEFAULT_TENSION)

func tension_at(index: int) -> float:
	return tensions[index] if index < tensions.size() else DEFAULT_TENSION

func insert_anchor(index: int, point: Vector2) -> void:
	anchors.insert(index, point)
	tensions.insert(index, DEFAULT_TENSION)

func remove_anchor(index: int) -> void:
	if index < 0 or index >= anchors.size():
		return
	anchors.remove_at(index)
	if index < tensions.size():
		tensions.remove_at(index)

func min_anchors() -> int:
	return 3 if mode == "area" else 2

## The shape the anchors describe, ready to draw or fill.
##
## Sharp mode returns the anchors themselves. Smooth mode runs a curve through
## them whose tangents follow each anchor's neighbours, scaled by that anchor's
## weight - so one handle can be a soft bay and the next a sharp headland.
func outline() -> PackedVector2Array:
	var n := anchors.size()
	if n < 2:
		return anchors
	if not smooth:
		return anchors

	var closed := mode == "area" and n >= 3
	var curve := Curve2D.new()
	var count := n + 1 if closed else n
	for i in range(count):
		var idx := i % n
		var prev: Vector2
		var next: Vector2
		if closed:
			prev = anchors[(idx - 1 + n) % n]
			next = anchors[(idx + 1) % n]
		else:
			prev = anchors[maxi(idx - 1, 0)]
			next = anchors[mini(idx + 1, n - 1)]
		var tangent := (next - prev) * tension_at(idx)
		curve.add_point(anchors[idx], -tangent, tangent)

	var points := curve.tessellate(4, 2.0)
	# Drop the duplicated closing point: a polygon with a zero-length edge is a
	# degenerate triangle waiting to happen.
	if closed and points.size() >= 2 and points[0].is_equal_approx(points[points.size() - 1]):
		points.remove_at(points.size() - 1)
	return points

## Does this object cover `point`? Areas test their filled shape; paths test a
## band around the stroke, since a line has no inside.
func contains(point: Vector2, path_width: float) -> bool:
	var shape := outline()
	if mode == "area":
		return shape.size() >= 3 and Geometry2D.is_point_in_polygon(point, shape)
	for i in range(shape.size() - 1):
		if Geometry2D.get_closest_point_to_segment(point, shape[i], shape[i + 1])\
				.distance_to(point) <= maxf(path_width, 12.0):
			return true
	return false

## Index of the anchor under `point`, or -1.
func anchor_at(point: Vector2, radius: float) -> int:
	for i in anchors.size():
		if anchors[i].distance_to(point) <= radius:
			return i
	return -1

## Where a new anchor should go to land on the edge under `point`: the index to
## insert at, or -1 when the point is not near the outline.
func edge_insert_index(point: Vector2, radius: float) -> int:
	var n := anchors.size()
	if n < 2:
		return -1
	var best := -1
	var best_distance := radius
	var last := n if mode == "area" else n - 1
	for i in range(last):
		var a := anchors[i]
		var b := anchors[(i + 1) % n]
		var d := Geometry2D.get_closest_point_to_segment(point, a, b).distance_to(point)
		if d < best_distance:
			best_distance = d
			best = i + 1
	return best

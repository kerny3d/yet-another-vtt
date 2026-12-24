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

## "area" (a closed region filled with terrain), "path" (a stroke: river, road)
## "light" (a fire placed on one point, feature 031) or "building" (four corners
## of a rectangle, feature 056: see ForgeBuilding) or "wall" (a boundary, a chain
## of points, feature 057: see ForgeWall) or "object" (a well, a cart... on one
## point, feature 058: see ForgeObjects).
var mode: String = "area"
## Which terrain or stroke type, keyed into ForgePalette.
var key: String = ""

## The editable handles. An area closes back to the first; a path does not.
var anchors := PackedVector2Array()

## Per-object randomness. Two areas with the same shape and different seeds get
## different trees and a differently wobbling border, which is the cheapest
## useful edit there is.
var seed: int = 1
## Multiplies how tightly stamps are packed. 1.0 is the terrain's own default.
var density: float = 1.0
## What the master calls it in the element list (feature 027): "Forest 2",
## "Old Wood". Not unique, just a label.
var name: String = ""
## Hidden elements stay in the drawing but are neither drawn nor exported.
var visible: bool = true
## Which way a light or a building faces, in degrees clockwise (feature 031): a
## wall torch at 0 hangs on a wall to its north. A light turns in steps of 45, a
## building in steps of 15, like the rows of a field.
var angle: int = 0

static func make(p_mode: String, p_key: String, p_anchors: PackedVector2Array,
		p_seed: int) -> ForgeFeature:
	var f := ForgeFeature.new()
	f.mode = p_mode
	f.key = p_key
	f.anchors = p_anchors
	f.seed = p_seed
	return f

func insert_anchor(index: int, point: Vector2) -> void:
	anchors.insert(index, point)

func remove_anchor(index: int) -> void:
	if index < 0 or index >= anchors.size():
		return
	var last := anchors.size() - 1
	if mode == "wall" and ForgeWall.is_closed(anchors) and (index == 0 or index == last):
		# Both ends of a closed boundary are one point: the ring closes on the next.
		anchors.remove_at(last)
		anchors.remove_at(0)
		anchors.append(anchors[0])
		return
	anchors.remove_at(index)

func min_anchors() -> int:
	match mode:
		"area": return 3
		"building": return 4
		"light", "object": return 1
	return 2

## Radius around a light's point that picks it, in drawing pixels.
const LIGHT_PICK := 16.0

## The shape the anchors describe, ready to draw or fill.
##
## An area is its anchors, plainly: the border it ends up with comes from the
## noise perturbation at render time, and running a curve through the handles
## first only fought that. A path is different - a river or a road is meant to
## flow - so it always runs a curve through its anchors, which is a property of
## being a path rather than a setting anyone has to think about.
func outline() -> PackedVector2Array:
	if mode != "path" or anchors.size() < 2:
		return anchors
	return ForgeGeometry.curve_through(anchors).tessellate(4, 2.0)

## The rectangle an object stands on, turned with it.
func footprint() -> PackedVector2Array:
	var size: Vector2 = ForgePalette.objects().get(key, {}).get("size", Vector2.ONE)
	var half := size * ForgeBuilding.CELL * 0.5
	return Transform2D(deg_to_rad(angle), anchors[0]) * PackedVector2Array([
		-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)])

## Does this object cover `point`? Areas test their filled shape; paths test a
## band around the stroke, since a line has no inside.
func contains(point: Vector2, path_width: float) -> bool:
	if mode == "light":
		return not anchors.is_empty() and anchors[0].distance_to(point) <= LIGHT_PICK
	if mode == "object":
		return not anchors.is_empty() and Geometry2D.is_point_in_polygon(point, footprint())
	var shape := outline()
	if mode == "area" or mode == "building":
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
	if n < 2 or mode == "light" or mode == "building" or mode == "object":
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

class_name ForgeMask
extends RefCounted
## A painting in progress in Map Forge (feature 027): what the brush has covered
## since the last Enter, as a grid of cells.
##
## Painting adds, erasing takes away, as many strokes as the master likes, and
## nothing about it is a polygon until it is confirmed: then the outlines come
## out of the grid (Godot's marching squares), one per separate blob. A grid
## cannot get the polygon booleans of many overlapping strokes wrong, and the
## outlines are perturbed by noise when drawn anyway, so a few pixels of cell
## are invisible.
##
## The grid covers the map and the working margin around it, in drawing pixels.

## Drawing pixels per cell.
const CELL := 4.0
## Blobs smaller than this many cells are stray clicks, not areas.
const MIN_CELLS := 12

var _origin := Vector2.ZERO
var _bits := BitMap.new()
var _size := Vector2i.ZERO

func _init(origin := Vector2(-240, -240), area := Vector2(1880, 1480)) -> void:
	_origin = origin
	_size = Vector2i((area / CELL).ceil())
	_bits.create(_size)

## Paint (or erase) along a stroke with a round brush of `radius` drawing px.
func stroke(points: PackedVector2Array, radius: float, add: bool) -> void:
	if points.is_empty():
		return
	_disc(points[0], radius, add)
	var step := maxf(CELL * 0.5, radius * 0.25)
	for i in range(1, points.size()):
		var a := points[i - 1]
		var b := points[i]
		var length := a.distance_to(b)
		var t := step
		while t < length:
			_disc(a.lerp(b, t / length), radius, add)
			t += step
		_disc(b, radius, add)

## Start from an existing area: its whole inside counts as painted.
func fill(ring: PackedVector2Array) -> void:
	if ring.size() < 3:
		return
	var bounds := Rect2(ring[0], Vector2.ZERO)
	for p in ring:
		bounds = bounds.expand(p)
	var from := _cell_of(bounds.position)
	var to := _cell_of(bounds.end)
	for y in range(maxi(from.y, 0), mini(to.y + 1, _size.y)):
		for x in range(maxi(from.x, 0), mini(to.x + 1, _size.x)):
			if Geometry2D.is_point_in_polygon(_centre_of(Vector2i(x, y)), ring):
				_bits.set_bit(x, y, true)

func is_empty() -> bool:
	return rings().is_empty()

## The painted shapes, one outline per separate blob, in drawing pixels.
func rings() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for polygon in _bits.opaque_to_polygons(Rect2i(Vector2i.ZERO, _size), 0.8):
		if absf(_area(polygon)) < MIN_CELLS:
			continue
		var ring := PackedVector2Array()
		for p in polygon:
			ring.append(_origin + p * CELL)
		out.append(ring)
	return out

## Whether erasing has left a hole inside a painted blob. Areas have none, so
## the editor says how to make one (another area drawn over it).
func has_holes() -> bool:
	var inverse := BitMap.new()
	inverse.create(_size)
	for y in _size.y:
		for x in _size.x:
			inverse.set_bit(x, y, not _bits.get_bit(x, y))
	var whole := Rect2(Vector2.ZERO, Vector2(_size))
	for polygon in inverse.opaque_to_polygons(Rect2i(Vector2i.ZERO, _size), 0.8):
		var touches_edge := false
		for p in polygon:
			if p.x <= 0.5 or p.y <= 0.5 or p.x >= whole.size.x - 0.5 or p.y >= whole.size.y - 0.5:
				touches_edge = true
				break
		if not touches_edge and absf(_area(polygon)) >= 2.0:
			return true
	return false

func _disc(centre: Vector2, radius: float, add: bool) -> void:
	var r := maxf(radius, CELL * 0.5)
	var from := _cell_of(centre - Vector2(r, r))
	var to := _cell_of(centre + Vector2(r, r))
	for y in range(maxi(from.y, 0), mini(to.y + 1, _size.y)):
		for x in range(maxi(from.x, 0), mini(to.x + 1, _size.x)):
			if _centre_of(Vector2i(x, y)).distance_to(centre) <= r:
				_bits.set_bit(x, y, add)

func _cell_of(p: Vector2) -> Vector2i:
	return Vector2i(((p - _origin) / CELL).floor())

func _centre_of(cell: Vector2i) -> Vector2:
	return _origin + (Vector2(cell) + Vector2(0.5, 0.5)) * CELL

static func _area(points: PackedVector2Array) -> float:
	var total := 0.0
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		total += a.x * b.y - b.x * a.y
	return total * 0.5

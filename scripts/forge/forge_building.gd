class_name ForgeBuilding
## The geometry of a building (feature 056): a rectangle on the grid, perhaps
## turned, kept as its four corners.
##
## Corner 0 is the top-left one when the building is not turned, then clockwise.
## The angle is in degrees, clockwise. Everything works in drawing pixels, and
## every edit returns the new corners without touching the old ones.

const CELL := float(ForgeDocument.DEFAULT_PX_PER_CELL)
## A building turns in steps of this many degrees.
const ANGLE_STEP := 15
const _SIGNS: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]

static func corners(centre: Vector2, size: Vector2, angle: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for side in _SIGNS:
		out.append(centre + (side * size * 0.5).rotated(deg_to_rad(angle)))
	return out

static func centre_of(anchors: PackedVector2Array) -> Vector2:
	return (anchors[0] + anchors[2]) * 0.5

static func size_of(anchors: PackedVector2Array) -> Vector2:
	return Vector2(anchors[0].distance_to(anchors[1]), anchors[1].distance_to(anchors[2]))

## The rectangle dragged from one point to another, on the grid lines unless
## `snap` is off. Empty when it is less than a cell wide or deep.
static func dragged(from: Vector2, to: Vector2, snap := true) -> PackedVector2Array:
	if snap:
		from = _to_grid(from)
		to = _to_grid(to)
	var rect := Rect2(from, to - from).abs()
	if rect.size.x < CELL or rect.size.y < CELL:
		return PackedVector2Array()
	return corners(rect.get_center(), rect.size, 0)

static func moved(anchors: PackedVector2Array, angle: int, by: Vector2, snap := true) -> PackedVector2Array:
	if snap and _square_to_grid(angle):
		by = _to_grid(anchors[0] + by) - anchors[0]
	elif snap:
		# A turned building has no side to put on a line: its centre goes to
		# the middle or the corner of a cell.
		var centre := centre_of(anchors)
		by = (centre + by).snapped(Vector2(CELL, CELL) * 0.5) - centre
	return Transform2D(0.0, by) * anchors

## Drag one corner to a point: the opposite one stays, the sides keep their
## direction and never get shorter than a cell.
static func resized(anchors: PackedVector2Array, angle: int, corner: int, to: Vector2,
		snap := true) -> PackedVector2Array:
	var still := anchors[(corner + 2) % 4]
	var turn := deg_to_rad(angle)
	if snap and _square_to_grid(angle):
		to = _to_grid(to)
	var side := _SIGNS[corner]
	# Measured away from the still corner, so dragging past it stops there.
	var size := (to - still).rotated(-turn) * side
	if snap and not _square_to_grid(angle):
		size = _to_grid(size)
	size = size.max(Vector2(CELL, CELL))
	return corners(still + (side * size * 0.5).rotated(turn), size, angle)

## Turn round the centre. A building with one odd side ends half a cell off the
## grid after a quarter turn: it is pushed onto it one way on odd quarters and
## the other way on even ones, so turning on never makes it creep away.
static func turned(anchors: PackedVector2Array, angle: int) -> PackedVector2Array:
	var out := corners(centre_of(anchors), size_of(anchors), angle)
	if not _square_to_grid(angle):
		return out
	var at := out[0] / CELL
	var target := (at + Vector2(0.499, 0.499)).floor() if posmod(angle, 180) == 0 \
		else (at + Vector2(0.501, 0.501)).floor()
	return Transform2D(0.0, target * CELL - out[0]) * out

static func nearest_step(degrees: float) -> int:
	return posmod(int(round(degrees / ANGLE_STEP)) * ANGLE_STEP, 360)

## Where the handle that turns a building is: off the middle of its top side.
static func turn_handle(anchors: PackedVector2Array) -> Vector2:
	var top := (anchors[0] + anchors[1]) * 0.5
	return top + (anchors[0] - anchors[3]).normalized() * 28.0

## The roof's own frame, whose x runs along the ridge - always the longer side:
## {centre, size, rotation in radians}.
static func roof_frame(anchors: PackedVector2Array, angle: int) -> Dictionary:
	var size := size_of(anchors)
	var turn := deg_to_rad(angle)
	if size.y > size.x:
		size = Vector2(size.y, size.x)
		turn += PI * 0.5
	return {"centre": centre_of(anchors), "size": size, "rotation": turn}

static func _square_to_grid(angle: int) -> bool:
	return posmod(angle, 90) == 0

static func _to_grid(point: Vector2) -> Vector2:
	return point.snapped(Vector2(CELL, CELL))

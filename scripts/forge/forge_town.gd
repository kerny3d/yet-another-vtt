class_name ForgeTown
extends RefCounted
## The village and city generator (feature 059). It draws nothing by itself: it
## answers with ordinary elements, the same a hand would put down, lined along
## the roads already there or along those it lays first.
##
## Everything is measured in drawing pixels, 50 per cell.

const CELL := ForgeBuilding.CELL
const KINDS := ["village", "city"]
## Ground one can build on; anything else drawn as an area is kept clear.
const _FREE := ["grass", "sand", "earth", "hills"]
const _SMALLEST_WALLED := 14
const _MAX_LAMPS := 20

var _city := false
var _density := 0.7
var _map := Vector2.ZERO
var _rng := RandomNumberGenerator.new()
## Outlines nothing else may stand on.
var _taken: Array[PackedVector2Array] = []
## Lines to keep off, as [points, half width]: roads, rivers, boundaries.
var _lines := []
## The streets houses line up along, as [points, half width].
var _streets := []
## Where one can build: the map, or what the walls enclose.
var _bounds := PackedVector2Array()
var _grounds: Array[ForgeFeature] = []
var _ways: Array[ForgeFeature] = []
var _standing: Array[ForgeFeature] = []

## `options`: kind ("village" or "city"), density (0-1), walls, seed.
static func generate(size_cells: Vector2i, existing: Array[ForgeFeature], options: Dictionary) -> Array[ForgeFeature]:
	var town := ForgeTown.new()
	town._city = str(options.get("kind", "village")) == "city"
	town._density = clampf(float(options.get("density", 0.7)), 0.0, 1.0)
	town._map = Vector2(size_cells) * CELL
	town._rng.seed = int(options.get("seed", 1))
	town._read(existing)
	town._raise(bool(options.get("walls", false)) and mini(size_cells.x, size_cells.y) >= _SMALLEST_WALLED)
	return town._grounds + town._ways + town._standing

## Whether this element is the ground of a whole city, which belongs under
## everything else in the drawing, what was there before included.
static func is_bed(feature: ForgeFeature) -> bool:
	return feature.has_meta("town_bed")

static func kind_label(kind: String) -> String:
	return TranslationServer.translate("City") if kind == "city" else TranslationServer.translate("Village")

func _raise(walled: bool) -> void:
	var margin := CELL * 0.25
	_bounds = _rect_ring(Rect2(Vector2.ZERO, _map).grow(-margin))
	if walled:
		_wall_in()
	if _city:
		# Feet have worn the grass away between the houses.
		var worn := _bounds if walled else _rect_ring(Rect2(Vector2.ZERO, _map).grow(CELL))
		var bed := _make("area", "earth", worn)
		bed.set_meta("town_bed", true)
		_grounds.append(bed)
	var centre := _map * 0.5
	if _streets.is_empty():
		centre = _lay_streets(walled)
	else:
		centre = _meeting_point()
	_make_square(centre)
	var houses := _line_houses()
	if _city:
		_fill_blocks()
		_hang_lamps()
	else:
		for house in houses:
			_make_yard(house)
		_sow_fields()
	_plant_groves()

# --- What is already there -----------------------------------------------------

func _read(existing: Array[ForgeFeature]) -> void:
	for feature in existing:
		if not feature.visible or feature.anchors.is_empty():
			continue
		match feature.mode:
			"area":
				if not _FREE.has(feature.key):
					_taken.append(feature.outline())
			"building": _taken.append(feature.anchors)
			"object": _taken.append(feature.footprint())
			"light": _taken.append(_box(feature.anchors[0], Vector2(CELL, CELL), 0))
			"wall":
				_lines.append([feature.anchors, float(ForgePalette.walls().get(feature.key, {}).get("width", 10.0)) * 0.5])
			"path":
				var half := float(ForgePalette.paths().get(feature.key, {}).get("width", 40.0)) * 0.5
				_lines.append([feature.outline(), half])
				if feature.key != "river":
					_streets.append([feature.outline(), half])

## Where two streets cross, or the middle of the longest.
func _meeting_point() -> Vector2:
	var best: PackedVector2Array = _streets[0][0]
	for i in _streets.size():
		for j in range(i + 1, _streets.size()):
			for crossing in ForgeGeometry.crossings(_streets[i][0], _streets[j][0]):
				if Geometry2D.is_point_in_polygon(crossing["point"], _bounds):
					return crossing["point"]
		if _length(_streets[i][0]) > _length(best):
			best = _streets[i][0]
	return _along(best, _length(best) * 0.5)[0]

# --- Streets, square and walls ---------------------------------------------------

func _wall_in() -> void:
	var inset := CELL * 1.5
	var cut := CELL * 4.0
	var a := Vector2(inset, inset)
	var b := _map - a
	var ring := PackedVector2Array([Vector2(a.x + cut, a.y), Vector2(b.x - cut, a.y), Vector2(b.x, a.y + cut),
		Vector2(b.x, b.y - cut), Vector2(b.x - cut, b.y), Vector2(a.x + cut, b.y), Vector2(a.x, b.y - cut),
		Vector2(a.x, a.y + cut)])
	var key := "wall" if _city else "palisade"
	var half := float(ForgePalette.walls()[key]["width"]) * 0.5
	var closed := ring + PackedVector2Array([ring[0]])
	_standing.append(_make("wall", key, closed))
	_lines.append([closed, half])
	# Room for the towers, and to walk along the inside.
	var inner := Geometry2D.offset_polygon(ring, -(half + CELL * 0.5))
	if not inner.is_empty():
		_bounds = inner[0]

func _lay_streets(walled: bool) -> Vector2:
	var centre := _map * 0.5 + Vector2(_rng.randf_range(-0.08, 0.08) * _map.x, _rng.randf_range(-0.08, 0.08) * _map.y)
	var out := CELL * 1.5
	if not _city:
		var sway := _map.y * 0.12
		_street("road", [Vector2(-out, centre.y + _rng.randf_range(-sway, sway)),
			Vector2(centre.x * 0.5, centre.y + _rng.randf_range(-sway, sway) * 0.6), centre,
			Vector2((centre.x + _map.x) * 0.5, centre.y + _rng.randf_range(-sway, sway) * 0.6),
			Vector2(_map.x + out, centre.y + _rng.randf_range(-sway, sway))])
		var up := _rng.randf() < 0.5
		for go_up in [up, not up]:
			if go_up != up and _map.x < CELL * 26.0:
				continue
			var end := Vector2(centre.x + _rng.randf_range(-0.2, 0.2) * _map.x, -out if go_up else _map.y + out)
			var half_way := (centre + end) * 0.5 + Vector2(_rng.randf_range(-1.0, 1.0) * CELL, 0.0)
			_street("road" if go_up == up else "trail", [centre, half_way, end])
		return centre
	# A city: two main streets through its gates and side streets between them.
	_street("street", _nearly_straight(Vector2(-out, centre.y), Vector2(_map.x + out, centre.y)))
	_street("street", _nearly_straight(Vector2(centre.x, -out), Vector2(centre.x, _map.y + out)))
	var stop := CELL * (3.2 if walled else 0.0) - (0.0 if walled else out)
	var block := Vector2(12.0, 10.5) * CELL
	for axis in 2:
		for side in [-1.0, 1.0]:
			var at: float = centre[axis] + side * block[axis]
			while at > CELL * 6.5 and at < _map[axis] - CELL * 6.5:
				var place := at + _rng.randf_range(-0.7, 0.7) * CELL
				var other := 1 - axis
				var a := Vector2.ZERO
				var b := Vector2.ZERO
				a[axis] = place
				b[axis] = place
				a[other] = stop
				b[other] = _map[other] - stop
				_street("street", _nearly_straight(a, b))
				at += side * block[axis]
	return centre

## Four points on a line, the middle ones a little off: no street is ruled.
func _nearly_straight(a: Vector2, b: Vector2) -> Array:
	var across := (b - a).normalized().orthogonal()
	return [a, a.lerp(b, 0.33) + across * _rng.randf_range(-9.0, 9.0),
		a.lerp(b, 0.67) + across * _rng.randf_range(-9.0, 9.0), b]

func _street(key: String, points: Array) -> void:
	var feature := _make("path", key, PackedVector2Array(points))
	var half := float(ForgePalette.paths()[key]["width"]) * 0.5
	_ways.append(feature)
	_lines.append([feature.outline(), half])
	_streets.append([feature.outline(), half])

func _make_square(centre: Vector2) -> void:
	var small := minf(_map.x, _map.y)
	if small < CELL * 10.0:
		return
	var size := Vector2(8.0, 7.0) if _city else Vector2(5.5, 4.5)
	if small < CELL * 20.0:
		size *= 0.75
	size *= CELL
	var ring := PackedVector2Array()
	if _city:
		ring = _box(centre, size, 0)
	else:
		for i in 9:
			ring.append(centre + Vector2.from_angle(TAU * i / 9.0) * size * 0.5 * _rng.randf_range(0.85, 1.1))
	if not _clear_of_taken(ring) or not _inside(ring):
		return
	_ways.append(_make("area", "cobbles" if _city else "earth", ring))
	var middle := "well"
	if _city:
		middle = "fountain" if _rng.randf() < 0.65 else "statue"
	_place(middle, centre, 0)
	# Stalls in the corners, facing the middle and leaving the streets free.
	var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for corner in corners:
		if _rng.randf() > (0.9 if _city else 0.35):
			continue
		var at: Vector2 = centre + corner * (size * 0.5 - Vector2(1.15, 0.85) * CELL)
		_place("stall" if _city or _rng.randf() < 0.5 else "cart", at, 0 if corner.y < 0.0 else 180)
	_taken.append(ring)

# --- Houses --------------------------------------------------------------------

## Both sides of every street, one house after the other.
func _line_houses() -> Array:
	var houses := []
	for street in _streets:
		var points: PackedVector2Array = street[0]
		var length := _length(points)
		for side in [-1.0, 1.0]:
			var walked := _rng.randf_range(0.0, 1.5) * CELL
			var tight := false
			while walked < length:
				if _rng.randf() > lerpf(0.55 if _city else 0.25, 1.0, _density):
					walked += _rng.randf_range(1.5, 4.0) * CELL
					continue
				var front := _pick(3.0, 5.5) if _city else _pick(3.5, 6.0)
				var deep := _pick(3.5, 5.0) if _city else _pick(3.0, 4.0)
				var setback := _rng.randf_range(0.15, 0.35) if _city else _rng.randf_range(0.6, 1.6)
				if tight:
					# The last one did not fit: a narrow house may.
					front = _pick(2.5, 3.0)
					deep = _pick(2.5, 3.5)
				var here := _along(points, walked + front * 0.5)
				var way: Vector2 = here[1]
				var angle := ForgeBuilding.nearest_step(rad_to_deg(way.angle()))
				var off: Vector2 = way.orthogonal() * side
				var at: Vector2 = here[0] + off * (float(street[1]) + setback * CELL + deep * 0.5)
				if _build(at, Vector2(front, deep), angle):
					tight = false
					houses.append({"at": at, "size": Vector2(front, deep), "angle": angle, "off": off})
					_leave_things(at, Vector2(front, deep), angle, off)
					walked += front + (_rng.randf_range(0.0, 0.5) if _city \
						else lerpf(4.0, 1.0, _density) * _rng.randf_range(0.7, 1.4)) * CELL
				else:
					if tight or not _city:
						walked += CELL * 0.5
					tight = _city and not tight
	return houses

## What is left inside the blocks: smaller houses, workshops, stables.
func _fill_blocks() -> void:
	var tries := int(_map.x * _map.y / (CELL * CELL) * 0.9 * _density)
	for i in tries:
		var at := Vector2(_rng.randf() * _map.x, _rng.randf() * _map.y)
		_build(at, Vector2(_pick(2.5, 4.0), _pick(2.0, 3.0)), 90 * _rng.randi_range(0, 1), 0.35)

func _build(at: Vector2, size: Vector2, angle: int, room := -1.0) -> bool:
	var apart := room if room >= 0.0 else (0.06 if _city else 0.5)
	var walls := ForgeBuilding.corners(at, size, angle)
	if not _fits(ForgeBuilding.corners(at, size + Vector2.ONE * apart * CELL * 2.0, angle), walls, 4.0 if _city else 14.0):
		return false
	var roll := _rng.randf()
	var roof := "tiles" if roll < 0.6 else "slate" if roll < 0.88 else "shingles"
	if not _city:
		roof = "thatch" if roll < 0.6 else "shingles"
	var house := _make("building", roof, walls)
	house.angle = angle
	_standing.append(house)
	_taken.append(walls)
	return true

## Barrels, crates and the like against a side of the house, now and then.
func _leave_things(at: Vector2, size: Vector2, angle: int, off: Vector2) -> void:
	if _rng.randf() > (0.3 if _city else 0.45):
		return
	var things := ["barrels", "crates"] if _city else ["barrels", "woodpile", "crates", "trough", "cart"]
	var key: String = things[_rng.randi_range(0, things.size() - 1)]
	var room: Vector2 = ForgePalette.objects()[key]["size"] * CELL
	var way := off.orthogonal() * (1.0 if _rng.randf() < 0.5 else -1.0)
	# Turned so that its long side runs along the wall.
	var spot := at + way * (size.x * 0.5 + room.y * 0.5 + 6.0) + off * _rng.randf_range(-0.2, 0.2) * size.y
	_place(key, spot, posmod(angle + 90, 360))

# --- Around the houses -----------------------------------------------------------

## Behind some houses, a fenced yard: a vegetable plot, a haystack.
func _make_yard(house: Dictionary) -> void:
	if _rng.randf() > 0.6:
		return
	var size: Vector2 = house["size"]
	var angle: int = house["angle"]
	var off: Vector2 = house["off"]
	var deep := _pick(3.0, 5.0)
	var middle: Vector2 = house["at"] + off * (size.y * 0.5 + deep * 0.5)
	var yard := _box(middle + off * 3.0, Vector2(size.x, deep - 6.0), angle)
	if not _fits(yard, yard, 10.0):
		return
	var way := off.orthogonal() * size.x * 0.5
	var back: Vector2 = off * deep * 0.5
	_standing.append(_make("wall", "fence" if _rng.randf() < 0.7 else "hedge", PackedVector2Array([
		middle - back - way, middle + back - way, middle + back + way, middle - back + way])))
	if _rng.randf() < 0.6:
		var plot := _make("area", "field", _box(middle + off * 6.0, Vector2(size.x, deep) - Vector2(1.2, 1.2) * CELL, angle))
		plot.angle = angle
		_grounds.append(plot)
	else:
		_place("haystack" if _rng.randf() < 0.6 else "woodpile", middle, angle)
	_taken.append(yard)

func _sow_fields() -> void:
	var wanted := clampi(int(_map.x * _map.y / (CELL * CELL) / 220.0), 1, 8)
	for i in 80:
		if wanted <= 0:
			return
		var size := Vector2(_pick(5.0, 9.0), _pick(4.0, 7.0))
		var angle := ForgeBuilding.nearest_step([0, 0, 15, 345, 90][_rng.randi_range(0, 4)])
		var at := Vector2(_rng.randf() * _map.x, _rng.randf() * _map.y)
		var ring := _box(at, size, angle)
		if not _fits(_box(at, size + Vector2(CELL, CELL), angle), ring, 20.0):
			continue
		var field := _make("area", "wheat" if _rng.randf() < 0.5 else "field", ring)
		field.angle = angle
		_grounds.append(field)
		_taken.append(ring)
		wanted -= 1

## Trees where nothing else came to stand.
func _plant_groves() -> void:
	var wanted := clampi(int(_map.x * _map.y / (CELL * CELL) / 160.0), 1, 10)
	for i in 120:
		if wanted <= 0:
			return
		var r := (_rng.randf_range(0.9, 1.5) if _city else _rng.randf_range(1.5, 3.2)) * CELL
		var at := Vector2(_rng.randf() * _map.x, _rng.randf() * _map.y)
		var ring := PackedVector2Array()
		for k in 8:
			ring.append(at + Vector2.from_angle(TAU * k / 8.0) * r * _rng.randf_range(0.8, 1.15))
		if not _fits(ring, ring, 24.0):
			continue
		_grounds.append(_make("area", "forest", ring))
		_taken.append(ring)
		wanted -= 1

func _hang_lamps() -> void:
	var lamps := 0
	for street in _streets:
		var points: PackedVector2Array = street[0]
		var side := 1.0
		var walked := CELL * 3.0
		while walked < _length(points) and lamps < _MAX_LAMPS:
			var here := _along(points, walked)
			var at: Vector2 = here[0] + (here[1] as Vector2).orthogonal() * side * (float(street[1]) - 7.0)
			walked += CELL * 7.0
			side = -side
			if not Geometry2D.is_point_in_polygon(at, _bounds) or not _clear_of_taken(_box(at, Vector2(20, 20), 0)) \
					or _on_another_street(at, street):
				continue
			_standing.append(_make("light", "lamp", PackedVector2Array([at])))
			lamps += 1

func _on_another_street(at: Vector2, street: Array) -> bool:
	for other in _streets:
		if other != street and not ForgeGeometry.clear_of(at, [other], 4.0):
			return true
	return false

func _place(key: String, at: Vector2, angle: int) -> void:
	var object := _make("object", key, PackedVector2Array([at]))
	object.angle = ForgeBuilding.nearest_step(angle)
	var room := object.footprint()
	if not _clear_of_taken(room) or not _inside(room):
		return
	# What marks the middle of a square stands where the streets meet; all the
	# rest leaves them free.
	if not key in ["well", "fountain", "statue"] and not _off_lines(room, 2.0):
		return
	_standing.append(object)
	_taken.append(room)

# --- Helpers -------------------------------------------------------------------

func _make(mode: String, key: String, anchors: PackedVector2Array) -> ForgeFeature:
	return ForgeFeature.make(mode, key, anchors, _rng.randi_range(1, 99999))

## A length in half cells, between two in cells, in pixels.
func _pick(from: float, to: float) -> float:
	return _rng.randi_range(int(from * 2.0), int(to * 2.0)) * 0.5 * CELL

## `room` must be free of other things, `shape` itself clear of every line.
func _fits(room: PackedVector2Array, shape: PackedVector2Array, off_lines: float) -> bool:
	return _inside(shape) and _clear_of_taken(room) and _off_lines(shape, off_lines)

func _inside(shape: PackedVector2Array) -> bool:
	for point in shape:
		if not Geometry2D.is_point_in_polygon(point, _bounds):
			return false
	return true

func _clear_of_taken(shape: PackedVector2Array) -> bool:
	for other in _taken:
		if not Geometry2D.intersect_polygons(shape, other).is_empty():
			return false
	return true

func _off_lines(shape: PackedVector2Array, clearance: float) -> bool:
	for line in _lines:
		var points: PackedVector2Array = line[0]
		var least := float(line[1]) + clearance
		for i in range(points.size() - 1):
			if Geometry2D.is_point_in_polygon(points[i], shape):
				return false
			for k in shape.size():
				var near := Geometry2D.get_closest_points_between_segments(points[i], points[i + 1],
					shape[k], shape[(k + 1) % shape.size()])
				if near[0].distance_to(near[1]) < least:
					return false
	return true

static func _box(centre: Vector2, size: Vector2, angle: int) -> PackedVector2Array:
	return ForgeBuilding.corners(centre, size, angle)

static func _rect_ring(rect: Rect2) -> PackedVector2Array:
	return _box(rect.get_center(), rect.size, 0)

static func _length(points: PackedVector2Array) -> float:
	var total := 0.0
	for i in range(points.size() - 1):
		total += points[i].distance_to(points[i + 1])
	return total

## [point, direction] at a distance walked down a line.
static func _along(points: PackedVector2Array, distance: float) -> Array:
	var left := distance
	for i in range(points.size() - 1):
		var step := points[i].distance_to(points[i + 1])
		if step > 0.0 and (left <= step or i == points.size() - 2):
			var way := (points[i + 1] - points[i]) / step
			return [points[i] + way * left, way]
		left -= step
	return [points[0], Vector2.RIGHT]

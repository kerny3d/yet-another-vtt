class_name ForgeGeometry
## Geometry helpers that turn what the master DREW into something that looks
## grown rather than drawn (feature 018).
##
## The master clicks a handful of corners. Filling that literal polygon is what
## makes a wood look like a green pentagon, so nothing here uses the outline as
## given: the boundary is first resampled densely, then pushed in and out along
## its own normal by a noise field. Because the noise is sampled in CANVAS space
## rather than along the outline, the wobble is stable while editing and two
## regions that touch wobble in agreement instead of crossing each other.

## Walk a closed outline and emit a point every `spacing` pixels.
static func resample_closed(points: PackedVector2Array, spacing: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := points.size()
	if n < 2 or spacing <= 0.0:
		return points
	for i in range(n):
		var a := points[i]
		var b := points[(i + 1) % n]
		var seg := b - a
		var steps := maxi(1, int(ceil(seg.length() / spacing)))
		for s in range(steps):
			out.append(a + seg * (float(s) / steps))
	return out

## True when the outline runs clockwise, which tells us which way is "outwards".
static func _is_clockwise(points: PackedVector2Array) -> bool:
	var area := 0.0
	var n := points.size()
	for i in range(n):
		var a := points[i]
		var b := points[(i + 1) % n]
		area += (b.x - a.x) * (b.y + a.y)
	return area > 0.0

## Push every point of a closed outline along its outward normal by a noise
## field, so a hand-drawn polygon acquires an irregular natural edge.
static func perturb_closed(points: PackedVector2Array, noise: FastNoiseLite,
		amplitude: float, spacing := 9.0) -> PackedVector2Array:
	if points.size() < 3 or amplitude <= 0.0:
		return points
	var dense := resample_closed(points, spacing)
	var n := dense.size()
	if n < 3:
		return points
	var outward := 1.0 if _is_clockwise(dense) else -1.0
	var out := PackedVector2Array()
	out.resize(n)
	for i in range(n):
		var prev := dense[(i - 1 + n) % n]
		var next := dense[(i + 1) % n]
		var tangent := (next - prev).normalized()
		var normal := Vector2(tangent.y, -tangent.x) * outward
		var p := dense[i]
		var d := noise.get_noise_2d(p.x, p.y) * amplitude
		out[i] = p + normal * d
	return out

## Grow or shrink a closed outline. Returns every resulting ring, because an
## inset can split a narrow shape into several pieces (or erase it entirely).
static func offset_closed(points: PackedVector2Array, delta: float) -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array] = []
	if points.size() < 3:
		return result
	if is_zero_approx(delta):
		result.append(points)
		return result
	for ring in Geometry2D.offset_polygon(points, delta, Geometry2D.JOIN_ROUND):
		if ring.size() >= 3:
			result.append(ring)
	return result

## A soft band along a closed outline (feature 026): opaque on the inside edge,
## transparent on the outside one, `width` px across and centred on the line.
##
## Laid over an area filled up to the band's inner edge, it is what turns a cut
## border into a blend; the terrain shader breaks the fade up with noise so the
## blend is ragged rather than a blur. Returns {points, colors, indices}, ready
## for an ArrayMesh: two vertices per outline point, inner then outer.
static func feather_strip(ring: PackedVector2Array, width: float) -> Dictionary:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var n := ring.size()
	if n < 3 or width <= 0.0:
		return {"points": points, "colors": colors, "indices": indices}
	var outward := -1.0 if _is_clockwise(ring) else 1.0
	var half := width * 0.5
	for i in n:
		var prev := ring[(i - 1 + n) % n]
		var next := ring[(i + 1) % n]
		var tangent := (next - prev).normalized()
		var normal := Vector2(tangent.y, -tangent.x) * outward
		points.append(ring[i] - normal * half)
		colors.append(Color(1, 1, 1, 1))
		points.append(ring[i] + normal * half)
		colors.append(Color(1, 1, 1, 0))
	for i in n:
		var j := (i + 1) % n
		var a := i * 2
		var c := j * 2
		indices.append_array([a, a + 1, c + 1, a, c + 1, c])
	return {"points": points, "colors": colors, "indices": indices}

## One scattered stamp: where it goes and how big it is.
class Placement:
	var position: Vector2
	var scale: float
	var stamp: int  # index into the terrain's stamp list

	func _init(p: Vector2, s: float, idx: int) -> void:
		position = p
		scale = s
		stamp = idx

## Sprinkle stamps over a region.
##
## Points come from a jittered grid rather than a plain random spray: pure random
## placement clumps and leaves bald patches, while a grid with up to half a cell
## of jitter stays evenly dense yet reads as irregular.
##
## The `fringe` band is what actually sells a treeline. Inside the outline every
## candidate is kept; in the band just outside it, a second noise field decides -
## so the wood thins out in clumps and tongues, the way a real one does, instead
## of stopping dead on a line.
static func scatter(outline: PackedVector2Array, spacing: float, fringe: float,
		scale_range: Array, stamp_count: int, noise: FastNoiseLite,
		rng: RandomNumberGenerator) -> Array[Placement]:
	var out: Array[Placement] = []
	if outline.size() < 3 or spacing <= 0.0 or stamp_count <= 0:
		return out

	var area := outline
	var fringed := outline
	if fringe > 0.0:
		var grown := offset_closed(outline, fringe)
		if not grown.is_empty():
			fringed = grown[0]

	var bounds := Rect2(fringed[0], Vector2.ZERO)
	for p in fringed:
		bounds = bounds.expand(p)

	var cols := int(ceil(bounds.size.x / spacing))
	var rows := int(ceil(bounds.size.y / spacing))
	for gy in range(rows + 1):
		for gx in range(cols + 1):
			var jitter := Vector2(rng.randf(), rng.randf()) * spacing
			var p := bounds.position + Vector2(gx, gy) * spacing + jitter
			if not Geometry2D.is_point_in_polygon(p, fringed):
				continue
			if not Geometry2D.is_point_in_polygon(p, area):
				# In the outer band: let a second noise field carve the treeline
				# into clumps instead of a uniform halo.
				if noise.get_noise_2d(p.x * 1.7 + 1000.0, p.y * 1.7 - 1000.0) < 0.05:
					continue
			var s: float = rng.randf_range(float(scale_range[0]), float(scale_range[1]))
			out.append(Placement.new(p, s, rng.randi_range(0, stamp_count - 1)))

	# Painter's order: things lower on the map overlap the ones behind them.
	out.sort_custom(func(a: Placement, b: Placement) -> bool: return a.position.y < b.position.y)
	return out

## Turn a handful of clicks into a smooth curve. Tangents follow the neighbours
## (Catmull-Rom style), so the master gets a flowing line without ever having to
## drag a bezier handle.
static func curve_through(points: PackedVector2Array) -> Curve2D:
	var curve := Curve2D.new()
	var n := points.size()
	for i in range(n):
		var prev := points[maxi(i - 1, 0)]
		var next := points[mini(i + 1, n - 1)]
		var tangent := (next - prev) * 0.25
		curve.add_point(points[i], -tangent, tangent)
	return curve

## Nudge a stroke sideways with noise, so a river meanders instead of following
## a suspiciously perfect spline.
static func wobble_polyline(points: PackedVector2Array, noise: FastNoiseLite,
		amplitude: float) -> PackedVector2Array:
	var n := points.size()
	if n < 3 or amplitude <= 0.0:
		return points
	var out := PackedVector2Array()
	out.resize(n)
	for i in range(n):
		var prev := points[maxi(i - 1, 0)]
		var next := points[mini(i + 1, n - 1)]
		var tangent := (next - prev).normalized()
		var normal := Vector2(tangent.y, -tangent.x)
		var p := points[i]
		# Ends stay put, so a river still meets the lake it was drawn into.
		var ends := clampf(minf(i, n - 1 - i) / 6.0, 0.0, 1.0)
		out[i] = p + normal * noise.get_noise_2d(p.x, p.y) * amplitude * ends
	return out

## Turn a freehand brush stroke into the closed shape it painted: the path swept
## by a disc of `radius`, which is exactly what offsetting the polyline gives.
## Returns an empty ring when the stroke was too short to cover anything.
static func stroke_hull(path: PackedVector2Array, radius: float) -> PackedVector2Array:
	if path.is_empty() or radius <= 0.0:
		return PackedVector2Array()
	var line := path
	if line.size() == 1:
		# A single dab still has an extent; give the offset something to sweep.
		line = PackedVector2Array([line[0], line[0] + Vector2(0.01, 0.0)])
	var rings := Geometry2D.offset_polyline(line, radius, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND)
	var best := PackedVector2Array()
	for ring in rings:
		if ring.size() > best.size():
			best = ring
	return best

## Ramer-Douglas-Peucker: drop the points that were not making a difference.
##
## The swept hull of a stroke has hundreds of vertices, which is unusable as
## editing handles. This keeps only the ones that carry the shape, so the master
## ends up dragging a dozen anchors instead of a cloud of them. `epsilon` is how
## far the simplified line may stray from the original, in pixels.
static func simplify(points: PackedVector2Array, epsilon: float) -> PackedVector2Array:
	var n := points.size()
	if n < 3 or epsilon <= 0.0:
		return points
	var keep := []
	keep.resize(n)
	keep.fill(false)
	keep[0] = true
	keep[n - 1] = true
	var stack := [[0, n - 1]]
	while not stack.is_empty():
		var range_: Array = stack.pop_back()
		var first: int = range_[0]
		var last: int = range_[1]
		var worst := 0.0
		var worst_index := -1
		for i in range(first + 1, last):
			var d := Geometry2D.get_closest_point_to_segment(
				points[i], points[first], points[last]).distance_to(points[i])
			if d > worst:
				worst = d
				worst_index = i
		if worst_index != -1 and worst > epsilon:
			keep[worst_index] = true
			stack.append([first, worst_index])
			stack.append([worst_index, last])
	var out := PackedVector2Array()
	for i in n:
		if keep[i]:
			out.append(points[i])
	return out

## Absolute area of a ring, used to tell an outer boundary from a hole.
static func ring_area(ring: PackedVector2Array) -> float:
	var total := 0.0
	var n := ring.size()
	for i in range(n):
		var a := ring[i]
		var b := ring[(i + 1) % n]
		total += a.x * b.y - b.x * a.y
	return absf(total) * 0.5

## Untangle a ring that crosses itself into a set of simple ones.
##
## Dragging a handle across another edge turns an outline into a figure of eight,
## and a self-crossing ring is not merely ugly: the even-odd point test the
## scatter relies on sees the two lobes cancel out, so the region reads as very
## nearly empty and the trees disappear. Unioning the ring with itself makes the
## clipper resolve the crossings and hand back simple rings instead.
##
## Rings wound against the outer one are holes. They are dropped rather than
## drawn, because nothing here models a region with a hole in it yet - a mangled
## shape stays usable, which is the point, without pretending to be more.
static func simple_rings(ring: PackedVector2Array) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	if ring.size() < 3:
		return out
	var parts := Geometry2D.merge_polygons(ring, ring)
	if parts.is_empty():
		out.append(ring)
		return out
	var outer := 0
	var largest := -1.0
	for i in parts.size():
		var area := ring_area(parts[i])
		if area > largest:
			largest = area
			outer = i
	var winding := Geometry2D.is_polygon_clockwise(parts[outer])
	for part in parts:
		if part.size() >= 3 and Geometry2D.is_polygon_clockwise(part) == winding:
			out.append(part)
	return out

## Merge a freshly painted shape into one already on the board, so painting over
## a wood extends it instead of stacking a second wood on top of it.
##
## Whether to merge is decided by an explicit overlap test rather than by reading
## it off the shape of the result: a union can legitimately come back as several
## rings (an outer boundary plus holes), and inferring "they did not touch" from
## that would silently leave duplicate areas behind. Returns an empty ring when
## the two really are separate, which is the caller's cue to keep them so.
static func union_rings(a: PackedVector2Array, b: PackedVector2Array) -> PackedVector2Array:
	if a.size() < 3 or b.size() < 3:
		return PackedVector2Array()
	if Geometry2D.intersect_polygons(a, b).is_empty():
		return PackedVector2Array()
	var best := PackedVector2Array()
	var best_area := 0.0
	for ring in Geometry2D.merge_polygons(a, b):
		var area := ring_area(ring)
		if ring.size() >= 3 and area > best_area:
			best_area = area
			best = ring
	return best

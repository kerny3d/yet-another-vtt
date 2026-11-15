class_name DiceShapes
## The geometry of the dice (feature 024): which faces each die has, which
## number sits on which face, and which number a die shows once it lies still.
##
## Every die is built from its vertices alone. The faces are found as the
## convex hull - every plane through three vertices that has all the others on
## one side - so a d10 is described by where its corners are, not by a
## hand-written list of kites that could be subtly wrong.
##
## Numbers follow real dice: opposite faces add up to n+1 (on a d10, whose
## faces run 0-9, to 9). A d4 has no opposite faces: its numbers sit by the
## corners, and the result is the number at the top corner.
##
## Kinds: d4, d6, d8, d10, d12, d20, and d100 - the "tens" d10 whose faces read
## 00, 10 ... 90. A d100 roll is a d100 die plus a d10 (see DiceRoll).
##
## All methods are static; shapes are built once and cached.

const KINDS: Array[String] = ["d4", "d6", "d8", "d10", "d100", "d12", "d20"]

## How far the farthest corner is from the centre, in cm: roughly the size of
## real dice, a little over one 2.5 cm grid cell across.
const CIRCUMRADIUS_CM := {
	"d4": 1.75, "d6": 1.6, "d8": 1.45, "d10": 1.4, "d100": 1.4, "d12": 1.5, "d20": 1.5,
}

const _EPS := 1e-4
static var _cache := {}

## {
##   vertices: PackedVector3Array  - corners, farthest one at distance 1
##   faces: Array[PackedInt32Array] - corner indices, counter-clockwise seen from outside
##   normals: PackedVector3Array   - outward unit normal of each face
##   values: PackedInt32Array      - number of each face (d4: of each corner)
##   by_vertex: bool               - true for the d4
## }
static func shape(kind: String) -> Dictionary:
	if not _cache.has(kind):
		_cache[kind] = _build(kind)
	return _cache[kind]

static func face_count(kind: String) -> int:
	return 4 if kind == "d4" else (shape(kind)["faces"] as Array).size()

## The text printed for a number on this kind of die.
static func label(kind: String, value: int) -> String:
	if kind == "d100":
		return "00" if value == 0 else str(value * 10)
	return str(value)

## 6 and 9 read the same upside down: real dice underline them.
static func underlined(kind: String, value: int) -> bool:
	var text := label(kind, value)
	return text == "6" or text == "9"

## The number the die shows when its orientation is `basis`.
static func read(kind: String, basis: Basis) -> int:
	var s := shape(kind)
	if s["by_vertex"]:
		return (s["values"] as PackedInt32Array)[_top_vertex(s, basis)]
	return (s["values"] as PackedInt32Array)[_top_face(s, basis)]

## How far the die is from lying flat, in radians: zero on a table, more when
## it leans against a wall or a miniature.
static func tilt(kind: String, basis: Basis) -> float:
	var s := shape(kind)
	var best := -1.0
	for n in (s["normals"] as PackedVector3Array):
		# The d4 lies on a face and reads by the corner above it.
		var dot := -(basis * n).y if s["by_vertex"] else (basis * n).y
		best = maxf(best, dot)
	return acos(clampf(best, -1.0, 1.0))

## An orientation that puts `value` on top: the face (or, on a d4, the corner)
## carrying it turned straight up. Used by tests, and handy to show a die at rest.
static func basis_showing(kind: String, value: int) -> Basis:
	var s := shape(kind)
	var index := (s["values"] as PackedInt32Array).find(value)
	if index < 0:
		return Basis.IDENTITY
	var up: Vector3
	if s["by_vertex"]:
		up = (s["vertices"] as PackedVector3Array)[index].normalized()
	else:
		up = (s["normals"] as PackedVector3Array)[index]
	if up.dot(Vector3.UP) < -0.9999:
		# Upside down: the shortest arc is not defined, any half turn will do.
		return Basis(Vector3.RIGHT, PI)
	return Basis(Quaternion(up, Vector3.UP))

static func _top_face(s: Dictionary, basis: Basis) -> int:
	var normals: PackedVector3Array = s["normals"]
	var best := 0
	for i in normals.size():
		if (basis * normals[i]).y > (basis * normals[best]).y:
			best = i
	return best

static func _top_vertex(s: Dictionary, basis: Basis) -> int:
	var vertices: PackedVector3Array = s["vertices"]
	var best := 0
	for i in vertices.size():
		if (basis * vertices[i]).y > (basis * vertices[best]).y:
			best = i
	return best

# --- Construction -------------------------------------------------------------

static func _corners(kind: String) -> PackedVector3Array:
	var phi := (1.0 + sqrt(5.0)) / 2.0
	var out := PackedVector3Array()
	match kind:
		"d4":
			out = PackedVector3Array([Vector3(1, 1, 1), Vector3(1, -1, -1), Vector3(-1, 1, -1), Vector3(-1, -1, 1)])
		"d6":
			for x in [-1, 1]:
				for y in [-1, 1]:
					for z in [-1, 1]:
						out.append(Vector3(x, y, z))
		"d8":
			for axis in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
				out.append(axis)
				out.append(-axis)
		"d10", "d100":
			# Pentagonal trapezohedron around the y axis: two apexes and a zigzag
			# ring of ten corners. For the kites to be flat the apex height is
			# tied to the zigzag: h = a (1 + cos 36°) / (1 - cos 36°).
			var a := 0.1
			var c36 := cos(deg_to_rad(36.0))
			var h := a * (1.0 + c36) / (1.0 - c36)
			out.append(Vector3(0, h, 0))
			out.append(Vector3(0, -h, 0))
			for i in 10:
				var angle := deg_to_rad(36.0 * i)
				out.append(Vector3(cos(angle), a if i % 2 == 0 else -a, sin(angle)))
		"d12":
			for x in [-1, 1]:
				for y in [-1, 1]:
					for z in [-1, 1]:
						out.append(Vector3(x, y, z))
			for s1 in [-1, 1]:
				for s2 in [-1, 1]:
					out.append(Vector3(0, s1 / phi, s2 * phi))
					out.append(Vector3(s1 / phi, s2 * phi, 0))
					out.append(Vector3(s1 * phi, 0, s2 / phi))
		"d20":
			for s1 in [-1, 1]:
				for s2 in [-1, 1]:
					out.append(Vector3(0, s1, s2 * phi))
					out.append(Vector3(s1, s2 * phi, 0))
					out.append(Vector3(s1 * phi, 0, s2))
	var radius := 0.0
	for v in out:
		radius = maxf(radius, v.length())
	for i in out.size():
		out[i] /= radius
	return out

static func _build(kind: String) -> Dictionary:
	var vertices := _corners(kind)
	var faces: Array[PackedInt32Array] = []
	var normals := PackedVector3Array()
	var n := vertices.size()
	for i in n:
		for j in range(i + 1, n):
			for k in range(j + 1, n):
				var normal := (vertices[j] - vertices[i]).cross(vertices[k] - vertices[i])
				if normal.length() < _EPS:
					continue
				normal = normal.normalized()
				var d := normal.dot(vertices[i])
				if d < 0.0:
					normal = -normal
					d = -d
				var on_plane := PackedInt32Array()
				var supporting := true
				for m in n:
					var side := normal.dot(vertices[m]) - d
					if side > _EPS:
						supporting = false
						break
					if side > -_EPS:
						on_plane.append(m)
				if not supporting or _has_normal(normals, normal):
					continue
				faces.append(_ordered(vertices, on_plane, normal))
				normals.append(normal)
	# A fixed order, so numbering does not depend on how the loops met the faces:
	# top to bottom, then around.
	var order := range(faces.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		if absf(normals[a].y - normals[b].y) > _EPS:
			return normals[a].y > normals[b].y
		return atan2(normals[a].z, normals[a].x) < atan2(normals[b].z, normals[b].x))
	var sorted_faces: Array[PackedInt32Array] = []
	var sorted_normals := PackedVector3Array()
	for index in order:
		sorted_faces.append(faces[index])
		sorted_normals.append(normals[index])
	var by_vertex := kind == "d4"
	return {
		"vertices": vertices,
		"faces": sorted_faces,
		"normals": sorted_normals,
		"values": _vertex_values(vertices) if by_vertex else _face_values(kind, sorted_normals),
		"by_vertex": by_vertex,
	}

static func _has_normal(normals: PackedVector3Array, normal: Vector3) -> bool:
	for existing in normals:
		if existing.dot(normal) > 1.0 - _EPS:
			return true
	return false

## Corners of a face, counter-clockwise when seen from outside.
static func _ordered(vertices: PackedVector3Array, indices: PackedInt32Array, normal: Vector3) -> PackedInt32Array:
	var centre := Vector3.ZERO
	for i in indices:
		centre += vertices[i]
	centre /= indices.size()
	var u := (vertices[indices[0]] - centre).normalized()
	var w := normal.cross(u)
	var list := Array(indices)
	list.sort_custom(func(a: int, b: int) -> bool:
		var pa := vertices[a] - centre
		var pb := vertices[b] - centre
		return atan2(pa.dot(w), pa.dot(u)) < atan2(pb.dot(w), pb.dot(u)))
	return PackedInt32Array(list)

## Opposite faces add up to n+1 (d10 and d100: faces 0-9, adding up to 9).
static func _face_values(kind: String, normals: PackedVector3Array) -> PackedInt32Array:
	var count := normals.size()
	var zero_based := kind == "d10" or kind == "d100"
	var values := PackedInt32Array()
	values.resize(count)
	values.fill(-1)
	var next := 0
	for i in count:
		if values[i] >= 0:
			continue
		var opposite := -1
		for j in count:
			if normals[i].dot(normals[j]) < -1.0 + _EPS:
				opposite = j
		var low := next if zero_based else next + 1
		values[i] = low
		values[opposite] = (count - 1 - next) if zero_based else (count - next)
		next += 1
	return values

static func _vertex_values(vertices: PackedVector3Array) -> PackedInt32Array:
	var values := PackedInt32Array()
	for i in vertices.size():
		values.append(i + 1)
	return values

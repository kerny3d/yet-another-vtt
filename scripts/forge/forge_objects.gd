class_name ForgeObjects
extends RefCounted
## Objects (feature 058): wells, stalls, carts... carved by hand-written
## primitives into a height field, baked offline by tools/style/bake_objects.gd.
##
## Unlike the trees, whose light is painted in, an object is kept as colour plus
## relief - the slope and the height of every pixel - and lit when it is drawn.
## So it can be turned any way and the sun stays where it is.

const LOOK := preload("res://scenes/forge/forge_object.gdshader")
const SHADE := preload("res://scenes/forge/forge_object_shadow.gdshader")
## The height, in cells, that the relief's blue channel reaches at full.
const TOP := 2.0
## Carved at twice the size it is kept at, for clean edges.
const _FINE := 2

const _WOOD := Color(0.5, 0.37, 0.24)
const _DARK_WOOD := Color(0.36, 0.26, 0.17)
const _STONE := Color(0.58, 0.56, 0.51)
const _IRON := Color(0.2, 0.2, 0.21)
const _WATER := Color(0.13, 0.25, 0.29)

# --- Drawing -------------------------------------------------------------------

## [colour, relief] of one version of an object.
static func files(key: String, variant: int) -> Array[String]:
	var base := "%s%s_%d" % [ForgeStyle.PROPS_DIR, key, variant]
	return [base + ".png", base + "_relief.png"]

static func variant_of(key: String, seed: int) -> int:
	return 1 + posmod(seed, int(ForgePalette.objects().get(key, {}).get("variants", 1)))

static func swatch(key: String) -> Texture2D:
	return load(files(key, 1)[0])

## Put one object down: its shadow in the group all standing things share.
static func build(key: String, at: Vector2, angle: int, seed: int, layer: Node2D,
		shadows: Node, style: ForgeStyle, render_scale: float, noise: Texture2D) -> void:
	var pictures := files(key, variant_of(key, seed))
	if not ResourceLoader.exists(pictures[0]) or not ResourceLoader.exists(pictures[1]):
		return
	var colour: Texture2D = load(pictures[0])
	var relief: Texture2D = load(pictures[1])
	var size := colour.get_size()
	var turn := deg_to_rad(angle)
	var cell := ForgeBuilding.CELL * render_scale
	# How far a shadow reaches for each pixel of height, in the object's frame.
	var throw := style.shadow_offset(1.0).rotated(-turn)
	var sun := style.light_direction()
	var local := Vector2(sun.x, sun.y).rotated(-turn)
	var room := size + Vector2.ONE * throw.length() * float(ForgePalette.objects().get(key, {}).get("height", 1.0)) * cell * 2.0
	for shade in [true, false]:
		var node := ForgeRoofs.quad(room if shade else size)
		var mat := ShaderMaterial.new()
		mat.shader = SHADE if shade else LOOK
		mat.set_shader_parameter("colour_tex", colour)
		mat.set_shader_parameter("relief_tex", relief)
		mat.set_shader_parameter("size_px", size)
		mat.set_shader_parameter("quad_px", room if shade else size)
		mat.set_shader_parameter("top_px", TOP * cell)
		mat.set_shader_parameter("throw", throw)
		if not shade:
			mat.set_shader_parameter("noise_tex", noise)
			mat.set_shader_parameter("sun", Vector3(local.x, local.y, sun.z))
			mat.set_shader_parameter("seed", float(seed % 997))
			mat.set_shader_parameter("cloth", _cloth(seed))
			mat.set_shader_parameter("snow", float(style.roof_weather["snow"]))
			mat.set_shader_parameter("tint", style.roof_weather["tint"])
			node.name = "Object_%s" % key
		node.material = mat
		node.position = at
		node.rotation = turn
		node.scale = Vector2.ONE / render_scale
		if shade:
			shadows.add_child(node)
		else:
			layer.add_child(node, true)

static func _cloth(seed: int) -> Color:
	var colours := [Color(0.62, 0.17, 0.13), Color(0.17, 0.32, 0.5), Color(0.24, 0.42, 0.2),
		Color(0.72, 0.49, 0.14), Color(0.42, 0.2, 0.42)]
	return colours[posmod(seed / 7, colours.size())]

# --- Carving -------------------------------------------------------------------

var _w := 0
var _h := 0
var _unit := 0.0
var _height := PackedFloat32Array()
var _colour := PackedColorArray()
var _is_cloth := PackedByteArray()
var _grain := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()

## Carve an object at `cell` pixels per cell. Returns [colour, relief]: relief is
## the slope in red and green (0.5 is flat), the height in blue, and an alpha of
## one half where there is cloth, whose colour is chosen when it is drawn.
static func bake(key: String, seed: int, cell: int) -> Array[Image]:
	var o := ForgeObjects.new()
	var extent: Vector2 = ForgePalette.objects().get(key, ForgePalette.lights().get(key, {}))["size"]
	extent += Vector2(0.12, 0.12)
	o._unit = cell * _FINE
	o._w = int(ceil(extent.x * cell)) * _FINE
	o._h = int(ceil(extent.y * cell)) * _FINE
	var n := o._w * o._h
	o._height.resize(n)
	o._colour.resize(n)
	o._is_cloth.resize(n)
	o._grain.frequency = 1.0
	o._grain.seed = seed
	o._rng.seed = hash(key) + seed
	o.call("_carve_" + key, seed)
	return o._pictures()

## Run `shape` over a turned rectangle: it gets the point in the rectangle's own
## frame, in cells, and answers the height there (0 or less: nothing). `paint`
## gives the colour. The highest thing wins.
func _put(centre: Vector2, half: Vector2, angle: float, shape: Callable, paint: Callable, cloth := false) -> void:
	var middle := Vector2(_w, _h) * 0.5 / _unit
	var c := absf(cos(angle))
	var s := absf(sin(angle))
	var reach := Vector2(half.x * c + half.y * s, half.x * s + half.y * c)
	var from := ((centre + middle - reach) * _unit).floor()
	var to := ((centre + middle + reach) * _unit).ceil()
	for y in range(maxi(int(from.y), 0), mini(int(to.y), _h)):
		for x in range(maxi(int(from.x), 0), mini(int(to.x), _w)):
			var q := (Vector2(x + 0.5, y + 0.5) / _unit - middle - centre).rotated(-angle)
			if absf(q.x) > half.x or absf(q.y) > half.y:
				continue
			var h: float = shape.call(q)
			var i := y * _w + x
			if h > _height[i]:
				_height[i] = h
				_colour[i] = paint.call(q)
				_is_cloth[i] = 1 if cloth else 0

func _hash1(v: float) -> float:
	return fposmod(sin(v * 127.1 + _grain.seed * 3.7) * 43758.5453, 1.0)

## Wood running along x.
func _wood(base: Color, tone := 1.0) -> Callable:
	var shift := _rng.randf() * 50.0
	return func(q: Vector2) -> Color:
		var g := _grain.get_noise_2d(q.x * 5.0 + shift, q.y * 55.0 + shift)
		return base * tone * (1.0 + g * 0.35)

## Boards along x, `wide` across, dark between them.
func _boards(base: Color, wide: float) -> Callable:
	var shift := _rng.randf() * 50.0
	return func(q: Vector2) -> Color:
		var row := floorf(q.y / wide + 0.001)
		var g := _grain.get_noise_2d(q.x * 5.0 + row * 9.0 + shift, q.y * 55.0)
		var gap := absf(fposmod(q.y / wide + 0.001, 1.0) - 0.5) * 2.0
		return base * (0.82 + _hash1(row + shift) * 0.36) * (1.0 + g * 0.35) * lerpf(1.0, 0.35, smoothstep(0.82, 0.97, gap))

func _stone(base := _STONE, tone := 1.0) -> Callable:
	return func(q: Vector2) -> Color:
		return base * tone * (0.97 + _grain.get_noise_2d(q.x * 30.0, q.y * 30.0) * 0.2 + _grain.get_noise_2d(q.x * 6.0, q.y * 6.0) * 0.15)

func _flat(colour: Color) -> Callable:
	return func(_q: Vector2) -> Color: return colour

## A box with slightly worn edges.
func _box(centre: Vector2, size: Vector2, angle: float, top: float, paint: Callable, worn := 0.02) -> void:
	var half := size * 0.5
	_put(centre, half, angle, func(q: Vector2) -> float:
		var inside := minf(half.x - absf(q.x), half.y - absf(q.y))
		return top - worn * (1.0 - smoothstep(0.0, worn, inside)), paint)

## A round post, barrel body or basin block seen from above.
func _drum(centre: Vector2, r: float, top: float, paint: Callable, worn := 0.02) -> void:
	_put(centre, Vector2(r, r), 0.0, func(q: Vector2) -> float:
		var inside := r - q.length()
		return top - worn * (1.0 - smoothstep(0.0, worn, inside)) if inside > 0.0 else -1.0, paint)

func _ring(centre: Vector2, inner: float, outer: float, top: float, paint: Callable, worn := 0.03) -> void:
	_put(centre, Vector2(outer, outer), 0.0, func(q: Vector2) -> float:
		var d := q.length()
		var inside := minf(outer - d, d - inner)
		return top - worn * (1.0 - smoothstep(0.0, worn, inside)) if inside > 0.0 else -1.0, paint)

## Stones laid round a ring, dark in the joints.
func _ring_stones(count: int, base: Color, tone := 1.0) -> Callable:
	var plain := _stone(base, tone)
	return func(q: Vector2) -> Color:
		var t := (q.angle() / TAU + 0.5) * count
		var gap := absf(fposmod(t, 1.0) - 0.5) * 2.0 * q.length() * TAU / count
		var edge := q.length() * TAU / count
		return (plain.call(q) as Color) * (0.82 + _hash1(floorf(t) + 40.0) * 0.3) * lerpf(1.0, 0.45, smoothstep(edge - 0.035, edge - 0.008, gap))

## A log lying from a to b, its axis at height `z`.
func _log(a: Vector2, b: Vector2, r: float, z: float, paint: Callable) -> void:
	_put((a + b) * 0.5, Vector2(a.distance_to(b) * 0.5, r), (b - a).angle(), func(q: Vector2) -> float:
		return z + sqrt(maxf(r * r - q.y * q.y, 0.0)), paint)

func _dome(centre: Vector2, half: Vector2, angle: float, base: float, rise: float, paint: Callable, cloth := false) -> void:
	_put(centre, half, angle, func(q: Vector2) -> float:
		var d := (q / half).length()
		return base + rise * sqrt(1.0 - d * d) if d < 1.0 else -1.0, paint, cloth)

func _water(r: float, top: float) -> void:
	_put(Vector2.ZERO, Vector2(r, r), 0.0, func(q: Vector2) -> float:
		return top + sin(q.length() * 45.0) * 0.004 if q.length() < r else -1.0,
		_pool)

## Still water: dark, with a slow sheen.
func _pool(q: Vector2) -> Color:
	return _WATER.lerp(Color(0.24, 0.4, 0.43), 0.45 + _grain.get_noise_2d(q.x * 2.2, q.y * 3.0) * 0.55)

# --- The objects ---------------------------------------------------------------

func _carve_well(_seed: int) -> void:
	_water(0.3, 0.05)
	_ring(Vector2.ZERO, 0.29, 0.46, 0.55, _ring_stones(13, _STONE), 0.04)
	for side in [-1.0, 1.0]:
		_box(Vector2(0.46 * side, 0.0), Vector2(0.11, 0.13), 0.0, 1.15, _wood(_DARK_WOOD, 1.2))
	_log(Vector2(-0.54, 0.0), Vector2(0.54, 0.0), 0.045, 1.15, _wood(_WOOD))
	for i in 5:
		_log(Vector2(-0.07 + i * 0.035, -0.06), Vector2(-0.06 + i * 0.035, 0.06), 0.02, 1.19, _flat(Color(0.66, 0.56, 0.38)))
	_drum(Vector2(0.27, 0.29), 0.1, 0.72, _wood(_WOOD, 0.8))
	_ring(Vector2(0.27, 0.29), 0.08, 0.105, 0.74, _flat(_IRON), 0.01)

func _carve_fountain(_seed: int) -> void:
	_ring(Vector2.ZERO, 0.0, 1.42, 0.08, _ring_stones(26, _STONE, 0.85))
	_water(1.12, 0.22)
	_ring(Vector2.ZERO, 1.08, 1.29, 0.4, _ring_stones(20, _STONE), 0.05)
	_drum(Vector2.ZERO, 0.3, 0.6, _stone())
	_put(Vector2.ZERO, Vector2(0.5, 0.5), 0.0, func(q: Vector2) -> float:
		return 0.78 + sin(q.length() * 60.0) * 0.004 if q.length() < 0.5 else -1.0, _flat(_WATER.lightened(0.12)))
	_ring(Vector2.ZERO, 0.42, 0.53, 0.86, _ring_stones(12, _STONE, 1.05), 0.04)
	_dome(Vector2.ZERO, Vector2(0.17, 0.17), 0.0, 0.86, 0.35, _stone(_STONE, 1.12))
	_drum(Vector2.ZERO, 0.055, 1.3, _flat(Color(0.7, 0.8, 0.82)))
	# Where the bowl spills over: foam and rings on the water below.
	for i in 8:
		var at := Vector2.from_angle(TAU * i / 8.0 + 0.3) * 0.66
		_put(at, Vector2(0.17, 0.17), 0.0, func(q: Vector2) -> float:
			var d := q.length()
			return 0.226 + cos(d * 75.0) * 0.006 if d < 0.17 else -1.0,
			func(q: Vector2) -> Color:
				var foam := smoothstep(0.09, 0.0, q.length() + _grain.get_noise_2d(q.x * 40.0 + at.x * 9.0, q.y * 40.0) * 0.03)
				return _pool(q + at).lerp(Color(0.74, 0.83, 0.85), foam * 0.85))

func _carve_stall(seed: int) -> void:
	# The counter with the goods, in front of the awning.
	_box(Vector2(0.0, 0.42), Vector2(1.9, 0.5), 0.0, 0.5, _boards(_WOOD, 0.13))
	var goods := [Color(0.62, 0.14, 0.1), Color(0.42, 0.52, 0.15), Color(0.75, 0.5, 0.15), Color(0.68, 0.55, 0.36)]
	for tray in 4:
		var at := Vector2(-0.69 + tray * 0.46, 0.5)
		_box(at, Vector2(0.4, 0.27), 0.0, 0.56, _wood(_DARK_WOOD))
		var colour: Color = goods[(tray + seed) % goods.size()]
		for i in 14:
			_dome(at + Vector2(_rng.randf_range(-0.15, 0.15), _rng.randf_range(-0.08, 0.09)), Vector2(0.045, 0.045),
				0.0, 0.57 + i * 0.002, 0.045, _flat(colour * _rng.randf_range(0.8, 1.2)))
	# The awning: a cloth sagging between its poles, striped.
	var sag := func(q: Vector2) -> float:
		var folds := absf(sin((q.x + 1.0) * PI * 2.0))
		if q.y > 0.44 + 0.045 * absf(sin((q.x + 1.0) * PI * 4.0)):
			return -1.0
		return 1.4 - (q.y + 0.5) * 0.28 - folds * 0.018 - 0.05 * (1.0 - absf(q.x))
	var weave := func(q: Vector2) -> Color:
		return Color(0.86, 0.81, 0.7) * (0.96 + _grain.get_noise_2d(q.x * 12.0, q.y * 60.0) * 0.12)
	for i in 8:
		var stripe := i
		_put(Vector2(0.0, -0.16), Vector2(1.0, 0.5), 0.0, func(q: Vector2) -> float:
			return sag.call(q) if clampi(int(floor((q.x + 1.0) * 4.0)), 0, 7) == stripe else -1.0, weave, i % 2 == 0)

func _carve_cart(seed: int) -> void:
	for side in [-1.0, 1.0]:
		_log(Vector2(0.4, 0.2 * side), Vector2(1.22, 0.24 * side), 0.03, 0.36, _wood(_WOOD, 0.95))
		_box(Vector2(-0.3, 0.44 * side), Vector2(0.62, 0.075), 0.0, 0.5, _wood(_DARK_WOOD))
		_box(Vector2(-0.3, 0.44 * side), Vector2(0.62, 0.025), 0.0, 0.515, _flat(_IRON * 1.4))
		_log(Vector2(-0.3, 0.38 * side), Vector2(-0.3, 0.52 * side), 0.05, 0.33, _wood(_WOOD, 0.8))
	_box(Vector2(-0.35, 0.0), Vector2(1.55, 0.72), 0.0, 0.42, _boards(_WOOD, 0.12))
	for side in [-1.0, 1.0]:
		_box(Vector2(-0.35, 0.34 * side), Vector2(1.55, 0.055), 0.0, 0.64, _wood(_WOOD, 1.15))
		_box(Vector2(-0.35 + 0.75 * side, 0.0), Vector2(0.055, 0.72), 0.0, 0.62, _wood(_WOOD, 1.05))
	if seed % 2 == 0:
		# A load of hay.
		_dome(Vector2(-0.35, 0.0), Vector2(0.74, 0.36), 0.0, 0.5, 0.42, _straw())
	else:
		var sack := Color(0.66, 0.55, 0.38)
		for at in [Vector2(-0.85, -0.1), Vector2(-0.5, 0.12), Vector2(-0.62, -0.14), Vector2(-0.9, 0.17)]:
			_dome(at, Vector2(0.22, 0.15), _rng.randf_range(-0.6, 0.6), 0.45, 0.24, _stone(sack * _rng.randf_range(0.85, 1.1)))

func _straw() -> Callable:
	return func(q: Vector2) -> Color:
		var a := q.angle() * 14.0
		var strand := _grain.get_noise_2d(a + _grain.get_noise_2d(q.x * 9.0, q.y * 9.0) * 6.0, q.length() * 6.0)
		return Color(0.76, 0.6, 0.3) * (0.92 + strand * 0.55)

func _barrel(at: Vector2, r: float, top: float) -> void:
	var angle := _rng.randf() * PI
	_drum(at, r, top - 0.03, _wood(_WOOD, 0.75), 0.05)
	var lid := _boards(_WOOD, 0.075)
	_put(at, Vector2(r, r), angle, func(q: Vector2) -> float:
		return top - 0.05 if q.length() < r * 0.86 else -1.0, lid)
	_put(at, Vector2(r, r), angle, func(q: Vector2) -> float:
		return top - 0.02 if q.length() < r * 0.82 else -1.0, lid)
	_ring(at, r * 0.82, r * 0.93, top, _wood(_WOOD, 1.1), 0.012)
	_ring(at, r * 0.93, r, top - 0.03, _flat(_IRON), 0.015)

func _carve_barrels(seed: int) -> void:
	if seed % 2 == 1:
		_barrel(Vector2(-0.24, -0.2), 0.22, 0.62)
		_barrel(Vector2(0.24, -0.22), 0.21, 0.6)
		_barrel(Vector2(-0.02, 0.22), 0.22, 0.64)
		return
	_barrel(Vector2(-0.26, -0.2), 0.22, 0.62)
	# One on its side, bulging in the middle.
	var body := _boards(_WOOD, 0.07)
	_put(Vector2(0.12, 0.2), Vector2(0.34, 0.24), 0.35, func(q: Vector2) -> float:
		var r := 0.24 - q.x * q.x * 0.45
		return 0.22 + sqrt(r * r - q.y * q.y) if absf(q.y) < r else -1.0,
		func(q: Vector2) -> Color:
			for hoop in [-0.3, -0.13, 0.13, 0.3]:
				if absf(q.x - hoop) < 0.018:
					return _IRON
			return body.call(q))

func _crate(at: Vector2, side: float, angle: float, top: float) -> void:
	_box(at, Vector2(side, side), angle, top - 0.025, _boards(_WOOD, side / 5.0))
	var t := side * 0.13
	var o := (side - t) * 0.5
	for k in 4:
		var way := angle + PI * 0.5 * k
		_box(at + Vector2(0.0, -o).rotated(way), Vector2(side, t), way, top, _wood(_WOOD, 1.12), 0.01)
	_box(at, Vector2(side * 1.15, t), angle + PI * 0.25, top - 0.008, _wood(_WOOD, 1.05), 0.008)

func _carve_crates(seed: int) -> void:
	if seed % 2 == 1:
		_crate(Vector2(-0.24, -0.2), 0.46, 0.05, 0.46)
		_crate(Vector2(0.27, -0.16), 0.42, -0.12, 0.42)
		_crate(Vector2(-0.05, 0.27), 0.38, 0.3, 0.38)
	else:
		_crate(Vector2(-0.2, 0.1), 0.52, -0.06, 0.5)
		_crate(Vector2(0.31, -0.18), 0.4, 0.2, 0.4)
		_crate(Vector2(-0.22, 0.07), 0.34, 0.35, 0.84)

func _carve_haystack(_seed: int) -> void:
	for i in 26:
		var way := Vector2.from_angle(_rng.randf() * TAU)
		_log(way * 0.5, way * _rng.randf_range(0.6, 0.7) + way.orthogonal() * _rng.randf_range(-0.1, 0.1), 0.012, 0.02,
			_flat(Color(0.74, 0.6, 0.32) * _rng.randf_range(0.8, 1.1)))
	var straw := _straw()
	_put(Vector2.ZERO, Vector2(0.62, 0.62), 0.0, func(q: Vector2) -> float:
		var edge := 0.57 + _grain.get_noise_2d(q.angle() * 5.0, 3.0) * 0.06
		var d := q.length() / edge
		return 0.95 * pow(1.0 - d * d, 0.6) + _grain.get_noise_2d(q.x * 28.0, q.y * 28.0) * 0.02 if d < 1.0 else -1.0, straw)
	_drum(Vector2.ZERO, 0.03, 1.15, _wood(_DARK_WOOD))

func _carve_woodpile(_seed: int) -> void:
	for layer in 3:
		var count := 9 - layer
		for i in count:
			var x := (i - (count - 1) * 0.5) * 0.15 + _rng.randf_range(-0.01, 0.01)
			var r := _rng.randf_range(0.062, 0.078)
			var slip := _rng.randf_range(-0.035, 0.035)
			_log(Vector2(x, -0.29 + slip), Vector2(x, 0.29 + slip), r, 0.07 + layer * 0.12,
				_wood(Color(0.42, 0.33, 0.24) * _rng.randf_range(0.8, 1.25)))
			for end in [-1.0, 1.0]:
				_log(Vector2(x, (0.27 * end) + slip), Vector2(x, (0.295 * end) + slip), r, 0.071 + layer * 0.12,
					_flat(Color(0.74, 0.6, 0.4)))

func _carve_statue(_seed: int) -> void:
	_box(Vector2.ZERO, Vector2(0.94, 0.94), 0.0, 0.16, _stone(_STONE, 0.9), 0.04)
	_box(Vector2.ZERO, Vector2(0.68, 0.68), 0.0, 0.5, _stone(), 0.05)
	var marble := _stone(Color(0.68, 0.68, 0.64))
	# A cloaked figure leaning on a sword.
	_dome(Vector2(0.0, -0.05), Vector2(0.27, 0.23), 0.0, 0.7, 0.45, marble)
	_dome(Vector2(0.0, 0.0), Vector2(0.28, 0.13), 0.0, 0.95, 0.27, marble)
	for side in [-1.0, 1.0]:
		_log(Vector2(0.21 * side, 0.02), Vector2(0.03 * side, 0.2), 0.055, 1.02, marble)
	_dome(Vector2(0.0, 0.03), Vector2(0.095, 0.11), 0.0, 1.27, 0.16, marble)
	_log(Vector2(-0.1, 0.22), Vector2(0.1, 0.22), 0.022, 1.06, marble)
	_dome(Vector2(0.0, 0.22), Vector2(0.035, 0.035), 0.0, 1.12, 0.05, marble)

func _carve_signpost(_seed: int) -> void:
	_dome(Vector2.ZERO, Vector2(0.17, 0.15), 0.3, 0.0, 0.08, _stone(_STONE, 0.8))
	for arm in [[0.25, 0.95], [2.75, 1.12]]:
		var angle: float = arm[0]
		var top: float = arm[1]
		_put(Vector2.from_angle(angle) * 0.27, Vector2(0.33, 0.075), angle, func(q: Vector2) -> float:
			# An arrow's point at the far end.
			return top if q.x < 0.23 or absf(q.y) < (0.33 - q.x) * 0.75 else -1.0, _wood(_WOOD, 1.1))
	_drum(Vector2.ZERO, 0.055, 1.25, _wood(_DARK_WOOD, 1.1), 0.03)

func _carve_trough(_seed: int) -> void:
	_box(Vector2.ZERO, Vector2(1.3, 0.5), 0.0, 0.22, _pool)
	for side in [-1.0, 1.0]:
		_box(Vector2(0.0, 0.215 * side), Vector2(1.3, 0.075), 0.0, 0.36, _wood(_WOOD, 1.05))
		_box(Vector2(0.61 * side, 0.0), Vector2(0.5, 0.085), PI * 0.5, 0.37, _wood(_WOOD, 0.9))

func _carve_lamp(_seed: int) -> void:
	_box(Vector2.ZERO, Vector2(0.24, 0.24), 0.0, 0.1, _stone(_STONE, 0.85), 0.03)
	_log(Vector2(-0.17, 0.0), Vector2(0.17, 0.0), 0.014, 1.2, _flat(_IRON))
	_box(Vector2.ZERO, Vector2(0.2, 0.2), 0.0, 1.35, _flat(Color(0.9, 0.7, 0.36)))
	for k in 4:
		var way := PI * 0.5 * k
		_box(Vector2(0.0, -0.095).rotated(way), Vector2(0.21, 0.025), way, 1.4, _flat(_IRON * 1.2), 0.008)
		_log(Vector2(0.095, 0.095).rotated(way), Vector2.ZERO, 0.011, 1.42, _flat(_IRON * 1.2))
	_drum(Vector2.ZERO, 0.03, 1.5, _flat(_IRON * 1.5))

# --- Pictures ------------------------------------------------------------------

func _pictures() -> Array[Image]:
	var w := _w / _FINE
	var h := _h / _FINE
	var colour := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var relief := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var cover := 0.0
			var col := Color(0.0, 0.0, 0.0)
			var slope := Vector2.ZERO
			var tall := 0.0
			var cloth := 0
			for k in _FINE * _FINE:
				var px := x * _FINE + k % _FINE
				var py := y * _FINE + k / _FINE
				var i := py * _w + px
				var here := _height[i]
				if here <= 0.0:
					continue
				cover += 1.0
				col += _colour[i]
				tall += here
				cloth += _is_cloth[i]
				slope += Vector2(_across(px, py, here, 1, 0), _across(px, py, here, 0, 1))
			if cover == 0.0:
				relief.set_pixel(x, y, Color(0.5, 0.5, 0.0, 1.0))
				continue
			col /= cover
			slope /= cover
			var normal := Vector3(-slope.x, -slope.y, 1.0).normalized()
			colour.set_pixel(x, y, Color(col.r, col.g, col.b, cover / (_FINE * _FINE)))
			relief.set_pixel(x, y, Color(0.5 + normal.x * 0.5, 0.5 + normal.y * 0.5,
				tall / cover / TOP, 0.5 if cloth * 2 > cover else 1.0))
	return [colour, relief]

## How steep it is here along one axis. A drop to something much lower is an
## edge, not a slope: it catches a little light, no more.
func _across(x: int, y: int, here: float, dx: int, dy: int) -> float:
	var before := _at(x - dx, y - dy, here)
	var after := _at(x + dx, y + dy, here)
	return clampf((after - before) * 0.5 * _unit, -2.2, 2.2)

func _at(x: int, y: int, otherwise: float) -> float:
	if x < 0 or y < 0 or x >= _w or y >= _h:
		return otherwise
	var h := _height[y * _w + x]
	return h if h > 0.0 and absf(h - otherwise) < 0.09 else otherwise + clampf(h - otherwise, -0.012, 0.012)

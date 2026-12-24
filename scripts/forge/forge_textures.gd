class_name ForgeTextures
extends RefCounted
## Terrain textures made rather than photographed (feature 030): snow and
## cracked earth, which the CC0 photo set does not have.
##
## Each is a tileable albedo plus an OpenGL normal map (green up the image, as
## the photos' are), so the terrain shader treats them exactly like a photo.
## Baked offline by tools/style/bake_terrain.gd; deterministic.

## Snow: soft drifts, a fine crust, a cold blue in the hollows.
## Returns [albedo, normal].
static func bake_snow(size: int) -> Array[Image]:
	var drifts := _noise(size, 11, 3.0, 4)
	var crust := _noise(size, 12, 24.0, 2)
	var sparkle := _noise(size, 13, 90.0, 1)
	var height := PackedFloat32Array()
	height.resize(size * size)
	for i in height.size():
		height[i] = drifts[i] * 18.0 + crust[i] * 2.5
	var albedo := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var i := y * size + x
			# Hollows a little bluer and darker, crests the whitest.
			var low := 1.0 - drifts[i]
			var col := Color(0.95, 0.96, 0.98).lerp(Color(0.84, 0.88, 0.94), low * 0.45)
			col = col * (0.97 + sparkle[i] * 0.06)
			albedo.set_pixel(x, y, col)
	return [albedo, _normal_map(height, size, 1.0)]

## Cracked earth: dry clay plates, each a little domed and curled at its edge,
## dark cracks between them, dust in the low places. Returns [albedo, normal].
static func bake_cracked(size: int) -> Array[Image]:
	var cells := 7
	var dust := _noise(size, 21, 4.0, 3)
	var grain := _noise(size, 22, 60.0, 2)
	var warp_x := _noise(size, 23, 10.0, 2)
	var warp_y := _noise(size, 24, 10.0, 2)
	var width := _noise(size, 25, 14.0, 1)
	var minor := _noise(size, 26, 5.0, 1)
	var height := PackedFloat32Array()
	height.resize(size * size)
	var albedo := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var i := y * size + x
			# The pattern is pushed about by noise, so cracks wander instead of
			# running straight from corner to corner.
			var q := Vector2(x, y) / size
			var warp := Vector2(warp_x[i] - 0.5, warp_y[i] - 0.5) * 0.06
			var big := _worley_tiled((q + warp) * cells, cells, 5)
			var small := _worley_tiled((q + warp * 1.6) * cells * 2, cells * 2, 6)
			var wide := lerpf(0.025, 0.07, width[i])
			var crack := 1.0 - smoothstep(0.0, wide, big.y - big.x)
			# Finer cracks split some plates, not all of them.
			var split := (1.0 - smoothstep(0.0, wide * 0.45, small.y - small.x)) * smoothstep(0.45, 0.65, minor[i])
			crack = maxf(crack, split * 0.8)
			var plate := smoothstep(0.0, 0.3, big.y - big.x)
			height[i] = plate * 5.0 + grain[i] * 1.4 - crack * 6.0
			var tone := 0.94 + big.z * 0.12
			var clay := Color(0.66, 0.55, 0.42) * tone
			clay = clay.lerp(Color(0.74, 0.66, 0.54), dust[i] * 0.5)
			clay = clay * (0.93 + grain[i] * 0.14)
			albedo.set_pixel(x, y, clay.lerp(Color(0.26, 0.2, 0.15), crack * 0.85))
	return [albedo, _normal_map(height, size, 1.0)]

## Cobbles: rounded stones packed close, no two of one grey, earth and a little
## moss in the joints. Returns [albedo, normal].
static func bake_cobbles(size: int) -> Array[Image]:
	var cells := 17
	var warp_x := _noise(size, 31, 9.0, 2)
	var warp_y := _noise(size, 32, 9.0, 2)
	var grain := _noise(size, 33, 80.0, 2)
	var worn := _noise(size, 34, 3.0, 3)
	var height := PackedFloat32Array()
	height.resize(size * size)
	var albedo := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var i := y * size + x
			var q := Vector2(x, y) / size + Vector2(warp_x[i] - 0.5, warp_y[i] - 0.5) * 0.02
			var stone := _worley_tiled(q * cells, cells, 8)
			var body := smoothstep(0.05, 0.42, stone.y - stone.x)
			height[i] = body * 11.0 + grain[i] * 1.6 + stone.z * 1.5
			var tone := 0.5 + stone.z * 0.2
			var col := Color(tone * 1.02, tone * 0.99, tone * 0.93)
			col = col.lerp(Color(0.52, 0.45, 0.37), smoothstep(0.7, 1.0, fmod(stone.z * 7.0, 1.0)) * 0.5)
			col = col * (0.86 + grain[i] * 0.22) * (0.9 + worn[i] * 0.2)
			var joint := Color(0.27, 0.24, 0.18).lerp(Color(0.25, 0.29, 0.14), smoothstep(0.5, 0.8, worn[i]))
			albedo.set_pixel(x, y, joint.lerp(col, smoothstep(0.03, 0.16, stone.y - stone.x)))
	return [albedo, _normal_map(height, size, 0.75)]

## A ploughed field: furrows along x, clods, a line of sprouts on each ridge.
static func bake_field(size: int) -> Array[Image]:
	return _rows(size, 16, 41, 7.0, func(crest: float, clod: float, fine: float, _patch: float) -> Color:
		var soil := Color(0.27, 0.19, 0.12).lerp(Color(0.5, 0.37, 0.25), crest * 0.7 + clod * 0.3) * (0.8 + fine * 0.4)
		var sprout := smoothstep(0.82, 0.95, crest) * smoothstep(0.52, 0.62, clod)
		return soil.lerp(Color(0.33, 0.44, 0.16), sprout * 0.85))

## Ripe wheat, in rows close enough to nearly hide the ground.
static func bake_wheat(size: int) -> Array[Image]:
	return _rows(size, 26, 51, 5.0, func(crest: float, clod: float, fine: float, patch: float) -> Color:
		var ear := Color(0.62, 0.48, 0.2).lerp(Color(0.88, 0.73, 0.4), fine) * (0.82 + patch * 0.3)
		return Color(0.34, 0.26, 0.12).lerp(ear, smoothstep(0.12, 0.5, crest + (clod - 0.5) * 0.5)))

## Rows along x: `paint` gives the colour from the row's crest (0 in the furrow,
## 1 on the ridge), coarse and fine noise, and a broad patchiness.
static func _rows(size: int, count: int, seed: int, deep: float, paint: Callable) -> Array[Image]:
	var sway := _noise(size, seed, 4.0, 2)
	var clod := _noise(size, seed + 1, 45.0, 2)
	var fine := _noise(size, seed + 2, 150.0, 1)
	var patch := _noise(size, seed + 3, 3.0, 2)
	var height := PackedFloat32Array()
	height.resize(size * size)
	var albedo := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var i := y * size + x
			var row := float(y) / size * count + (sway[i] - 0.5) * 0.28 + (clod[i] - 0.5) * 0.12
			var crest := 0.5 - 0.5 * cos(row * TAU)
			height[i] = crest * deep + clod[i] * deep * 0.5 + fine[i] * 2.5
			albedo.set_pixel(x, y, paint.call(crest, clod[i], fine[i], patch[i]))
	return [albedo, _normal_map(height, size, 1.0)]

# --- Helpers -------------------------------------------------------------------

## Tileable noise in 0..1, `frequency` features per tile.
static func _noise(size: int, seed: int, frequency: float, octaves: int) -> PackedFloat32Array:
	var fnl := FastNoiseLite.new()
	fnl.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fnl.seed = seed
	fnl.frequency = frequency / size
	fnl.fractal_octaves = octaves
	var image := fnl.get_seamless_image(size, size)
	var out := PackedFloat32Array()
	out.resize(size * size)
	for y in size:
		for x in size:
			out[y * size + x] = image.get_pixel(x, y).r
	return out

## An OpenGL normal map of a tileable height field (wrapping at the edges).
static func _normal_map(height: PackedFloat32Array, size: int, strength: float) -> Image:
	var image := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var dx := (height[y * size + (x + 1) % size] - height[y * size + (x - 1 + size) % size]) * 0.5
			var dy := (height[((y + 1) % size) * size + x] - height[((y - 1 + size) % size) * size + x]) * 0.5
			var n := Vector3(-dx * strength, -dy * strength, 1.0).normalized()
			# OpenGL convention: green points up the image, against map y.
			image.set_pixel(x, y, Color(0.5 + 0.5 * n.x, 0.5 - 0.5 * n.y, 0.5 + 0.5 * n.z))
	return image

## Cellular noise that tiles every `cells` cells: x = distance to the nearest
## point, y = to the second, z = the nearest cell's value (0-1).
static func _worley_tiled(q: Vector2, cells: int, seed: int) -> Vector3:
	var ix := floori(q.x)
	var iy := floori(q.y)
	var f1 := 9.0
	var f2 := 9.0
	var value := 0.0
	for oy in range(-1, 2):
		for ox in range(-1, 2):
			var cx := ix + ox
			var cy := iy + oy
			var h := ForgeProps._hash(posmod(cx, cells), posmod(cy, cells), seed)
			var point := Vector2(cx + 0.1 + (h & 0xffff) / 65535.0 * 0.8,
				cy + 0.1 + ((h >> 16) & 0x7fff) / 32767.0 * 0.8)
			var d := q.distance_squared_to(point)
			if d < f1:
				f2 = f1
				f1 = d
				value = ((h >> 8) & 0xff) / 255.0
			elif d < f2:
				f2 = d
	return Vector3(sqrt(f1), sqrt(f2), value)

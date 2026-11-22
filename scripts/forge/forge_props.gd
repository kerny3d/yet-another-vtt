class_name ForgeProps
extends RefCounted
## The props of the Map Forge style (feature 026): trees and boulders seen from
## straight above, made rather than downloaded.
##
## Each prop is a HEIGHT FIELD - a crown is a cluster of domes covered in leaf
## clumps, a boulder a lumpy cracked dome - lit the way a 3D render would light
## it: shading from the slope, shadows the prop casts on itself, darker hollows.
## The light is the style's sun, so a tree's bright side faces the same way as
## every relief of the ground under it. The shadow a prop casts on the ground is
## NOT in the picture: the map draws it, under every prop, so it can fall across
## the ground and the neighbours alike (see ForgeStyle.shadow_offset).
##
## Baking is deterministic - one seed, one tree - and runs offline:
## tools/style/bake_props.gd writes the PNGs the style uses.

## Leaf colours per season (feature 030). "autumn" mixes clumps of two of its
## colours in one crown, the way a turning tree does.
const LEAVES := {
	"summer": [Color(0.2, 0.33, 0.12), Color(0.25, 0.36, 0.13), Color(0.17, 0.3, 0.14),
		Color(0.29, 0.37, 0.15), Color(0.21, 0.33, 0.17), Color(0.24, 0.31, 0.11)],
	# In order from yellow to red: a turning crown mixes neighbours.
	"autumn": [Color(0.66, 0.58, 0.16), Color(0.7, 0.48, 0.1), Color(0.68, 0.36, 0.08),
		Color(0.6, 0.24, 0.07), Color(0.5, 0.15, 0.07)],
	"swamp": [Color(0.16, 0.22, 0.1), Color(0.2, 0.24, 0.1), Color(0.14, 0.2, 0.12),
		Color(0.22, 0.25, 0.12)],
	"dry": [Color(0.36, 0.34, 0.18), Color(0.42, 0.36, 0.2), Color(0.32, 0.3, 0.17)],
	"bush": [Color(0.17, 0.28, 0.11), Color(0.21, 0.3, 0.12), Color(0.19, 0.27, 0.14),
		Color(0.26, 0.31, 0.13)],
}

## A tree in deciduous leaf: a crown of overlapping domes, clumped leaves.
static func bake_tree(seed: int, size: int, light: Vector3, season := "summer") -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var c := Vector2(size, size) * 0.5
	var radius := size * 0.4 * rng.randf_range(0.86, 1.0)
	# Lobes: [centre, radius, base height]. The crown is highest in the middle.
	var lobes: Array = [[c + _jitter(rng, radius * 0.05), radius * 0.6, radius * 0.25]]
	var ring := rng.randi_range(7, 11)
	var phase := rng.randf() * TAU
	for i in ring:
		var angle := phase + TAU * i / ring + rng.randf_range(-0.25, 0.25)
		lobes.append([c + Vector2.from_angle(angle) * radius * rng.randf_range(0.5, 0.62),
			radius * rng.randf_range(0.3, 0.4), radius * 0.05])
	for i in rng.randi_range(3, 5):
		lobes.append([c + _jitter(rng, radius * 0.35), radius * rng.randf_range(0.28, 0.4), radius * 0.3])
	return _crown(seed, size, light, rng, radius, lobes, LEAVES[season], season == "autumn")

## A bush: a low, uneven mound of a few clumps, darker than a tree's crown.
static func bake_bush(seed: int, size: int, light: Vector3, season := "bush", snow := 0.0) -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var c := Vector2(size, size) * 0.5
	var radius := size * 0.4 * rng.randf_range(0.8, 1.0)
	var lobes: Array = []
	for i in rng.randi_range(4, 7):
		var r := radius * rng.randf_range(0.35, 0.55)
		var reach := radius - r
		lobes.append([c + Vector2.from_angle(rng.randf() * TAU) * reach * rng.randf_range(0.2, 1.0),
			r, radius * 0.1])
	return _crown(seed, size, light, rng, radius, lobes, LEAVES[season], season == "autumn", snow)

## Leaves over a cluster of domes: the shared body of trees and bushes.
static func _crown(seed: int, size: int, light: Vector3, rng: RandomNumberGenerator,
		radius: float, lobes: Array, greens: Array, mixed := false, snow := 0.0) -> Image:
	# A leaf is a few pixels whatever the size of the plant.
	var leaf := maxf(radius * 0.035, 3.0)
	var pick := rng.randi() % greens.size()
	var base: Color = greens[pick]
	base = base.lerp(Color(base.r * 1.2, base.g * 1.1, base.b * 0.8), rng.randf() * 0.5)
	# A turning tree's clumps shade into the next colour along, not a random one.
	var other: Color = greens[mini(pick + 1, greens.size() - 1)] if mixed else base

	var n := size * size
	var height := PackedFloat32Array()
	height.resize(n)
	var alpha := PackedFloat32Array()
	alpha.resize(n)
	var albedo := PackedColorArray()
	albedo.resize(n)
	var hollow := PackedFloat32Array()
	hollow.resize(n)
	for y in size:
		for x in size:
			var p := Vector2(x + 0.5, y + 0.5)
			var inside := -INF
			var dome := 0.0
			for lobe in lobes:
				var d := p.distance_to(lobe[0])
				var r: float = lobe[1]
				inside = maxf(inside, r - d)
				if d < r:
					dome = maxf(dome, lobe[2] + sqrt(r * r - d * d))
			var big := _worley(p, radius * 0.24, seed)
			var small := _worley(p, radius * 0.1, seed + 7)
			var leaves := _worley(p, leaf, seed + 13)
			var b1 := _bump(big.x)
			var b2 := _bump(small.x)
			var b3 := _bump(leaves.x)
			var i := y * size + x
			alpha[i] = clampf(inside + (b1 - 0.55) * radius * 0.14 + (b2 - 0.5) * radius * 0.05
				+ (b3 - 0.5) * radius * 0.04 + 0.5, 0.0, 1.0)
			height[i] = dome * 0.7 + b1 * radius * 0.16 + b2 * radius * 0.06 + b3 * radius * 0.03
			hollow[i] = b1 * 0.45 + b2 * 0.3 + b3 * 0.25
			# Clumps differ a little in colour (younger leaves, more sun), and so
			# does every leaf.
			var tone := (0.86 + big.z * 0.28) * (0.88 + leaves.z * 0.24)
			var clump := base.lerp(other, smoothstep(0.15, 0.95, big.z))
			albedo[i] = Color(clump.r * tone * (0.95 + small.z * 0.1), clump.g * tone, clump.b * tone * (1.1 - big.z * 0.2))
	return _shade(size, height, alpha, albedo, hollow, light, 0.26, snow)

## A conifer: a cone of radiating branches, darker and bluer than a broadleaf.
static func bake_conifer(seed: int, size: int, light: Vector3, snow := 0.0) -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var c := Vector2(size, size) * 0.5 + _jitter(rng, size * 0.02)
	var radius := size * 0.4 * rng.randf_range(0.85, 1.0)
	var spokes := rng.randi_range(15, 21)
	var twist := rng.randf_range(-0.3, 0.3)
	# Tiers of branches, each higher one shorter and turned against the one below.
	var tiers := [[1.0, rng.randf() * TAU], [0.76, rng.randf() * TAU], [0.5, rng.randf() * TAU]]
	var base := Color(0.15, 0.27, 0.16).lerp(Color(0.18, 0.29, 0.13), rng.randf())

	var n := size * size
	var height := PackedFloat32Array()
	height.resize(n)
	var alpha := PackedFloat32Array()
	alpha.resize(n)
	var albedo := PackedColorArray()
	albedo.resize(n)
	var hollow := PackedFloat32Array()
	hollow.resize(n)
	for y in size:
		for x in size:
			var p := Vector2(x + 0.5, y + 0.5)
			var v := p - c
			var d := v.length()
			var needles := _worley(p, radius * 0.045, seed + 3)
			var nb := _bump(needles.x)
			var inside := -INF
			var branch := 0.0
			for tier_index in tiers.size():
				var tier: Array = tiers[tier_index]
				var theta := v.angle() + float(tier[1]) + twist * d / radius
				var sector := posmod(floori(theta * spokes / TAU + 0.5), spokes)
				# Branches are not all the same length.
				var reach := 0.8 + 0.2 * (_hash(sector, tier_index, seed) % 1000) / 1000.0
				# 1 along a branch, 0 between two.
				var spoke := pow(absf(cos(theta * spokes * 0.5)), 0.6)
				var r := radius * float(tier[0])
				var edge := r * (0.8 + 0.2 * spoke) * reach - d
				if edge > inside:
					inside = edge
					branch = spoke
			var i := y * size + x
			alpha[i] = clampf(inside + (nb - 0.5) * radius * 0.12 + 0.5, 0.0, 1.0)
			var t := clampf(1.0 - d / radius, 0.0, 1.0)
			# The cone itself, not the branches, decides how it takes the light:
			# from above a fir is a cone of needles with a ragged rim.
			height[i] = radius * 1.1 * pow(t, 1.1) + nb * radius * 0.07 + branch * radius * 0.02
			hollow[i] = nb * 0.8 + branch * 0.2
			var tone := 0.85 + needles.z * 0.3
			albedo[i] = Color(base.r * tone, base.g * tone, base.b * tone)
	return _shade(size, height, alpha, albedo, hollow, light, 0.26, snow)

## A boulder: a block of weathered stone, broken or rounded, lichen on top.
static func bake_boulder(seed: int, size: int, light: Vector3, snow := 0.0) -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var c := Vector2(size, size) * 0.5 + _jitter(rng, size * 0.03)
	var a := size * 0.4 * rng.randf_range(0.8, 1.0)
	var b := a * rng.randf_range(0.6, 0.95)
	var rot := rng.randf() * TAU
	var lumps := [rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU]
	var stone := Color(0.52, 0.5, 0.46).lerp(Color(0.48, 0.48, 0.46), rng.randf())
	stone = stone * rng.randf_range(0.88, 1.06)
	var lichen := Color(0.52, 0.55, 0.36)
	# Most stones are broken, not rolled: a polygon of cleavage planes, mixed
	# into the round outline by how angular this one is.
	var angular := rng.randf_range(0.35, 1.0)
	var planes: Array = []
	var sides := rng.randi_range(5, 8)
	var turn := rng.randf() * TAU
	for side in sides:
		planes.append([Vector2.from_angle(turn + TAU * side / sides + rng.randf_range(-0.3, 0.3)),
			rng.randf_range(0.78, 1.0)])

	var n := size * size
	var height := PackedFloat32Array()
	height.resize(n)
	var alpha := PackedFloat32Array()
	alpha.resize(n)
	var albedo := PackedColorArray()
	albedo.resize(n)
	var hollow := PackedFloat32Array()
	hollow.resize(n)
	for y in size:
		for x in size:
			var p := Vector2(x + 0.5, y + 0.5)
			var v := (p - c).rotated(-rot)
			var theta := v.angle()
			var k := 1.0 + 0.08 * sin(3.0 * theta + lumps[0]) + 0.05 * sin(5.0 * theta + lumps[1]) \
				+ 0.03 * sin(9.0 * theta + lumps[2])
			var u := Vector2(v.x / a, v.y / b)
			var cut := 0.0
			for plane in planes:
				cut = maxf(cut, u.dot(plane[0]) / float(plane[1]))
			var e := lerpf(u.length() / k, cut, angular)
			var facets := _worley(p, a * 0.9, seed)
			var grain := _worley(p, a * 0.1, seed + 5)
			var fine := _worley(p, a * 0.035, seed + 9)
			# Narrow valleys between two cells are the cracks; few and thin.
			var crack := (1.0 - smoothstep(0.0, 0.035, facets.y - facets.x)) * (1.0 if facets.z > 0.45 else 0.0)
			var i := y * size + x
			alpha[i] = clampf((1.0 - e) * b + (_bump(grain.x) - 0.5) * 1.5 + 0.5, 0.0, 1.0)
			# Broken stone has steep sides and a flatter top.
			var dome := lerpf(sqrt(maxf(1.0 - e * e, 0.0)),
				pow(clampf((1.0 - e) * 2.5, 0.0, 1.0), 0.7), angular * 0.8)
			# Each cell of the big pattern is a facet, tilted its own way:
			# stone breaks in planes, it is not a balloon.
			var tilt := (p - c).dot(Vector2.from_angle(facets.z * TAU)) * 0.22 * angular
			height[i] = b * 0.75 * dome + ((facets.z - 0.5) * a * 0.2 + tilt) * dome \
				+ _bump(grain.x) * a * 0.012 + _bump(fine.x) * a * 0.008 - crack * a * 0.04
			hollow[i] = (1.0 - crack * 0.7) * lerpf(0.88, 1.0, _bump(grain.x))
			var col := stone * (0.88 + facets.z * 0.24) * (0.92 + grain.z * 0.16) * (0.93 + fine.z * 0.14)
			# Lichen keeps to the top, in patches.
			var patch := smoothstep(0.6, 0.8, _worley(p, a * 0.3, seed + 11).z) * smoothstep(0.4, 0.8, dome)
			albedo[i] = col.lerp(lichen, patch * 0.32)
	return _shade(size, height, alpha, albedo, hollow, light, 0.24, snow)

## A clump of reeds: thin blades fanning out from a tuft, leaning outwards,
## green below and straw-coloured towards the tips; a few dead ones.
static func bake_reeds(seed: int, size: int, light: Vector3, dry := false) -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var c := Vector2(size, size) * 0.5
	var n := size * size
	var height := PackedFloat32Array()
	height.resize(n)
	var alpha := PackedFloat32Array()
	alpha.resize(n)
	var albedo := PackedColorArray()
	albedo.resize(n)
	var hollow := PackedFloat32Array()
	hollow.resize(n)
	hollow.fill(1.0)
	var green := Color(0.33, 0.42, 0.17).lerp(Color(0.4, 0.45, 0.2), rng.randf())
	if dry:
		# Winter, drought: the whole clump has gone to straw.
		green = Color(0.56, 0.5, 0.32).lerp(Color(0.5, 0.42, 0.28), rng.randf())
	var straw := Color(0.62, 0.58, 0.36)
	var dead := Color(0.45, 0.38, 0.26)
	for blade in rng.randi_range(45, 75):
		var root := c + _jitter(rng, size * 0.1)
		var angle := rng.randf() * TAU
		var bend := rng.randf_range(-0.6, 0.6)
		var length := size * rng.randf_range(0.2, 0.42)
		var top := size * rng.randf_range(0.18, 0.28)
		var colour := dead if rng.randf() < 0.12 else green
		var width := rng.randf_range(1.2, 2.0)
		var steps := int(length / 0.5)
		for step in steps:
			var t := float(step) / steps
			var p := root + Vector2.from_angle(angle + bend * t * t) * length * t
			var r := lerpf(width, 0.5, t)
			var h := lerpf(top, top * 0.15, t * t)
			var tint := colour.lerp(straw, smoothstep(0.5, 1.0, t) * 0.7)
			for y in range(maxi(int(p.y - r - 1.0), 0), mini(int(p.y + r + 2.0), size)):
				for x in range(maxi(int(p.x - r - 1.0), 0), mini(int(p.x + r + 2.0), size)):
					var d := Vector2(x + 0.5, y + 0.5).distance_to(p)
					var cover := clampf(r + 0.5 - d, 0.0, 1.0)
					if cover <= 0.0:
						continue
					var i := y * size + x
					var here := h + sqrt(maxf(r * r - d * d, 0.0))
					if alpha[i] == 0.0 or here > height[i]:
						height[i] = here
						albedo[i] = tint
					alpha[i] = maxf(alpha[i], cover)
	return _shade(size, height, alpha, albedo, hollow, light, 0.3)

## A dead tree: no leaves, only the branches, forking out from the trunk and
## thinning towards the tips, grey-brown and weathered.
static func bake_dead_tree(seed: int, size: int, light: Vector3) -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var n := size * size
	var height := PackedFloat32Array()
	height.resize(n)
	var alpha := PackedFloat32Array()
	alpha.resize(n)
	var albedo := PackedColorArray()
	albedo.resize(n)
	var hollow := PackedFloat32Array()
	hollow.resize(n)
	hollow.fill(1.0)
	var bark := Color(0.42, 0.37, 0.32).lerp(Color(0.5, 0.46, 0.4), rng.randf())
	var c := Vector2(size, size) * 0.5 + _jitter(rng, size * 0.03)
	var reach := size * 0.44
	# [start, angle, length, width, height at start]
	var stack: Array = []
	var arms := rng.randi_range(5, 8)
	var phase := rng.randf() * TAU
	for i in arms:
		stack.append([c, phase + TAU * i / arms + rng.randf_range(-0.3, 0.3),
			reach * rng.randf_range(0.6, 1.0), size * 0.035, size * 0.32])
	while not stack.is_empty():
		var b: Array = stack.pop_back()
		var start: Vector2 = b[0]
		var angle: float = b[1]
		var length: float = b[2]
		var width: float = b[3]
		var top: float = b[4]
		var bend := rng.randf_range(-0.4, 0.4)
		var steps := int(length / 0.6)
		var tip := start
		for step in steps:
			var t := float(step) / steps
			tip = start + Vector2.from_angle(angle + bend * t) * length * t
			var r := lerpf(width, width * 0.45, t)
			var h := lerpf(top, top * 0.55, t)
			_stamp(tip, r, h, bark * (0.9 + rng.randf() * 0.04), size, height, alpha, albedo)
		# Forks: two thinner branches from the far part of this one.
		if width > 1.2 and length > size * 0.06:
			for f in 2:
				var at := start + Vector2.from_angle(angle + bend * 0.7) * length * rng.randf_range(0.55, 0.85)
				stack.append([at, angle + bend * 0.7 + rng.randf_range(0.35, 0.8) * (1.0 if f == 0 else -1.0),
					length * rng.randf_range(0.45, 0.65), width * 0.62, top * 0.75])
	# The trunk's top, seen from above, at the centre.
	_stamp(c, size * 0.05, size * 0.36, bark * 0.85, size, height, alpha, albedo)
	return _shade(size, height, alpha, albedo, hollow, light, 0.32)

## A campfire (feature 031): a ring of stones round a bed of ash, a few logs
## laid in a star with their inner ends burnt black, embers glowing in the
## middle. The flame itself is not here: it is drawn live over the picture.
static func bake_campfire(seed: int, size: int, light: Vector3) -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var n := size * size
	var height := PackedFloat32Array()
	height.resize(n)
	var alpha := PackedFloat32Array()
	alpha.resize(n)
	var albedo := PackedColorArray()
	albedo.resize(n)
	var hollow := PackedFloat32Array()
	hollow.resize(n)
	hollow.fill(1.0)
	var c := Vector2(size, size) * 0.5
	# The bed of ash and earth, almost flat, with darker charcoal in it.
	var bed := size * 0.33
	for y in size:
		for x in size:
			var p := Vector2(x + 0.5, y + 0.5)
			var d := p.distance_to(c)
			if d > bed + 1.0:
				continue
			var i := y * size + x
			var grain := _worley(p, size * 0.03, seed + 3)
			var soot := smoothstep(bed, bed * 0.2, d)
			var ash := Color(0.5, 0.48, 0.45).lerp(Color(0.16, 0.14, 0.13), soot * 0.85)
			albedo[i] = ash * (0.85 + grain.z * 0.3)
			height[i] = 0.6 + _bump(grain.x) * 0.5
			alpha[i] = clampf(bed + 0.5 - d, 0.0, 1.0)
			hollow[i] = lerpf(0.8, 1.0, _bump(grain.x))
	# The logs: a star of three to five, raised towards the middle where they
	# lean on each other, bark outside, charcoal at the burnt ends.
	var logs := rng.randi_range(3, 5)
	var turn := rng.randf() * TAU
	for k in logs:
		var dir := Vector2.from_angle(turn + TAU * k / logs + rng.randf_range(-0.25, 0.25))
		var length := size * rng.randf_range(0.26, 0.32)
		var width := size * rng.randf_range(0.04, 0.05)
		var bark := Color(0.4, 0.29, 0.19) * rng.randf_range(0.85, 1.1)
		var steps := int(length / 0.7)
		for step in steps:
			var t := float(step) / steps
			var at := c + dir * lerpf(size * 0.04, length, t)
			var burnt := smoothstep(0.55, 0.1, t)
			_stamp(at, width, lerpf(size * 0.09, size * 0.03, t),
				bark.lerp(Color(0.09, 0.08, 0.07), burnt), size, height, alpha, albedo)
	# The ring of stones.
	var stones := rng.randi_range(9, 12)
	var start := rng.randf() * TAU
	for k in stones:
		var at := c + Vector2.from_angle(start + TAU * (k + rng.randf_range(-0.2, 0.2)) / stones) 			* size * rng.randf_range(0.36, 0.4)
		var r := size * rng.randf_range(0.045, 0.065)
		var stone := Color(0.55, 0.53, 0.5) * rng.randf_range(0.8, 1.05)
		stone = stone.lerp(Color(0.25, 0.23, 0.22), 0.25)
		# Each stone a few sunk lumps: flat and irregular, not a ball.
		for lump in 3:
			_stamp(at + _jitter(rng, r * 0.45), r * rng.randf_range(0.7, 1.0), -r * 0.4,
				stone * rng.randf_range(0.92, 1.06), size, height, alpha, albedo)
	for i in n:
		height[i] = maxf(height[i], 0.0)
	var image := _shade(size, height, alpha, albedo, hollow, light, 0.3)
	# Embers glow whatever the sun does: painted over the lit picture.
	var embers := size * 0.13
	for y in size:
		for x in size:
			var p := Vector2(x + 0.5, y + 0.5)
			var d := p.distance_to(c)
			if d > embers:
				continue
			var spot := _worley(p, size * 0.035, seed + 7)
			var glow := smoothstep(embers, embers * 0.3, d) * smoothstep(0.35, 0.05, spot.x) * (0.5 + spot.z * 0.5)
			var was := image.get_pixel(x, y)
			image.set_pixel(x, y, Color(was.lerp(Color(1.0, 0.45, 0.12), glow), was.a))
	return image

## A torch on a wall (feature 031), for a wall to the north (top of the picture):
## an iron bracket on the wall, the shaft leaning out from it, the pitch-soaked
## head at its tip. The flame is drawn live over the head.
static func bake_torch(seed: int, size: int, light: Vector3) -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var n := size * size
	var height := PackedFloat32Array()
	height.resize(n)
	var alpha := PackedFloat32Array()
	alpha.resize(n)
	var albedo := PackedColorArray()
	albedo.resize(n)
	var hollow := PackedFloat32Array()
	hollow.fill(1.0)
	hollow.resize(n)
	hollow.fill(1.0)
	var iron := Color(0.24, 0.23, 0.22)
	var cx := size * 0.5
	# The plate on the wall.
	for y in range(int(size * 0.08), int(size * 0.17)):
		for x in range(int(size * 0.4), int(size * 0.6)):
			var i := y * size + x
			albedo[i] = iron * (0.9 + rng.randf() * 0.15)
			height[i] = size * 0.03
			alpha[i] = 1.0
	# The arm out to the ring that holds the shaft.
	for step in 24:
		var t := step / 23.0
		_stamp(Vector2(cx, lerpf(size * 0.15, size * 0.4, t)), size * 0.02, size * 0.05, iron,
			size, height, alpha, albedo)
	# The shaft, rising as it leans out from the wall.
	var wood := Color(0.45, 0.32, 0.2)
	var steps := 40
	for step in steps:
		var t := float(step) / (steps - 1)
		_stamp(Vector2(cx, lerpf(size * 0.24, size * 0.62, t)), size * 0.035,
			lerpf(size * 0.05, size * 0.14, t), wood * (0.92 + rng.randf() * 0.1), size, height, alpha, albedo)
	# The ring round the shaft.
	_stamp(Vector2(cx, size * 0.4), size * 0.05, size * 0.09, iron * 1.2, size, height, alpha, albedo)
	# The head: rags and pitch, charred.
	for k in 7:
		_stamp(Vector2(cx, size * 0.68) + _jitter(rng, size * 0.025), size * rng.randf_range(0.045, 0.06),
			size * 0.15, Color(0.12, 0.1, 0.08) * rng.randf_range(0.8, 1.3), size, height, alpha, albedo)
	return _shade(size, height, alpha, albedo, hollow, light, 0.32)

## A round blob of height into a picture: a branch segment, a blade of reed.
static func _stamp(at: Vector2, r: float, h: float, colour: Color, size: int,
		height: PackedFloat32Array, alpha: PackedFloat32Array, albedo: PackedColorArray) -> void:
	for y in range(maxi(int(at.y - r - 1.0), 0), mini(int(at.y + r + 2.0), size)):
		for x in range(maxi(int(at.x - r - 1.0), 0), mini(int(at.x + r + 2.0), size)):
			var d := Vector2(x + 0.5, y + 0.5).distance_to(at)
			var cover := clampf(r + 0.5 - d, 0.0, 1.0)
			if cover <= 0.0:
				continue
			var i := y * size + x
			var here := h + sqrt(maxf(r * r - d * d, 0.0))
			if alpha[i] == 0.0 or here > height[i]:
				height[i] = here
				albedo[i] = colour
			alpha[i] = maxf(alpha[i], cover)

# --- Shading -------------------------------------------------------------------

## Light a height field: slope towards the sun, the shadows it casts on itself,
## darker hollows. 1.0 is flat ground in full sun, like the terrain shader.
static func _shade(size: int, height: PackedFloat32Array, alpha: PackedFloat32Array,
		albedo: PackedColorArray, hollow: PackedFloat32Array, light: Vector3,
		ambient: float, snow := 0.0) -> Image:
	var sun := light.normalized()
	var toward := Vector2(sun.x, sun.y).normalized()
	var rise := sun.z / maxf(Vector2(sun.x, sun.y).length(), 0.001)
	var top := 0.0
	for i in height.size():
		if alpha[i] > 0.0:
			top = maxf(top, height[i])
	var data := PackedByteArray()
	data.resize(size * size * 4)
	for y in size:
		for x in size:
			var i := y * size + x
			var h := height[i] if alpha[i] > 0.0 else 0.0
			var dx := (_h(height, alpha, size, x + 1, y) - _h(height, alpha, size, x - 1, y)) * 0.5
			var dy := (_h(height, alpha, size, x, y + 1) - _h(height, alpha, size, x, y - 1)) * 0.5
			var normal := Vector3(-dx, -dy, 1.0).normalized()
			var direct := maxf(normal.dot(sun), 0.0) / sun.z
			# Walk towards the sun: anything taller than the ray is in the way.
			var occluded := 0.0
			var t := 1.5
			while h + t * rise < top:
				var q := Vector2(x, y) + toward * t
				var qx := int(q.x)
				var qy := int(q.y)
				if qx < 0 or qy < 0 or qx >= size or qy >= size:
					break
				occluded = maxf(occluded, clampf((_h(height, alpha, size, qx, qy) - h - t * rise) / 3.0, 0.0, 1.0))
				if occluded >= 1.0:
					break
				t += 1.5
			var depth := lerpf(0.72, 1.0, h / maxf(top, 0.001))
			var cave := lerpf(0.55, 1.0, hollow[i])
			var sunlit := direct * (1.0 - occluded * 0.85)
			var amount := ambient * cave * depth + (1.0 - ambient) * sunlit * lerpf(0.8, 1.0, cave)
			# Sunlight is warm, the shade takes the blue of the sky.
			var tint := Color(0.86, 0.93, 1.06).lerp(Color(1.04, 1.01, 0.92), clampf(sunlit, 0.0, 1.0))
			var col := albedo[i]
			if snow > 0.0:
				# Snow settles on what faces up, more on the upper parts, and
				# not in the deepest hollows.
				var settle := smoothstep(0.3, 0.7, normal.z) * smoothstep(0.05, 0.4, h / maxf(top, 0.001))
				col = col.lerp(Color(0.93, 0.95, 0.98), clampf(settle * snow * lerpf(0.6, 1.0, hollow[i]), 0.0, 1.0))
			data[i * 4] = _byte(col.r * tint.r * amount)
			data[i * 4 + 1] = _byte(col.g * tint.g * amount)
			data[i * 4 + 2] = _byte(col.b * tint.b * amount)
			data[i * 4 + 3] = _byte(alpha[i])
	return Image.create_from_data(size, size, false, Image.FORMAT_RGBA8, data)

static func _h(height: PackedFloat32Array, alpha: PackedFloat32Array, size: int, x: int, y: int) -> float:
	x = clampi(x, 0, size - 1)
	y = clampi(y, 0, size - 1)
	var i := y * size + x
	return height[i] if alpha[i] > 0.0 else 0.0

static func _byte(v: float) -> int:
	return clampi(int(v * 255.0 + 0.5), 0, 255)

static func _jitter(rng: RandomNumberGenerator, amount: float) -> Vector2:
	return Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * amount

## A rounded bump from a cell distance: 1 on the cell's point, 0 at its edge.
static func _bump(f1: float) -> float:
	var t := minf(f1 / 0.8, 1.0)
	return sqrt(1.0 - t * t)

## Cellular noise on a jittered grid: x = distance to the nearest point and
## y = to the second nearest (in cells), z = the nearest cell's value (0-1).
## Hand-made rather than FastNoiseLite's, for a range we know.
static func _worley(p: Vector2, scale: float, seed: int) -> Vector3:
	var q := p / scale
	var ix := floori(q.x)
	var iy := floori(q.y)
	var f1 := 9.0
	var f2 := 9.0
	var value := 0.0
	for oy in range(-1, 2):
		for ox in range(-1, 2):
			var h := _hash(ix + ox, iy + oy, seed)
			var point := Vector2(ix + ox + 0.075 + (h & 0xffff) / 65535.0 * 0.85,
				iy + oy + 0.075 + ((h >> 16) & 0x7fff) / 32767.0 * 0.85)
			var d := q.distance_squared_to(point)
			if d < f1:
				f2 = f1
				f1 = d
				value = ((h >> 8) & 0xff) / 255.0
			elif d < f2:
				f2 = d
	return Vector3(sqrt(f1), sqrt(f2), value)

static func _hash(x: int, y: int, seed: int) -> int:
	var h := x * 374761393 + y * 668265263 + seed * 982451653
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return h & 0x7fffffff

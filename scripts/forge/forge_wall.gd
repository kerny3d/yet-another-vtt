class_name ForgeWall
## Boundaries (feature 057): fences, hedges, palisades and town walls - a chain
## of straight stretches, opened wherever a road runs through.
##
## The first half is geometry on the anchors; the second draws, in drawing
## pixels, through one shader that works along each stretch.

const SHADER := preload("res://scenes/forge/forge_wall.gdshader")
const SNAP := Vector2(25.0, 25.0)
const _KINDS := {"fence": 0, "palisade": 1, "wall": 2}
const _TOWER := 3

static func snapped_point(at: Vector2) -> Vector2:
	return at.snapped(SNAP)

static func is_closed(anchors: PackedVector2Array) -> bool:
	return anchors.size() > 3 and anchors[0].is_equal_approx(anchors[anchors.size() - 1])

## Move one point; the ends of a closed boundary are the same point.
static func with_point(anchors: PackedVector2Array, index: int, to: Vector2) -> PackedVector2Array:
	var out := anchors.duplicate()
	var last := out.size() - 1
	if is_closed(anchors) and (index == 0 or index == last):
		out[0] = to
		out[last] = to
	else:
		out[index] = to
	return out

## What is left of a boundary once the roads have their openings: stretches as
## [from, to, opens at from, opens at to]. `roads` are [points, half width, key]
## as in MapForge; `room` is left free on each side of a road.
static func pieces(anchors: PackedVector2Array, roads: Array, room: float) -> Array:
	var out := []
	for i in range(anchors.size() - 1):
		var a := anchors[i]
		var b := anchors[i + 1]
		var length := a.distance_to(b)
		if length < 1.0:
			continue
		var along := (b - a) / length
		var gaps := []
		for road in roads:
			if road[2] == "river":
				continue
			for crossing in ForgeGeometry.crossings(road[0], PackedVector2Array([a, b])):
				# A road met at a slant needs a wider opening.
				var square := absf((crossing["direction"] as Vector2).cross(along))
				var half := (float(road[1]) + room) / maxf(square, 0.35)
				var at := a.distance_to(crossing["point"])
				gaps.append(Vector2(at - half, at + half))
		gaps.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.x < q.x)
		var from := 0.0
		var opened := false
		for gap in gaps:
			if gap.x > from + 2.0:
				out.append([a + along * from, a + along * gap.x, opened, true])
			from = maxf(from, gap.y)
			opened = true
		if from < length - 2.0:
			out.append([a + along * from, b, opened, false])
	return out

# --- Drawing -------------------------------------------------------------------

## Everything but hedges, which are bushes and drawn as props by Map Forge.
static func build(feature: ForgeFeature, roads: Array, layer: Node2D, shadows: CanvasGroup,
		style: ForgeStyle, render_scale: float, noise: Texture2D) -> void:
	var cfg: Dictionary = ForgePalette.walls().get(feature.key, {})
	if cfg.is_empty() or not _KINDS.has(feature.key):
		return
	var kind: int = _KINDS[feature.key]
	var width := float(cfg["width"])
	var height := float(cfg["height"])
	var stone := feature.key == "wall"
	var towers := PackedVector2Array()
	for piece in pieces(feature.anchors, roads, float(cfg["room"])):
		var a: Vector2 = piece[0]
		var b: Vector2 = piece[1]
		var along := (b - a).normalized()
		_shadow_of_stretch(shadows, a, b, width, height, kind, style, render_scale)
		# Logs and posts reach past their point, so corners close.
		var reach := 0.0 if stone else width * 0.5
		layer.add_child(_mesh("Wall_%s" % feature.key, a - along * reach, b + along * reach, width, kind,
			feature.seed, style, render_scale, noise), true)
		if stone and piece[2]:
			towers.append(a)
		if stone and piece[3]:
			towers.append(b)
	if not stone:
		return
	var anchors := feature.anchors
	if is_closed(anchors):
		anchors = anchors.slice(0, anchors.size() - 1)
	var radius := float(cfg["tower"])
	var gates := towers.duplicate()
	for at in anchors:
		# A point right beside a gate shares the gate's tower.
		var alone := func(gate: Vector2) -> bool: return gate.distance_to(at) > radius * 1.6
		if Array(gates).all(alone):
			towers.append(at)
	for at in towers:
		var half := Vector2(radius, 0.0)
		var disc := PackedVector2Array()
		for i in 28:
			disc.append(at + Vector2.from_angle(TAU * i / 28.0) * radius)
		var thrown := Transform2D(0.0, style.shadow_offset(height * 1.3) / render_scale) * disc
		disc.append_array(thrown)
		ForgeRoofs.add_shade(shadows, _hull(disc), 9.0, 1.0)
		layer.add_child(_mesh("Tower", at - half, at + half, radius * 2.0, _TOWER,
			feature.seed, style, render_scale, noise), true)

static func _hull(points: PackedVector2Array) -> PackedVector2Array:
	var hull := Geometry2D.convex_hull(points)
	hull.remove_at(hull.size() - 1)
	return hull

static func _shadow_of_stretch(shadows: CanvasGroup, a: Vector2, b: Vector2, width: float,
		height: float, kind: int, style: ForgeStyle, render_scale: float) -> void:
	var across := (b - a).normalized().orthogonal() * width * 0.5
	var thrown := style.shadow_offset(height) / render_scale
	if kind != 0:
		ForgeRoofs.add_shade(shadows, _hull(PackedVector2Array([a - across, b - across, b + across, a + across,
			a - across + thrown, b - across + thrown, b + across + thrown, a + across + thrown])), 6.0, 1.0)
		return
	# A fence lets the light through: only its rails and posts are seen.
	for share in [0.55, 1.0]:
		_shadow_line(shadows, a + thrown * share, b + thrown * share, 2.5)
	var posts := post_count(a.distance_to(b) * render_scale, 62.0)
	for i in posts + 1:
		var foot := a.lerp(b, float(i) / posts)
		_shadow_line(shadows, foot, foot + thrown * 1.1, 4.0)

static func _shadow_line(shadows: CanvasGroup, a: Vector2, b: Vector2, width: float) -> void:
	var line := Line2D.new()
	line.points = PackedVector2Array([a, b])
	line.width = width
	line.default_color = Color.BLACK
	line.antialiased = true
	shadows.add_child(line)

## How many equal steps of about `step` make up a length.
static func post_count(length: float, step: float) -> int:
	return maxi(1, roundi(length / step))

static func _mesh(node_name: String, a: Vector2, b: Vector2, width: float, kind: int, seed: int,
		style: ForgeStyle, render_scale: float, noise: Texture2D) -> MeshInstance2D:
	var length := a.distance_to(b) * render_scale
	var size := Vector2(length, width * render_scale)
	var turn := (b - a).angle()
	var node := ForgeRoofs.quad(size + Vector2(8.0, 8.0))
	var sun := style.light_direction()
	var local := Vector2(sun.x, sun.y).rotated(-turn)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("noise_tex", noise)
	mat.set_shader_parameter("size_px", size)
	mat.set_shader_parameter("quad_px", size + Vector2(8.0, 8.0))
	mat.set_shader_parameter("kind", kind)
	mat.set_shader_parameter("sun", Vector3(local.x, local.y, sun.z))
	mat.set_shader_parameter("seed", float(seed % 997))
	mat.set_shader_parameter("snow", float(style.roof_weather["snow"]))
	mat.set_shader_parameter("moss", float(style.roof_weather["moss"]))
	mat.set_shader_parameter("tint", style.roof_weather["tint"])
	node.name = node_name
	node.material = mat
	node.position = (a + b) * 0.5
	node.rotation = turn
	node.scale = Vector2.ONE / render_scale
	return node

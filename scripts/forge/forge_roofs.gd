class_name ForgeRoofs
## Draws the buildings of a map (feature 056): each a roof seen from above,
## painted by one shader, and its shadow on the ground.
##
## What a building looks like beyond its size and material - gable or hipped,
## where the chimney stands, how worn it is - comes from its seed.

const SHADER := preload("res://scenes/forge/forge_roof.gdshader")
## Heights in map pixels (100 per cell): the eaves, and the most the ridge
## rises over them.
const EAVES := 62.0
const RISE_MAX := 95.0
## Room around the roof for the shader to soften or ruffle its edge, in map px.
const BLEED := 8.0
const _KINDS := {"thatch": 0, "shingles": 1, "tiles": 2, "slate": 3}

## The varying parts of a building, from its seed: {hipped, chimney (its centre
## in the roof's frame, map px), stack (half its size; zero without one)}.
static func variant(seed: int, key: String, size_px: Vector2) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var hipped := rng.randf() < (0.65 if key == "thatch" else 0.35)
	var out := {"hipped": hipped, "chimney": Vector2.ZERO, "stack": Vector2.ZERO}
	var along := rng.randf_range(0.42, 0.62) * (1.0 if rng.randf() < 0.5 else -1.0)
	var across := rng.randf_range(0.16, 0.3) * (1.0 if rng.randf() < 0.5 else -1.0)
	if size_px.x >= 300.0 and size_px.y >= 200.0:
		out["stack"] = Vector2(rng.randf_range(17.0, 22.0), rng.randf_range(14.0, 18.0))
		# On one of the long slopes, never astride a hip.
		var reach := size_px.x * 0.5 - (size_px.y * 0.5 if hipped else 0.0)
		out["chimney"] = Vector2(along * reach, across * size_px.y)
	return out

## Draw `houses` onto `layer`, and their shadows into the group every standing
## thing shares, so that overlapping ones do not darken twice.
static func build(houses: Array[ForgeFeature], layer: Node2D, shadows: CanvasGroup,
		style: ForgeStyle, render_scale: float, noise: Texture2D) -> void:
	for house in houses:
		var frame := ForgeBuilding.roof_frame(house.anchors, house.angle)
		var size: Vector2 = frame["size"] * render_scale
		if size.y < 1.0 or not style.roofs.has(house.key):
			continue
		var look: Dictionary = style.roofs[house.key]
		var kind := variant(house.seed, house.key, size)
		_add_shadow(shadows, frame, size, look, kind, style, render_scale)
		layer.add_child(_roof(house, frame, size, look, kind, style, render_scale, noise), true)

static func _roof(house: ForgeFeature, frame: Dictionary, size: Vector2, look: Dictionary,
		kind: Dictionary, style: ForgeStyle, render_scale: float, noise: Texture2D) -> MeshInstance2D:
	var quad_size := size + Vector2(BLEED, BLEED) * 2.0
	var node := quad(quad_size)
	var sun := style.light_direction()
	# The shader works in the roof's frame, so the sun is turned into it: the
	# light keeps coming from the north-west however the house stands.
	var local := Vector2(sun.x, sun.y).rotated(-float(frame["rotation"]))
	var chimney: Vector2 = kind["chimney"]
	var stack: Vector2 = kind["stack"]
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("noise_tex", noise)
	mat.set_shader_parameter("size_px", size)
	mat.set_shader_parameter("quad_px", quad_size)
	mat.set_shader_parameter("kind", int(_KINDS.get(house.key, 1)))
	mat.set_shader_parameter("base", look["base"])
	mat.set_shader_parameter("other", look["other"])
	mat.set_shader_parameter("course", float(look["course"]))
	mat.set_shader_parameter("tile", float(look["tile"]))
	mat.set_shader_parameter("pitch", float(look["pitch"]))
	mat.set_shader_parameter("hipped", bool(kind["hipped"]))
	mat.set_shader_parameter("chimney", Vector4(chimney.x, chimney.y, stack.x, stack.y))
	mat.set_shader_parameter("sun", Vector3(local.x, local.y, sun.z))
	mat.set_shader_parameter("seed", float(house.seed % 997))
	mat.set_shader_parameter("snow", float(style.roof_weather["snow"]))
	mat.set_shader_parameter("moss", float(style.roof_weather["moss"]))
	mat.set_shader_parameter("weather_tint", style.roof_weather["tint"])
	node.name = "Roof"
	node.material = mat
	node.position = frame["centre"]
	node.rotation = frame["rotation"]
	node.scale = Vector2.ONE / render_scale
	return node

## A rectangle centred on its node, its UVs from corner to corner.
static func quad(size: Vector2) -> MeshInstance2D:
	var half := size * 0.5
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector2Array([-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	var node := MeshInstance2D.new()
	node.mesh = mesh
	return node

## The shade of the whole volume: the footprint, the eaves and the ridge, each
## thrown as far as it is high.
static func _add_shadow(group: CanvasGroup, frame: Dictionary, size: Vector2, look: Dictionary,
		kind: Dictionary, style: ForgeStyle, render_scale: float) -> void:
	var place := Transform2D(float(frame["rotation"]), Vector2.ONE / render_scale, 0.0, frame["centre"])
	var foot := place * PackedVector2Array([-size * 0.5, Vector2(size.x, -size.y) * 0.5,
		size * 0.5, Vector2(-size.x, size.y) * 0.5])
	var ridge := size.x * 0.5 - (size.y * 0.5 if bool(kind["hipped"]) else 0.0)
	var top := place * PackedVector2Array([Vector2(-ridge, 0.0), Vector2(ridge, 0.0)])
	var rise := minf(size.y * 0.5 * float(look["pitch"]), RISE_MAX)
	var eaves := style.shadow_offset(EAVES) / render_scale
	var peak := style.shadow_offset(EAVES + rise) / render_scale
	var points := foot.duplicate()
	points.append_array(Transform2D(0.0, eaves) * foot)
	points.append_array(Transform2D(0.0, peak) * top)
	var hull := Geometry2D.convex_hull(points)
	hull.remove_at(hull.size() - 1)
	add_shade(group, hull, 9.0, 1.0)
	# The darker line where the walls meet the ground.
	for grown in ForgeGeometry.offset_closed(foot, 3.0):
		add_shade(group, grown, 8.0, 0.75)

## A dark shape on the ground, soft at its edge.
static func add_shade(group: CanvasGroup, ring: PackedVector2Array, soft: float, dark: float) -> void:
	var tone := Color(0.0, 0.0, 0.0, dark)
	for inner in ForgeGeometry.offset_closed(ring, -soft * 0.5):
		var fill := Polygon2D.new()
		fill.polygon = inner
		fill.color = tone
		group.add_child(fill)
	var strip := ForgeGeometry.feather_strip(ForgeGeometry.resample_closed(ring, 6.0), soft)
	if (strip["indices"] as PackedInt32Array).is_empty():
		return
	var band := MeshInstance2D.new()
	band.mesh = ForgeGeometry.strip_mesh(strip)
	band.modulate = tone
	group.add_child(band)

static var _swatches := {}

## A small picture of a roof for the palette and the lists: two slopes and
## their courses, in the look's own colours.
static func swatch(look: Dictionary, weather: Dictionary) -> Texture2D:
	var id := "%s|%s" % [look, weather]
	if _swatches.has(id):
		return _swatches[id]
	var side := 48
	var image := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	for y in side:
		for x in side:
			var from_ridge := absi(y - 24)
			var row := from_ridge / 6
			var colour: Color = (look["base"] as Color).lerp(look["other"], fmod(row * 0.37 + (x + row * 4) / 8 * 0.61, 1.0))
			colour = colour * (1.15 if y < 24 else 0.68) * (0.65 if from_ridge % 6 == 5 else 1.0)
			colour = colour.lerp(Color(0.92, 0.95, 1.0) * (1.0 if y < 24 else 0.8), float(weather["snow"]) * 0.8)
			if from_ridge < 2:
				colour = colour.lightened(0.15)
			colour.a = 1.0
			image.set_pixel(x, y, colour)
	_swatches[id] = ImageTexture.create_from_image(image)
	return _swatches[id]

class_name LightLayer
extends Node2D
## The light of the hour and of the fires over a map (feature 031), shared by
## the table's MapView and by Map Forge.
##
## Three things, drawn in this order right over the picture:
## - the darkness: the time of day's colour multiplied into the map, opened up
##   around every fire (only when the hour is not plain day);
## - the glow: a warm light added round each fire, which a multiplied darkness
##   cannot give;
## - the flames, alive.
## Nothing here is baked into the map's image: fires flicker, the hour changes.

const MAX_LIGHTS := 32
const DARKNESS_SHADER := preload("res://scenes/components/light_darkness.gdshader")
const GLOW_SHADER := preload("res://scenes/components/light_glow.gdshader")
const FLAME_SHADER := preload("res://scenes/components/light_flame.gdshader")

var _darkness := Polygon2D.new()
var _glow := Polygon2D.new()
var _flames := Node2D.new()
var _area := Rect2()
var _ambient := Color.WHITE
var _gain := TimeOfDay.fire_gain("day")
## Each fire: {position, color, radius (layer units), flame (layer units), phase}.
var _lights: Array[Dictionary] = []

func _init() -> void:
	name = "Lighting"
	for pass_node in [_darkness, _glow]:
		var mat := ShaderMaterial.new()
		mat.shader = DARKNESS_SHADER if pass_node == _darkness else GLOW_SHADER
		pass_node.material = mat
		add_child(pass_node)
	_darkness.name = "Darkness"
	_glow.name = "Glow"
	_flames.name = "Flames"
	add_child(_flames)
	_apply()

## The extent the hour's light covers: the map, in this layer's units.
func set_area(area: Rect2) -> void:
	_area = area
	var quad := PackedVector2Array([area.position, Vector2(area.end.x, area.position.y),
		area.end, Vector2(area.position.x, area.end.y)])
	_darkness.polygon = quad
	_glow.polygon = quad
	_apply()

## The time of day (TimeOfDay.NAMES); `strength` below 1 lightens the darkness,
## for the master's own view.
func set_time(time_of_day: String, strength := 1.0) -> void:
	_ambient = TimeOfDay.ambient(time_of_day, strength)
	_gain = TimeOfDay.fire_gain(time_of_day)
	_apply()

## The fires, as ForgeDocument.lights() gives them: measured in cells. `cell`
## is one cell in this layer's units, `origin` where cell (0, 0) begins.
func set_lights(lights: Array, cell: float, origin: Vector2) -> void:
	_lights.clear()
	for light in lights:
		if _lights.size() >= MAX_LIGHTS:
			break
		var cfg: Dictionary = ForgePalette.lights().get(str(light.get("key", "")), {})
		if cfg.is_empty():
			continue
		var turn := deg_to_rad(float(light.get("angle", 0)))
		var at: Vector2 = Vector2(light["cell"]) + Vector2(cfg["flame_at"]).rotated(turn)
		_lights.append({
			"position": origin + at * cell,
			"color": cfg["color"],
			"radius": float(cfg["radius"]) * cell,
			"flame": float(cfg["flame"]) * cell * 0.5,
			# Each fire its own rhythm, the same one at every redraw.
			"phase": fposmod(at.x * 12.9898 + at.y * 78.233, TAU),
		})
	_rebuild_flames()
	_apply()

func clear() -> void:
	set_lights([], 1.0, Vector2.ZERO)

func light_count() -> int:
	return _lights.size()

func light_position(index: int) -> Vector2:
	return _lights[index]["position"]

func ambient() -> Color:
	return _ambient

func darkness_shown() -> bool:
	return _darkness.visible

func _rebuild_flames() -> void:
	for child in _flames.get_children():
		_flames.remove_child(child)
		child.queue_free()
	for light in _lights:
		var flame := Polygon2D.new()
		var r: float = light["flame"]
		flame.polygon = PackedVector2Array([Vector2(-r, -r), Vector2(r, -r), Vector2(r, r), Vector2(-r, r)])
		flame.position = light["position"]
		var mat := ShaderMaterial.new()
		mat.shader = FLAME_SHADER
		mat.set_shader_parameter("radius", r)
		mat.set_shader_parameter("phase", light["phase"])
		flame.material = mat
		_flames.add_child(flame)

func _apply() -> void:
	var positions := PackedVector2Array()
	var tints := PackedColorArray()
	var phases := PackedFloat32Array()
	for light in _lights:
		positions.append(light["position"])
		var c: Color = light["color"]
		tints.append(Color(c.r, c.g, c.b, light["radius"]))
		phases.append(light["phase"])
	# The arrays are declared at their full size in the shaders.
	while positions.size() < MAX_LIGHTS:
		positions.append(Vector2.ZERO)
		tints.append(Color(0, 0, 0, 1))
		phases.append(0.0)
	for pass_node in [_darkness, _glow]:
		var mat := pass_node.material as ShaderMaterial
		mat.set_shader_parameter("light_count", _lights.size())
		mat.set_shader_parameter("light_pos", positions)
		mat.set_shader_parameter("light_tint", tints)
		mat.set_shader_parameter("light_phase", phases)
		mat.set_shader_parameter("gain", _gain)
	(_darkness.material as ShaderMaterial).set_shader_parameter("ambient",
		Vector3(_ambient.r, _ambient.g, _ambient.b))
	var has_area := _area.has_area()
	_darkness.visible = has_area and not _ambient.is_equal_approx(Color.WHITE)
	_glow.visible = has_area and not _lights.is_empty()

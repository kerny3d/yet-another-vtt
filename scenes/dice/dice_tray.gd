class_name DiceTray
extends SubViewportContainer
## A table top the dice roll on (feature 024): a 3D world of its own drawn over
## whatever is under it, the map on the players' screen or a box on the master's.
##
## The world is in centimetres, sized to the screen through `px_per_cm`, so on
## a calibrated screen a die is as big as a real one next to the miniatures.
## Walls stand just inside the screen edges and the dice bounce off them;
## obstacles (cylinders where the miniatures are) can be added the same way.
## The floor is invisible but catches the dice's shadows.
##
## The result is physics, not a number decided beforehand and acted out: every
## throw starts from a random edge, orientation, speed and spin, drawn from
## `rng`; when the dice lie still the face on top of each is read. A die that
## comes to rest leaning on something is nudged until it lies flat.
## tests/test_dice_fairness.gd checks that the faces come up evenly.

signal settled(faces: PackedInt32Array)

## Real gravity, in cm/s².
const GRAVITY_CM := 980.0
## Seen in perspective a die near the edge leans outwards: the walls stand a
## die's width inside the screen, so every die stays whole on it.
const WALL_INSET_CM := 1.8
const WALL_HEIGHT_CM := 60.0
## As tall as the walls: a die thrown in an arc or bouncing off another one
## sailed over a 4 cm cylinder, and a miniature cannot be jumped.
const OBSTACLE_HEIGHT_CM := WALL_HEIGHT_CM
## Room a die needs around its centre when it starts.
const DIE_CLEARANCE_CM := 1.8
## Still means slower than this, for this many physics frames in a row.
const STILL_SPEED_CM := 1.0
const STILL_SPIN := 0.6
const STILL_FRAMES := 12
## Leaning more than this is not lying on a face.
const MAX_TILT := deg_to_rad(8.0)
const MAX_NUDGES := 14
## After this many each nudge is stronger: some dice wedge against another one.
const GENTLE_NUDGES := 6
## Past this the dice are read as they are: nothing waits forever.
const TIMEOUT_S := 15.0

var rng := RandomNumberGenerator.new()
var px_per_cm := 40.0 :
	set(value):
		px_per_cm = maxf(value, 1.0)
		_layout()

var _viewport: SubViewport
var _world: Node3D
var _camera: Camera3D
var _walls: Array[StaticBody3D] = []
var _obstacles: Array[StaticBody3D] = []
var _dice: Array[Die] = []
var _still_frames: Array[int] = []
var _nudges: Array[int] = []
var _rolling := false
var _elapsed := 0.0

func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	rng.randomize()
	_viewport = SubViewport.new()
	_viewport.transparent_bg = true
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.positional_shadow_atlas_size = 2048
	add_child(_viewport)
	_world = Node3D.new()
	_viewport.add_child(_world)

	_camera = Camera3D.new()
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	_camera.fov = 22.0
	_world.add_child(_camera)

	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.light_energy = 1.1
	sun.rotation_degrees = Vector3(-62.0, 30.0, 0.0)
	_world.add_child(sun)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color.WHITE
	environment.ambient_light_energy = 0.55
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	_world.add_child(world_environment)

	_world.add_child(_floor())
	for i in 4:
		var wall := _static_box(Vector3.ONE, 0.55)
		_walls.append(wall)
		_world.add_child(wall)
	resized.connect(_layout)

func _ready() -> void:
	PhysicsServer3D.area_set_param(_world.get_world_3d().space, PhysicsServer3D.AREA_PARAM_GRAVITY, GRAVITY_CM)
	_layout()

## The visible table, in cm, centred on the origin: x to the right, z down the screen.
func table_size_cm() -> Vector2:
	return size / px_per_cm

## Where a point of this control lies on the table.
func to_table(point_px: Vector2) -> Vector3:
	var cm := (point_px - size * 0.5) / px_per_cm
	return Vector3(cm.x, 0.0, cm.y)

## The rendered table, to show the same dice elsewhere (the master's preview).
func texture() -> ViewportTexture:
	return _viewport.get_texture()

func is_rolling() -> bool:
	return _rolling

func has_dice() -> bool:
	return not _dice.is_empty()

## Throw these dice (DiceShapes kinds), clearing the ones on the table.
func throw(kinds: PackedStringArray) -> void:
	clear()
	var table := table_size_cm()
	if table.x <= 4.0 or table.y <= 4.0:
		return
	# All dice leave from the same edge, side by side, as from one hand.
	var side := rng.randi_range(0, 3)
	var along_x := side < 2
	var half := table * 0.5 - Vector2.ONE * 2.5
	var span := (half.x if along_x else half.y) * 2.0
	var spacing := minf(3.2, span / maxf(kinds.size(), 1))
	var start_offset := rng.randf_range(-1.0, 1.0) * maxf(span * 0.5 - spacing * kinds.size() * 0.5, 0.0)
	var target := Vector3(rng.randf_range(-0.35, 0.35) * table.x, 0.0, rng.randf_range(-0.35, 0.35) * table.y)
	for i in kinds.size():
		var die := Die.new()
		die.build(kinds[i])
		var offset := start_offset + (i - (kinds.size() - 1) * 0.5) * spacing
		var start := Vector3.ZERO
		match side:
			0: start = Vector3(offset, 0.0, -half.y)
			1: start = Vector3(offset, 0.0, half.y)
			2: start = Vector3(-half.x, 0.0, offset)
			3: start = Vector3(half.x, 0.0, offset)
		if _blocked(start):
			start = _free_edge_point(half)
		start.y = rng.randf_range(3.0, 7.0)
		_world.add_child(die)
		die.global_transform = Transform3D(Basis(_random_rotation()), start)
		var aim := (target + Vector3(rng.randf_range(-3.0, 3.0), 0.0, rng.randf_range(-3.0, 3.0)) - start)
		aim.y = 0.0
		var reach := sqrt(table.length()) * 19.0
		die.linear_velocity = aim.normalized() * rng.randf_range(0.8, 1.25) * reach + Vector3.UP * rng.randf_range(10.0, 60.0)
		die.angular_velocity = _random_direction() * rng.randf_range(12.0, 30.0)
		_dice.append(die)
		_still_frames.append(0)
		_nudges.append(0)
	_rolling = true
	_elapsed = 0.0

## Is this point of the table inside a miniature's cylinder, or so close that
## a die put there would overlap it?
func _blocked(point: Vector3) -> bool:
	for body in _obstacles:
		var radius := ((body.get_child(0) as CollisionShape3D).shape as CylinderShape3D).radius
		if Vector2(point.x - body.position.x, point.z - body.position.z).length() < radius + DIE_CLEARANCE_CM:
			return true
	return false

## A starting point on any edge that no miniature stands on. A die started
## inside a cylinder as tall as the walls would be shot out of it.
func _free_edge_point(half: Vector2) -> Vector3:
	for attempt in 60:
		var point: Vector3
		match rng.randi_range(0, 3):
			0: point = Vector3(rng.randf_range(-half.x, half.x), 0.0, -half.y)
			1: point = Vector3(rng.randf_range(-half.x, half.x), 0.0, half.y)
			2: point = Vector3(-half.x, 0.0, rng.randf_range(-half.y, half.y))
			_: point = Vector3(half.x, 0.0, rng.randf_range(-half.y, half.y))
		if not _blocked(point):
			return point
	# Miniatures all along the edges: start over the middle of the table.
	return Vector3.ZERO

## Take every die off the table.
func clear() -> void:
	for die in _dice:
		die.queue_free()
	_dice.clear()
	_still_frames.clear()
	_nudges.clear()
	_rolling = false

## Cylinders the dice bounce off, one per circle (centre and radius in px of
## this control) - where the miniatures stand.
func set_obstacles(circles: Array) -> void:
	for body in _obstacles:
		body.queue_free()
	_obstacles.clear()
	for circle in circles:
		var body := StaticBody3D.new()
		var collision := CollisionShape3D.new()
		var cylinder := CylinderShape3D.new()
		cylinder.radius = maxf(float(circle["radius"]) / px_per_cm, 0.3)
		cylinder.height = OBSTACLE_HEIGHT_CM
		collision.shape = cylinder
		body.add_child(collision)
		body.physics_material_override = _material(0.4)
		_world.add_child(body)
		body.position = to_table(circle["center"]) + Vector3.UP * OBSTACLE_HEIGHT_CM * 0.5
		_obstacles.append(body)

func _physics_process(delta: float) -> void:
	if not _rolling:
		return
	_elapsed += delta
	var all_still := true
	for i in _dice.size():
		var die := _dice[i]
		var still := die.sleeping or (die.linear_velocity.length() < STILL_SPEED_CM
			and die.angular_velocity.length() < STILL_SPIN)
		_still_frames[i] = _still_frames[i] + 1 if still else 0
		if _still_frames[i] < STILL_FRAMES:
			all_still = false
		elif die.tilt() > MAX_TILT and _nudges[i] < MAX_NUDGES:
			# Leaning on a wall, a miniature or another die: a small hop and a
			# twist until it lies on a face.
			_nudges[i] += 1
			var strength := 1.0 + 0.25 * maxi(0, _nudges[i] - GENTLE_NUDGES)
			_still_frames[i] = 0
			die.sleeping = false
			die.apply_central_impulse((Vector3.UP * rng.randf_range(25.0, 45.0)
				+ Vector3(rng.randf_range(-15.0, 15.0), 0.0, rng.randf_range(-15.0, 15.0))) * strength)
			die.apply_torque_impulse(_random_direction() * rng.randf_range(2.0, 5.0) * strength)
			all_still = false
	if all_still or _elapsed > TIMEOUT_S:
		_rolling = false
		var faces := PackedInt32Array()
		for die in _dice:
			faces.append(die.value())
		settled.emit(faces)

## Uniform over all orientations (Shoemake): every face equally likely to start on top.
func _random_rotation() -> Quaternion:
	var u1 := rng.randf()
	var u2 := rng.randf() * TAU
	var u3 := rng.randf() * TAU
	var a := sqrt(1.0 - u1)
	var b := sqrt(u1)
	return Quaternion(a * sin(u2), a * cos(u2), b * sin(u3), b * cos(u3)).normalized()

func _random_direction() -> Vector3:
	var z := rng.randf_range(-1.0, 1.0)
	var angle := rng.randf() * TAU
	var r := sqrt(1.0 - z * z)
	return Vector3(r * cos(angle), r * sin(angle), z)

func _layout() -> void:
	if _camera == null:
		return
	var table := table_size_cm()
	if table.y <= 0.0:
		return
	var height := table.y * 0.5 / tan(deg_to_rad(_camera.fov * 0.5))
	_camera.transform = Transform3D(Basis.IDENTITY, Vector3(0, height, 0)).looking_at(Vector3.ZERO, Vector3.FORWARD)
	_camera.far = height * 2.0
	_camera.near = maxf(height * 0.05, 0.1)
	var half := table * 0.5 - Vector2.ONE * WALL_INSET_CM
	var thickness := 20.0
	var placements := [
		[Vector3(0, WALL_HEIGHT_CM * 0.5, -half.y - thickness * 0.5), Vector3(table.x + 2 * thickness, WALL_HEIGHT_CM, thickness)],
		[Vector3(0, WALL_HEIGHT_CM * 0.5, half.y + thickness * 0.5), Vector3(table.x + 2 * thickness, WALL_HEIGHT_CM, thickness)],
		[Vector3(-half.x - thickness * 0.5, WALL_HEIGHT_CM * 0.5, 0), Vector3(thickness, WALL_HEIGHT_CM, table.y + 2 * thickness)],
		[Vector3(half.x + thickness * 0.5, WALL_HEIGHT_CM * 0.5, 0), Vector3(thickness, WALL_HEIGHT_CM, table.y + 2 * thickness)],
	]
	for i in 4:
		_walls[i].position = placements[i][0]
		((_walls[i].get_child(0) as CollisionShape3D).shape as BoxShape3D).size = placements[i][1]

func _floor() -> StaticBody3D:
	var body := _static_box(Vector3(4000, 20, 4000), 0.3)
	body.position = Vector3(0, -10, 0)
	# Invisible, except for the shadows the dice cast on it.
	var plane := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(4000, 4000)
	var catcher := ShaderMaterial.new()
	catcher.shader = _shadow_catcher()
	mesh.material = catcher
	plane.mesh = mesh
	plane.position = Vector3(0, 10.0 + 0.01, 0)
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(plane)
	return body

## Transparent where lit, dark where a die's shadow falls.
static func _shadow_catcher() -> Shader:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, specular_disabled, ambient_light_disabled;
uniform float strength = 0.45;
void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = 1.0;
}
void light() {
	ALPHA = strength * (1.0 - ATTENUATION);
	DIFFUSE_LIGHT = vec3(0.0);
}
"""
	return shader

func _static_box(box_size: Vector3, bounce: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = box_size
	collision.shape = box
	body.add_child(collision)
	body.physics_material_override = _material(bounce)
	return body

static func _material(bounce: float) -> PhysicsMaterial:
	var material := PhysicsMaterial.new()
	material.friction = 0.6
	material.bounce = bounce
	return material

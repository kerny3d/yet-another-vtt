class_name Die
extends RigidBody3D
## One physical die (feature 024), built from DiceShapes: a flat-shaded solid,
## a convex collision shape of the same corners, and a number on every face.
##
## Units are centimetres, like the tray it rolls in.

## Each kind its own colour, so a handful of mixed dice sorts itself at a glance.
const COLORS := {
	"d4": Color("2e9e5b"), "d6": Color("ece6d6"), "d8": Color("2f6fd0"), "d10": Color("7d3fb0"),
	"d100": Color("b0377d"), "d12": Color("e07a1f"), "d20": Color("c0392b"),
}
const NUMBER_ON_LIGHT := Color("1d1d1d")
const NUMBER_ON_DARK := Color("ffffff")
const FONT_SIZE := 64

var kind := "d6"

func build(die_kind: String) -> void:
	kind = die_kind
	var s := DiceShapes.shape(kind)
	var radius: float = DiceShapes.CIRCUMRADIUS_CM[kind]
	var vertices: PackedVector3Array = s["vertices"]
	var scaled := PackedVector3Array()
	for v in vertices:
		scaled.append(v * radius)

	mass = 1.0
	continuous_cd = true
	can_sleep = true
	var material := PhysicsMaterial.new()
	material.friction = 0.5
	material.bounce = 0.35
	physics_material_override = material

	var collision := CollisionShape3D.new()
	var convex := ConvexPolygonShape3D.new()
	convex.points = scaled
	collision.shape = convex
	add_child(collision)

	var body := MeshInstance3D.new()
	body.mesh = _mesh(s, scaled)
	add_child(body)

	var color: Color = COLORS.get(kind, Color.WHITE)
	var ink := NUMBER_ON_LIGHT if color.get_luminance() > 0.6 else NUMBER_ON_DARK
	var faces: Array = s["faces"]
	for f in faces.size():
		var face: PackedInt32Array = faces[f]
		var normal: Vector3 = s["normals"][f]
		if s["by_vertex"]:
			# d4: each face carries the numbers of its three corners, each one
			# written by its corner and upright towards it.
			for corner in face:
				_add_number(scaled, face, normal, corner, (s["values"] as PackedInt32Array)[corner], ink, true)
		else:
			_add_number(scaled, face, normal, -1, (s["values"] as PackedInt32Array)[f], ink, false)

## The number this die shows as it lies now.
func value() -> int:
	return DiceShapes.read(kind, global_basis)

func tilt() -> float:
	return DiceShapes.tilt(kind, global_basis)

func _mesh(s: Dictionary, scaled: PackedVector3Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces: Array = s["faces"]
	for f in faces.size():
		var face: PackedInt32Array = faces[f]
		st.set_normal(s["normals"][f])
		# Godot draws clockwise triangles as front faces; the face is listed
		# counter-clockwise, so the fan goes the other way round.
		for i in range(1, face.size() - 1):
			st.add_vertex(scaled[face[0]])
			st.add_vertex(scaled[face[i + 1]])
			st.add_vertex(scaled[face[i]])
	var mesh := st.commit()
	var material := StandardMaterial3D.new()
	material.albedo_color = COLORS.get(kind, Color.WHITE)
	material.roughness = 0.45
	material.metallic_specular = 0.6
	mesh.surface_set_material(0, material)
	return mesh

func _add_number(scaled: PackedVector3Array, face: PackedInt32Array, normal: Vector3,
		corner: int, value: int, ink: Color, by_corner: bool) -> void:
	var centre := Vector3.ZERO
	for i in face:
		centre += scaled[i]
	centre /= face.size()
	var inradius := INF
	for i in face.size():
		var a := scaled[face[i]]
		var b := scaled[face[(i + 1) % face.size()]]
		inradius = minf(inradius, _distance_to_line(centre, a, b))

	var position_on_face := centre
	var up: Vector3
	var height: float
	var text := DiceShapes.label(kind, value)
	if by_corner:
		up = scaled[corner] - centre
		position_on_face = centre.lerp(scaled[corner], 0.5)
		height = inradius * 1.25
	elif kind == "d10" or kind == "d100":
		# Kites read along their length, upright towards the pointed end.
		var tip := scaled[face[0]]
		for i in face:
			if (scaled[i] - centre).length() > (tip - centre).length():
				tip = scaled[i]
		up = tip - centre
		position_on_face = centre + up * 0.12
		height = inradius * (1.15 if text.length() > 1 else 1.5)
	else:
		# Upright towards the middle of an edge, as on most printed dice.
		up = (scaled[face[0]] + scaled[face[1]]) * 0.5 - centre
		height = inradius * (1.05 if text.length() > 1 else 1.3)
	up = (up - normal * up.dot(normal)).normalized()

	var label := Label3D.new()
	label.text = text
	label.font_size = FONT_SIZE
	label.pixel_size = height / FONT_SIZE
	label.modulate = ink
	label.outline_size = 0
	label.double_sided = false
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	label.shaded = false
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var right := up.cross(normal)
	label.transform = Transform3D(Basis(right, up, normal), position_on_face + normal * 0.015)
	add_child(label)

	if DiceShapes.underlined(kind, value):
		var bar := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(height * 0.42, height * 0.07, 0.002)
		var bar_material := StandardMaterial3D.new()
		bar_material.albedo_color = ink
		bar_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		box.material = bar_material
		bar.mesh = box
		bar.position = Vector3(0, -height * 0.42, 0)
		label.add_child(bar)

static func _distance_to_line(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := (b - a).normalized()
	var ap := p - a
	return (ap - ab * ap.dot(ab)).length()

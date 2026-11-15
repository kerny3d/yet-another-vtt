extends VttTestCase
## The dice are real dice (feature 024): the right faces, the right numbers on
## them, and the number on top is the one that is read.

const FACES := {"d4": 4, "d6": 6, "d8": 8, "d10": 10, "d100": 10, "d12": 12, "d20": 20}

func test_every_die_has_its_faces() -> void:
	for kind in DiceShapes.KINDS:
		var s := DiceShapes.shape(kind)
		check_eq((s["faces"] as Array).size(), FACES[kind], "%s: facce" % kind)
		for face in (s["faces"] as Array):
			check((face as PackedInt32Array).size() >= 3, "%s: ogni faccia ha almeno 3 vertici" % kind)

func test_faces_are_flat_and_face_outwards() -> void:
	for kind in DiceShapes.KINDS:
		var s := DiceShapes.shape(kind)
		var vertices: PackedVector3Array = s["vertices"]
		for f in (s["faces"] as Array).size():
			var face: PackedInt32Array = s["faces"][f]
			var normal: Vector3 = s["normals"][f]
			var d := normal.dot(vertices[face[0]])
			check(d > 0.0, "%s faccia %d: la normale guarda fuori" % [kind, f])
			for i in face:
				check(absf(normal.dot(vertices[i]) - d) < 1e-3, "%s faccia %d: piatta" % [kind, f])
			# Counter-clockwise seen from outside.
			var turn := (vertices[face[1]] - vertices[face[0]]).cross(vertices[face[2]] - vertices[face[1]])
			check(turn.dot(normal) > 0.0, "%s faccia %d: vertici in senso antiorario" % [kind, f])

func test_numbers_are_those_of_real_dice() -> void:
	for kind in ["d6", "d8", "d12", "d20"]:
		var s := DiceShapes.shape(kind)
		var values: PackedInt32Array = s["values"]
		var sorted := values.duplicate()
		sorted.sort()
		check_eq(sorted, PackedInt32Array(range(1, FACES[kind] + 1)), "%s: ogni numero una volta" % kind)
		for i in values.size():
			for j in values.size():
				if (s["normals"][i] as Vector3).dot(s["normals"][j]) < -0.999:
					check_eq(values[i] + values[j], FACES[kind] + 1, "%s: facce opposte sommano a n+1" % kind)
	for kind in ["d10", "d100"]:
		var sorted: PackedInt32Array = (DiceShapes.shape(kind)["values"] as PackedInt32Array).duplicate()
		sorted.sort()
		check_eq(sorted, PackedInt32Array(range(10)), "%s: facce da 0 a 9" % kind)
	check_eq(DiceShapes.label("d100", 0), "00", "le decine del d100")
	check_eq(DiceShapes.label("d100", 7), "70", "le decine del d100")
	check(DiceShapes.underlined("d20", 6) and DiceShapes.underlined("d10", 9), "6 e 9 sottolineati")
	check(not DiceShapes.underlined("d100", 6), "60 non si confonde")

func test_the_number_on_top_is_read() -> void:
	for kind in DiceShapes.KINDS:
		var values: PackedInt32Array = DiceShapes.shape(kind)["values"]
		for value in values:
			# Any spin about the vertical leaves the same number on top.
			var basis := Basis(Vector3.UP, 1.234) * DiceShapes.basis_showing(kind, value)
			check_eq(DiceShapes.read(kind, basis), value, "%s mostra %d" % [kind, value])
			check(DiceShapes.tilt(kind, basis) < 0.01 or kind == "d4", "%s con %d in alto e' piatto" % [kind, value])

func test_a_d4_lying_on_a_face_reads_its_top_corner() -> void:
	var s := DiceShapes.shape("d4")
	for f in 4:
		# Lay it on face f: that face's normal pointing down.
		var basis := Basis(Quaternion(s["normals"][f], Vector3.DOWN))
		check(DiceShapes.tilt("d4", basis) < 0.01, "d4 appoggiato sulla faccia %d" % f)
		var top := DiceShapes.read("d4", basis)
		check(not Array(s["faces"][f]).has(top - 1), "d4: il numero letto e' l'angolo fuori dalla faccia d'appoggio")

func test_a_leaning_die_is_not_flat() -> void:
	var basis := Basis(Vector3.RIGHT, deg_to_rad(30.0)) * DiceShapes.basis_showing("d6", 1)
	check(DiceShapes.tilt("d6", basis) > deg_to_rad(20.0), "un d6 inclinato di 30 gradi")

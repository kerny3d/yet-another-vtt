extends VttTestCase
## The dice are fair (feature 024): thrown many times, every face comes up about
## as often as every other.
##
## The result of a throw is pure physics - the face on top once the die lies
## still. The physics engine is deterministic, so all the chance comes from the
## starting conditions (edge, orientation, speed, spin) the tray draws at random;
## the bouncing then mixes those up, the way a hash mixes its input. What could
## still go wrong is the mixing: a shape with uneven faces, a face that is read
## wrongly, a die that tends to stop leaning on a wall. A chi-square test on
## the counts catches all of these.
##
## The engine runs faster than real time here (same physics step, more steps
## per second), and the tray's random generator is seeded, so the test sees the
## same throws every run and cannot fail by bad luck one day and pass the next.
## The threshold is p = 0.001: a fair die fails it once in a thousand seeds.
##
## For a long run, see tools/dice_fairness.gd.

const DICE_PER_THROW := 20
const SPEED_UP := 12
## Chi-square critical values at p = 0.001, by degrees of freedom (faces - 1).
const CRITICAL := {3: 16.27, 5: 20.52, 7: 24.32, 9: 27.88, 11: 31.26, 19: 43.82}

var _saved := {}

func before_each() -> void:
	super.before_each()
	_saved = {
		"ticks": Engine.physics_ticks_per_second,
		"steps": Engine.max_physics_steps_per_frame,
		"scale": Engine.time_scale,
	}
	# Same 1/60 s step, SPEED_UP times as many steps per real second.
	Engine.physics_ticks_per_second = 60 * SPEED_UP
	Engine.max_physics_steps_per_frame = 8 * SPEED_UP
	Engine.time_scale = SPEED_UP

func after_each() -> void:
	Engine.physics_ticks_per_second = _saved["ticks"]
	Engine.max_physics_steps_per_frame = _saved["steps"]
	Engine.time_scale = _saved["scale"]
	await super.after_each()

## Counts of each face over `throws` throws of DICE_PER_THROW dice of `kind`.
func _tally(kind: String, throws: int, seed: int) -> Dictionary:
	var tray := DiceTray.new()
	tray.size = Vector2(1600, 1000)
	tray.px_per_cm = 20.0
	host.add_child(tray)
	tray.rng.seed = seed
	var counts := {}
	var leaning := 0
	var kinds := PackedStringArray()
	for i in DICE_PER_THROW:
		kinds.append(kind)
	for t in throws:
		tray.throw(kinds)
		var faces: PackedInt32Array = await tray.settled
		for face in faces:
			counts[face] = int(counts.get(face, 0)) + 1
		for die in tray._dice:
			if die.tilt() > DiceTray.MAX_TILT:
				leaning += 1
	tray.queue_free()
	return {"counts": counts, "leaning": leaning}

func _check_fair(kind: String, throws: int, seed: int) -> void:
	var result := await _tally(kind, throws, seed)
	var counts: Dictionary = result["counts"]
	var faces := DiceShapes.face_count(kind)
	var samples := throws * DICE_PER_THROW
	check_eq(counts.size(), faces, "%s: ogni faccia e' uscita almeno una volta" % kind)
	var expected := float(samples) / faces
	var chi2 := 0.0
	for value in (DiceShapes.shape(kind)["values"] as PackedInt32Array):
		var observed := float(counts.get(value, 0))
		chi2 += (observed - expected) * (observed - expected) / expected
	check(chi2 < CRITICAL[faces - 1], "%s: chi-quadro %.1f oltre la soglia %.1f su %d lanci: %s" % [
		kind, chi2, CRITICAL[faces - 1], samples, str(counts)])
	check(result["leaning"] == 0, "%s: %d dadi fermi inclinati" % [kind, result["leaning"]])

func test_the_d4_is_fair() -> void:
	await _check_fair("d4", 20, 4)

func test_the_d6_is_fair() -> void:
	await _check_fair("d6", 30, 6)

func test_the_d8_is_fair() -> void:
	await _check_fair("d8", 30, 8)

func test_the_d10_is_fair() -> void:
	await _check_fair("d10", 40, 10)

func test_the_d12_is_fair() -> void:
	await _check_fair("d12", 45, 12)

func test_the_d20_is_fair() -> void:
	await _check_fair("d20", 50, 20)

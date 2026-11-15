extends SceneTree
## Long fairness run for the 3D dice (feature 024): throws every kind many
## times and prints how often each face came up, with the chi-square statistic.
## tests/test_dice_fairness.gd does the same on a few hundred throws per die;
## this is for when you want tens of thousands.
##
##   godot --headless --path . -s res://tools/dice_fairness.gd -- [throws] [kind]
##
## throws: throws of 20 dice per kind (default 100, i.e. 2000 dice per kind).
## kind: only that die, e.g. d20. The seed is random, so every run is new data.

const DICE_PER_THROW := 20
const SPEED_UP := 16
## Chi-square critical values at p = 0.05 and p = 0.001, by degrees of freedom.
const CRITICAL := {3: [7.81, 16.27], 5: [11.07, 20.52], 7: [14.07, 24.32], 9: [16.92, 27.88], 11: [19.68, 31.26], 19: [30.14, 43.82]}

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var throws := int(args[0]) if args.size() > 0 else 100
	var only := args[1] if args.size() > 1 else ""
	Engine.physics_ticks_per_second = 60 * SPEED_UP
	Engine.max_physics_steps_per_frame = 8 * SPEED_UP
	Engine.time_scale = SPEED_UP
	var tray := DiceTray.new()
	tray.size = Vector2(1600, 1000)
	tray.px_per_cm = 20.0
	root.add_child(tray)
	await process_frame
	for kind in ["d4", "d6", "d8", "d10", "d12", "d20"]:
		if only != "" and kind != only:
			continue
		var kinds := PackedStringArray()
		for i in DICE_PER_THROW:
			kinds.append(kind)
		var counts := {}
		var started := Time.get_ticks_msec()
		for t in throws:
			tray.throw(kinds)
			var faces: PackedInt32Array = await tray.settled
			for face in faces:
				counts[face] = int(counts.get(face, 0)) + 1
		var values: PackedInt32Array = (DiceShapes.shape(kind)["values"] as PackedInt32Array).duplicate()
		values.sort()
		var samples := throws * DICE_PER_THROW
		var expected := float(samples) / values.size()
		var chi2 := 0.0
		var line := PackedStringArray()
		for value in values:
			var observed := float(counts.get(value, 0))
			chi2 += (observed - expected) * (observed - expected) / expected
			line.append("%d:%d" % [value, int(observed)])
		var limits: Array = CRITICAL[values.size() - 1]
		var verdict := "ok" if chi2 < limits[0] else ("sospetto (p<0.05)" if chi2 < limits[1] else "DISTORTO (p<0.001)")
		print("%s  %d lanci  chi2=%.2f  (soglie %.2f / %.2f)  %s  [%.0fs]" % [
			kind, samples, chi2, limits[0], limits[1], verdict, (Time.get_ticks_msec() - started) / 1000.0])
		print("    ", "  ".join(line))
	quit()

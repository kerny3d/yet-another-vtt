## Tests

Run the regression suite before and after any change to saving, loading,
maps, fog or token placement:

	godot --headless --path . res://tests/run_tests.tscn
	godot --headless --path . res://tests/run_tests.tscn -- <name filter>

Exit code 0 means everything passed. Tests live in `tests/test_*.gd` and
extend `VttTestCase`; they work on a copy of `test/test01.yavtt` in user://
and must never write to the original, which is also used for manual
play-testing.

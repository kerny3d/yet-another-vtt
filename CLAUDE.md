## Tests

Run the regression suite before and after any change to saving, loading,
maps, fog or token placement:

	godot --headless --path . res://tests/run_tests.tscn
	godot --headless --path . res://tests/run_tests.tscn -- <name filter>

Exit code 0 means everything passed. Tests live in `tests/test_*.gd` and
extend `VttTestCase`; they work on a copy of `test/test01.yavtt` in user://
and must never write to the original, which is also used for manual
play-testing.

## Feature flags

Work in progress ships behind flags in `scripts/feature_flags.gd`, stored as
project settings under `vtt/features/` and off by default. Map Forge
(`vtt/features/map_forge`) is one of them. To try it, set it to true in
project.godot - or, in an exported build, in an `override.cfg` next to the
executable - and do not commit it switched on: a test guards against that.

For how the app is built, where it is going and how we work, read
docs/architecture.md (kept up to date at every step). A feature with interface
or behaviour to agree on has a short spec in specs/NNN-name/spec.md.

## Tests

Run the regression suite before and after any change to saving, loading,
maps, fog or token placement:

	godot --headless --path . res://tests/run_tests.tscn
	godot --headless --path . res://tests/run_tests.tscn -- <name filter>

Exit code 0 means everything passed. Tests live in `tests/test_*.gd` and
extend `VttTestCase`; they work on a copy of `tests/fixtures/sample.yavtt` in
user:// and must never write to the original. The fixture is built from the
project's own material by `tools/make_fixture.gd` (no third-party content).

## Feature flags

Work in progress ships behind flags in `scripts/feature_flags.gd`, stored as
project settings under `vtt/features/` and off by default. Map Forge
(`vtt/features/map_forge`) is one of them; `vtt/features/diagonal_rule_choice`
hides the choice of how diagonals count (the group always plays 1.5/3 m). To try it, set it to true in
project.godot - or, in an exported build, in an `override.cfg` next to the
executable - and do not commit it switched on: a test guards against that.

## Texts and languages

Interface texts are written in English in scenes and code, and every text set
from code goes through `tr()` (or `TranslationServer.translate()` in static
functions). Translations live in `locale/<language>.po`; the app starts in
Italian (`LocaleStore.DEFAULT_LOCALE`) and the language is chosen under
File > Language. A new text needs its line in `locale/it.po`, and a text built
in master_window.gd belongs in `_retranslate()` too: `tests/test_translations.gd`
fails on a missing translation, a leftover one, or a text that skips `tr()`.

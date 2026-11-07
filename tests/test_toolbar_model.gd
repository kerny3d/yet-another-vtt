extends VttTestCase
## The logic behind toolbar A (feature 022): fog as a tool plus a mode, the
## single-key shortcuts of the old toolbar, and the unsaved-changes indicator.

const F := MapView.FogTool
const T := FogToolModel.Tool
const M := FogToolModel.Mode

func test_tool_and_mode_resolve_to_the_four_fog_actions() -> void:
	check_eq(FogToolModel.resolve(T.BRUSH, M.COVER), F.PAINT_SINGLE, "pennello + copri")
	check_eq(FogToolModel.resolve(T.BRUSH, M.REVEAL), F.ERASE_SINGLE, "pennello + rivela")
	check_eq(FogToolModel.resolve(T.AREA, M.COVER), F.PAINT_AREA, "area + copri")
	check_eq(FogToolModel.resolve(T.AREA, M.REVEAL), F.ERASE_AREA, "area + rivela")
	check_eq(FogToolModel.resolve(T.NONE, M.COVER), F.NONE, "nessuno strumento: nessuna azione sulla nebbia")

func test_holding_alt_inverts_the_mode() -> void:
	check_eq(FogToolModel.resolve(T.BRUSH, M.COVER, true), F.ERASE_SINGLE, "Alt col pennello in copri: rivela")
	check_eq(FogToolModel.resolve(T.AREA, M.REVEAL, true), F.PAINT_AREA, "Alt con l'area in rivela: copre")
	check_eq(FogToolModel.resolve(T.NONE, M.COVER, true), F.NONE, "Alt senza strumento non fa nulla")

func test_inverting_an_action_swaps_cover_and_reveal() -> void:
	check_eq(FogToolModel.inverted(F.PAINT_SINGLE), F.ERASE_SINGLE, "copri -> rivela")
	check_eq(FogToolModel.inverted(F.ERASE_AREA), F.PAINT_AREA, "rivela area -> copri area")
	check_eq(FogToolModel.inverted(F.NONE), F.NONE, "nessuna azione resta nessuna azione")

func test_the_old_shortcuts_keep_their_meaning() -> void:
	check_eq(FogToolModel.shortcut(KEY_P), [T.BRUSH, M.COVER], "P: pennello che copre, come il vecchio Paint")
	check_eq(FogToolModel.shortcut(KEY_E), [T.BRUSH, M.REVEAL], "E: pennello che rivela, come il vecchio Erase")
	check_eq(FogToolModel.shortcut(KEY_A), [T.AREA, M.COVER], "A: area che copre")
	check_eq(FogToolModel.shortcut(KEY_R), [T.AREA, M.REVEAL], "R: area che rivela")
	check_eq(FogToolModel.shortcut(KEY_X), [], "un altro tasto non e' una scorciatoia")

func test_the_unsaved_indicator_follows_the_project() -> void:
	var seen: Array = []
	var record := func(dirty: bool) -> void: seen.append(dirty)
	Session.dirty_changed.connect(record)
	load_fixture()
	seen.clear()
	Session.mark_dirty()
	Session.mark_dirty()
	check_eq(seen, [true], "la prima modifica accende l'indicatore, le successive non lo riannunciano")
	Session.save_project(work_path("dirty.yavtt"))
	check_eq(seen, [true, false], "salvare lo spegne")
	Session.mark_dirty()
	Session.new_project()
	check_eq(seen, [true, false, true, false], "un progetto nuovo parte senza modifiche")
	Session.dirty_changed.disconnect(record)

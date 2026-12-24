extends Node
## Session is the single source of truth for all VTT state.
##
## Every other node reads from Session and writes to it through
## the signals below. This keeps the master UI, the player window,
## and the fog layer decoupled: none of them know about each other,
## they only know about Session.
##
## Usage:
##   Session.add_map(my_map_data)
##   Session.switch_master_map(0)
##   Session.paint_fog(0, Vector2i(3, 4), true)

signal map_added(map: MapData)
signal map_removed(index: int)
signal master_map_switched(index: int, map: MapData)
signal map_rotation_changed(map_index: int, degrees: int)
signal map_alignment_changed(map_index: int)
## A map's time of day changed (feature 031).
signal map_time_changed(map_index: int, time_of_day: String)
## The map's image was replaced (feature 025: a Map Forge map redrawn).
signal map_image_changed(map_index: int)
signal ping_placed(map_index: int, norm_pos: Vector2)
## Feature 040: how diagonals count changed; rulers and areas re-measure.
signal diagonal_rule_changed()
## Features 040, 044: the area preview was set, moved or taken away.
signal area_changed()
## Feature 041: the ruler was drawn, moved or taken away.
signal ruler_changed()
signal player_map_changed(index: int, map: MapData)
signal fog_changed(map_index: int, cell: Vector2i, is_hidden: bool)
signal fog_rect_changed(map_index: int)
signal player_added(player: PlayerData)
signal player_removed(player: PlayerData)
signal player_moved(player: PlayerData)
signal player_updated(player: PlayerData)
signal enemy_added(map_index: int, enemy: EnemyData)
signal enemy_removed(map_index: int, enemy: EnemyData)
signal enemy_moved(enemy: EnemyData)
signal enemy_updated(enemy: EnemyData)
signal player_zoom_changed(factor: float)
signal player_pan_changed(norm_center: Vector2)
signal player_physical_scale_changed(ppcm: float, calibrated: bool)
signal calibration_reference_toggled(visible: bool)
signal calibration_reference_scale_changed(ppcm: float)
signal project_saved(path: String)
## Feature 054: a background auto-save ended; `error` is "" if it went well.
signal autosave_finished(error: String)
## Feature 024: a public dice roll, thrown on the players' screen; the dice
## taken off it; and the roll once the dice lie still, with its faces filled in.
signal dice_thrown(roll: DiceRoll)
signal dice_cleared()
signal dice_settled(roll: DiceRoll)
## The unsaved-changes state flipped (feature 022: the toolbar's dot).
signal dirty_changed(dirty: bool)
signal project_loaded()
signal project_cleared()

var maps: Array[MapData] = []
var players: Array[PlayerData] = []
var audio_tracks: Array[AudioTrackData] = []
var master_map_index: int = -1
var player_map_index: int = -1
var player_zoom_factor: float = 1.0
var player_view_center: Vector2 = Vector2(0.5, 0.5)
# Physical scale (feature 008): pixels-per-cm applied to the current player
# screen, whether it came from an explicit calibration or an estimated default.
var player_physical_ppcm: float = 0.0
var player_screen_calibrated: bool = false
# On-screen pixel size of the player window's map area — used by the master
# preview to frame the same region the players see (feature 008).
var player_viewport_px: Vector2 = Vector2.ZERO
var calibration_reference_visible: bool = false
var project_path: String = ""
var is_dirty: bool = false
## Feature 052: what can be undone and redone - fog, tokens moved, added or
## removed, NPCs dead or hidden, maps removed.
var history := EditHistory.new()
## The fog change the open step is collecting: {map, was, now}, cell -> hidden.
var _fog_stroke: Dictionary = {}
## Feature 051: whose image or sound (map, player, track names) could not be
## read from the project file. While any is, nothing saves by itself: the file
## may be the only place they can still be recovered from.
var missing_assets: PackedStringArray = []

## How diagonals count for ranges and areas (AreaOfEffect.RULES). Saved.
var diagonal_rule: String = AreaOfEffect.DEFAULT_RULE
## Features 041-042: the ruler on show, or empty. Keys: map_index, from and
## to (cells), origin (the cells it is measured from: `from`, or the footprint
## of the token it started on), from_token, players_see (false for a hidden
## NPC). Not part of the project, like a ping.
var ruler: Dictionary = {}
## Features 040, 044: the one area on show, or empty. Keys: map_index, metres,
## and one of enemy or player (a token's range, which follows it) or cells -
## where it is measured from - with players_see (an area
## dragged away from a token keeps its shape and its secrecy). Not part of the
## project, like a ping.
var area: Dictionary = {}
## The framing (master's per map, the players') moved since the project was
## last saved or opened (feature 028). Framing is not an edit - it never marks
## the project dirty - but it is kept: see keep_framing().
var framing_moved: bool = false
## Counts the edits, so an auto-save can tell whether more came while it wrote.
var _edits := 0
## The auto-save under way: the thread writing the file, and what it is saving
## ({path, edits, framing_moved}). null when none is.
var _autosave_thread: Thread = null
var _autosave_job: Dictionary = {}

# --- Project lifecycle ---

func new_project() -> void:
	finish_autosave()
	maps.clear()
	players.clear()
	audio_tracks.clear()
	master_map_index = -1
	player_map_index = -1
	project_path = ""
	missing_assets.clear()
	history.clear()
	diagonal_rule = AreaOfEffect.DEFAULT_RULE
	diagonal_rule_changed.emit()
	clear_ruler()
	clear_area()
	_mark_clean()
	framing_moved = false
	player_zoom_factor = 1.0
	player_view_center = Vector2(0.5, 0.5)
	player_zoom_changed.emit(1.0)
	player_pan_changed.emit(Vector2(0.5, 0.5))
	player_map_changed.emit(-1, null)
	project_cleared.emit()

## Save the project. Returns "" on success, otherwise the reason it failed.
##
## The reason is returned rather than only logged: callers used to infer success
## from is_dirty, which an unmodified project never sets - so a save that failed
## on a project nobody had touched was never reported at all.
func save_project(path: String) -> String:
	finish_autosave()
	var err := ProjectFile.save(path, self)
	if err != "":
		push_error("Session.save_project: %s" % err)
		return err
	project_path = path
	missing_assets.clear()
	_mark_clean()
	framing_moved = false
	project_saved.emit(path)
	return ""

## Open a project. Returns "" on success, otherwise the reason it failed, in
## which case the project that was open stays open. Callers used to infer
## failure from project_path being empty - which it is not when another project
## was already open, so a failed open went unreported.
func load_project(path: String) -> String:
	# It may be writing this very file, or reading images about to be replaced.
	finish_autosave()
	var err := ProjectFile.load_file(path, self)
	if err != "":
		push_error("Session.load_project: %s" % err)
		return err
	project_path = path
	_mark_clean()
	framing_moved = false
	project_loaded.emit()
	return ""

## Announced only when the state flips, not on every edit: painting fog marks
## the project dirty once per cell, and the toolbar only cares about the change.
func mark_dirty() -> void:
	_edits += 1
	if is_dirty:
		return
	is_dirty = true
	dirty_changed.emit(true)

func _mark_clean() -> void:
	if not is_dirty:
		return
	is_dirty = false
	dirty_changed.emit(false)

# --- Undo and redo (feature 052) ---

## Undo the master's last step. False when there is none.
func undo() -> bool:
	return _show_step(history.undo())

func redo() -> bool:
	return _show_step(history.redo())

## Take the master to the map a step changed, or it would change unseen. The
## players' screen stays where it is.
func _show_step(step: Dictionary) -> bool:
	if step.is_empty():
		return false
	var index := maps.find(step["map"])
	if index >= 0 and index != master_map_index:
		switch_master_map(index)
	return true

# --- Map management ---

func add_map(map: MapData) -> void:
	maps.append(map)
	mark_dirty()
	map_added.emit(map)
	if master_map_index == -1:
		switch_master_map(0)

func remove_map(index: int) -> void:
	if index < 0 or index >= maps.size():
		push_error("Session.remove_map: index %d out of range" % index)
		return
	# Map indices shift: the ruler and the area would point at another map.
	clear_ruler()
	clear_area()

	var player_was_on_removed := (player_map_index == index)
	var player_was_above_removed := (player_map_index > index)
	var master_was_on_removed := (master_map_index == index)
	var master_was_above_removed := (master_map_index > index)

	var removed := maps[index]
	var framing := [player_zoom_factor, player_view_center]
	var positions := {}
	maps.remove_at(index)
	# Positions on a map that no longer exists would be carried in every save
	# from now on, pointing nowhere.
	for player in players:
		if player.positions.has(removed.map_id):
			positions[player] = player.positions[removed.map_id]
			player.positions.erase(removed.map_id)
	mark_dirty()

	if maps.is_empty():
		master_map_index = -1
	elif master_was_on_removed:
		master_map_index = mini(index, maps.size() - 1)
	elif master_was_above_removed:
		master_map_index -= 1
	if player_was_above_removed:
		player_map_index -= 1

	# Announced only once the indices are right, so listeners that rebuild from
	# Session see the new state rather than the old one.
	map_removed.emit(index)

	# Every view holds its map as an index, and indices after the removed one
	# have just shifted. Re-announce both maps unconditionally: a view whose map
	# merely moved down one slot would otherwise keep the old index and point at
	# the wrong map, or at nothing - from which point fog painted by the master
	# landed nowhere and the players' screen stopped following.
	master_map_switched.emit(master_map_index, current_map())
	if player_was_on_removed or maps.is_empty():
		set_player_map(0 if not maps.is_empty() else -1)
	elif player_map_index >= 0:
		player_map_changed.emit(player_map_index, maps[player_map_index])

	history.record("remove", removed.name, null,
		_restore_map.bind(index, removed, positions, framing if player_was_on_removed else [], _player_map()),
		func() -> void: remove_map(maps.find(removed)))

func _player_map() -> MapData:
	return maps[player_map_index] if player_map_index >= 0 and player_map_index < maps.size() else null

## Put a removed map back. It returns to the players' screen, framed as it was
## (`framing`), only if they were on it and still see the one that took its
## place (`replacement`): a map chosen for them since is not taken away.
func _restore_map(index: int, map: MapData, positions: Dictionary, framing: Array, replacement: MapData) -> void:
	clear_ruler()
	clear_area()
	var shown := _player_map()
	maps.insert(index, map)
	for player in positions:
		player.positions[map.map_id] = positions[player]
	mark_dirty()
	master_map_index = index
	if shown != null:
		player_map_index = maps.find(shown)
	map_added.emit(map)
	# As in remove_map: views hold indices, and these have just shifted.
	master_map_switched.emit(index, map)
	if not framing.is_empty() and shown == replacement:
		set_player_map(index)
		set_player_zoom(framing[0])
		set_player_pan(framing[1])
	elif shown != null:
		player_map_changed.emit(player_map_index, shown)

## Feature 025: a Map Forge map edited and rendered again. Only the drawing and
## its image change: fog, enemies and tokens stay where they are, and the map
## stays on the grid at whatever resolution the style rendered it (feature 026).
func update_forge_map(index: int, document: ForgeDocument, image_path: String,
		image_width := 0) -> void:
	if index < 0 or index >= maps.size():
		push_error("Session.update_forge_map: index %d out of range" % index)
		return
	maps[index].forge = document
	maps[index].image_path = image_path
	# The style may render finer than last time: the map stays on the grid.
	maps[index].map_scale = document.map_scale(image_width)
	mark_dirty()
	map_image_changed.emit(index)

func switch_master_map(index: int) -> void:
	if index < 0 or index >= maps.size():
		push_error("Session.switch_master_map: index %d out of range" % index)
		return
	master_map_index = index
	master_map_switched.emit(index, maps[index])

func set_player_map(index: int) -> void:
	player_zoom_factor = 1.0
	player_view_center = Vector2(0.5, 0.5)
	player_zoom_changed.emit(1.0)
	player_pan_changed.emit(Vector2(0.5, 0.5))
	if index == -1:
		player_map_index = -1
		player_map_changed.emit(-1, null)
		return
	if index < 0 or index >= maps.size():
		push_error("Session.set_player_map: index %d out of range" % index)
		return
	player_map_index = index
	player_map_changed.emit(index, maps[index])

func set_player_zoom(factor: float) -> void:
	player_zoom_factor = clampf(factor, 0.1, 8.0)
	framing_moved = true
	player_zoom_changed.emit(player_zoom_factor)

func set_player_pan(norm_center: Vector2) -> void:
	player_view_center = norm_center.clamp(Vector2.ZERO, Vector2.ONE)
	framing_moved = true
	player_pan_changed.emit(player_view_center)

## Remember how the master framed a map (feature 028). Called by the master's
## view as it pans and zooms; announces nothing, since nobody else draws it.
func set_master_view(map_index: int, zoom: float, center: Vector2) -> void:
	if map_index < 0 or map_index >= maps.size():
		return
	var map := maps[map_index]
	if is_equal_approx(map.master_zoom, zoom) and map.master_center.is_equal_approx(center):
		return
	map.master_zoom = zoom
	map.master_center = center
	framing_moved = true

## Auto-save (feature 029): write the project into its own file if anything
## changed - the framing included. A project never saved has no file to go to
## and stays as it is; so does one opened with missing assets, until it is saved
## by hand (feature 051).
##
## The file is written on a thread (feature 054), from a copy of the project
## taken here, so the table never waits. Returns whether one started;
## autosave_finished tells how it went.
func autosave() -> bool:
	if _autosave_thread != null or project_path == "" or not missing_assets.is_empty() \
			or not (is_dirty or framing_moved):
		return false
	_autosave_job = {"path": project_path, "edits": _edits, "framing_moved": framing_moved}
	# From here on it tells whether the framing moves again.
	framing_moved = false
	_autosave_thread = Thread.new()
	_autosave_thread.start(ProjectFile.write.bind(project_path, ProjectFile.snapshot(self)))
	return true

## Wait for the auto-save under way, if any. Returns why it failed, or "".
func finish_autosave() -> String:
	if _autosave_thread == null:
		return ""
	var thread := _autosave_thread
	_autosave_thread = null
	var err: String = thread.wait_to_finish()
	if err != "":
		push_error("Session.autosave: %s" % err)
		framing_moved = framing_moved or _autosave_job["framing_moved"]
	else:
		if _edits == _autosave_job["edits"]:
			_mark_clean()
		project_saved.emit(_autosave_job["path"])
	autosave_finished.emit(err)
	return err

func _process(_delta: float) -> void:
	if _autosave_thread != null and not _autosave_thread.is_alive():
		finish_autosave()

func _exit_tree() -> void:
	finish_autosave()

## Closing with nothing unsaved but the framing: write it into the project
## file quietly, so it reopens framed as it was left. Returns "" when there
## was nothing to do or it went well, otherwise the reason it failed.
func keep_framing() -> String:
	finish_autosave()
	if is_dirty or not framing_moved or project_path == "" or not missing_assets.is_empty():
		return ""
	return save_project(project_path)

# --- Physical scale & calibration (feature 008) ---

## Set the pixels-per-cm applied to the current player screen. `calibrated`
## distinguishes an explicit calibration from an estimated default (so the
## master can be warned). Combat MapViews rescale in response.
func set_player_screen_metrics(ppcm: float, calibrated: bool) -> void:
	player_physical_ppcm = ppcm
	player_screen_calibrated = calibrated
	player_physical_scale_changed.emit(ppcm, calibrated)

func begin_calibration_reference() -> void:
	calibration_reference_visible = true
	calibration_reference_toggled.emit(true)

func end_calibration_reference() -> void:
	calibration_reference_visible = false
	calibration_reference_toggled.emit(false)

## Broadcast an in-progress calibration value so the on-screen reference
## redraws live, without committing it as the applied physical scale.
func preview_calibration_scale(ppcm: float) -> void:
	calibration_reference_scale_changed.emit(ppcm)

## Set a map's player-facing display rotation (feature 011), normalized to one of
## 0/90/180/270. Display-only; does not touch cell/grid/fog/token data.
func set_map_rotation(map_index: int, degrees: int) -> void:
	if map_index < 0 or map_index >= maps.size():
		push_error("Session.set_map_rotation: index %d out of range" % map_index)
		return
	var normalized := ((int(round(degrees / 90.0)) % 4) + 4) % 4 * 90
	maps[map_index].rotation_degrees = normalized
	mark_dirty()
	map_rotation_changed.emit(map_index, normalized)

## Set a map's time of day (feature 031): one of TimeOfDay.NAMES. The sun does
## not move; every view tints the picture and lights its fires to match.
func set_time_of_day(map_index: int, time_of_day: String) -> void:
	if map_index < 0 or map_index >= maps.size() or not TimeOfDay.is_valid(time_of_day):
		return
	if maps[map_index].time_of_day == time_of_day:
		return
	maps[map_index].time_of_day = time_of_day
	mark_dirty()
	map_time_changed.emit(map_index, time_of_day)

## Set how a map's image sits under the GLOBAL grid (feature 017): scale is grid
## units per image pixel, offset is the image's top-left corner in grid space.
## The grid itself never moves — only the image under it does.
func set_map_alignment(map_index: int, scale: float, offset: Vector2) -> void:
	if map_index < 0 or map_index >= maps.size():
		push_error("Session.set_map_alignment: index %d out of range" % map_index)
		return
	var map := maps[map_index]
	map.map_scale = clampf(scale, MapData.MAP_SCALE_MIN, MapData.MAP_SCALE_MAX)
	map.map_offset = offset
	mark_dirty()
	map_alignment_changed.emit(map_index)

## Broadcast a transient ping at a normalized map point (feature 013). Ephemeral:
## no state is stored and the project is not marked dirty.
# --- Area (features 040, 044) ---

## The area of an attack, centred on a cell.
func set_area_at_cell(map_index: int, cell: Vector2i, metres: float) -> void:
	if map_index < 0 or map_index >= maps.size():
		return
	area = {"map_index": map_index, "metres": metres, "cells": [cell], "players_see": true}
	area_changed.emit()

## A token's range: measured from the edge of its footprint, following it.
func set_area_on_enemy(enemy: EnemyData, metres: float) -> void:
	for i in maps.size():
		if maps[i].enemies.has(enemy):
			area = {"map_index": i, "metres": metres, "enemy": enemy}
			area_changed.emit()
			return

func set_area_on_player(player: PlayerData, map_index: int, metres: float) -> void:
	if map_index < 0 or map_index >= maps.size() or not players.has(player):
		return
	area = {"map_index": map_index, "metres": metres, "player": player}
	area_changed.emit()

## Move the area by whole cells - its handle was dragged. A token's range
## leaves the token and stays where it is put down.
func move_area_by(delta: Vector2i) -> void:
	if area.is_empty() or delta == Vector2i.ZERO:
		return
	var origin := area_origin()
	if origin["cells"].is_empty():
		return
	var moved: Array = []
	for c in origin["cells"]:
		moved.append(c + delta)
	area = {"map_index": area["map_index"], "metres": area["metres"], "cells": moved,
		"players_see": origin["players_see"]}
	area_changed.emit()

func clear_area() -> void:
	if area.is_empty():
		return
	area = {}
	area_changed.emit()

## Where the area is measured from - its cells always belong to it: a range
## covers its token too (feature 046) - and whether the players may see it
## (not the range of a hidden NPC). Empty cells when there is nothing.
func area_origin() -> Dictionary:
	var out := {"cells": [], "players_see": true}
	# While a project is being replaced the area may outlive its map.
	if area.is_empty() or int(area["map_index"]) >= maps.size():
		return out
	if area.has("cells"):
		out["cells"] = area["cells"].duplicate()
		out["players_see"] = area["players_see"]
	elif area.has("enemy"):
		var enemy: EnemyData = area["enemy"]
		for dx in enemy.size:
			for dy in enemy.size:
				out["cells"].append(enemy.cell + Vector2i(dx, dy))
		out["players_see"] = not enemy.hidden
	elif area.has("player"):
		var player: PlayerData = area["player"]
		var map_id := maps[area["map_index"]].map_id
		if player.positions.has(map_id):
			out["cells"] = [player.positions[map_id]]
	return out

# --- Ruler (features 041-044) ---

## Start a ruler at `from`: on a token it measures from the token's edge, and
## the players only see it if they can see the token.
func set_ruler(map_index: int, from: Vector2i, to: Vector2i) -> void:
	if map_index < 0 or map_index >= maps.size():
		return
	var start := footprint_at(map_index, from)
	ruler = {"map_index": map_index, "from": from, "to": to,
		"origin": start["cells"] if start["token"] else [from],
		"from_token": start["token"], "players_see": start["players_see"]}
	ruler_changed.emit()

## Move the far end of the ruler, keeping where it started.
func move_ruler_end(to: Vector2i) -> void:
	if ruler.is_empty() or ruler["to"] == to:
		return
	ruler["to"] = to
	ruler_changed.emit()

## The token standing on `cell` of a map: its cells, and whether the players
## can see it. NPCs first, the last added on top, as on the map.
func footprint_at(map_index: int, cell: Vector2i) -> Dictionary:
	var out := {"token": false, "cells": [], "players_see": true}
	if map_index < 0 or map_index >= maps.size():
		return out
	var enemies := maps[map_index].enemies.duplicate()
	enemies.reverse()
	for enemy in enemies:
		if Rect2i(enemy.cell, Vector2i(enemy.size, enemy.size)).has_point(cell):
			for dx in enemy.size:
				for dy in enemy.size:
					out["cells"].append(enemy.cell + Vector2i(dx, dy))
			out["token"] = true
			out["players_see"] = not enemy.hidden
			return out
	var map_id := maps[map_index].map_id
	for player in players:
		if player.positions.get(map_id) == cell:
			out["cells"] = [cell]
			out["token"] = true
			return out
	return out

## How long the ruler is: from the nearest cell of where it started.
func ruler_metres() -> float:
	if ruler.is_empty():
		return 0.0
	var best := INF
	for c in ruler["origin"]:
		best = minf(best, AreaOfEffect.distance_m(c, ruler["to"], diagonal_rule))
	return best

func clear_ruler() -> void:
	if ruler.is_empty():
		return
	ruler = {}
	ruler_changed.emit()

func set_diagonal_rule(rule: String) -> void:
	if not AreaOfEffect.is_rule(rule) or rule == diagonal_rule:
		return
	diagonal_rule = rule
	mark_dirty()
	diagonal_rule_changed.emit()

func ping(map_index: int, norm_pos: Vector2) -> void:
	if map_index < 0 or map_index >= maps.size():
		return
	ping_placed.emit(map_index, norm_pos)

func current_map() -> MapData:
	if master_map_index < 0 or maps.is_empty():
		return null
	return maps[master_map_index]

# --- Fog of war ---

func paint_fog(map_index: int, cell: Vector2i, hidden: bool) -> void:
	if map_index < 0 or map_index >= maps.size():
		return
	var map := maps[map_index]
	if map.fog.is_hidden(cell) != hidden:
		_record_fog(map, [cell], hidden)
	map.fog.set_cell(cell, hidden)
	mark_dirty()
	fog_changed.emit(map_index, cell, hidden)

## Remember that `cells`, all of them the other way until now, become `hidden`.
## The cells of one stroke add up to one change, redrawn once when undone.
func _record_fog(map: MapData, cells: Array, hidden: bool) -> void:
	if cells.is_empty():
		return
	var ongoing: bool = history.is_open() and _fog_stroke.get("step") == history.open_id() \
		and _fog_stroke["map"] == map
	if not ongoing:
		_fog_stroke = {"step": history.open_id(), "map": map, "was": {}, "now": {}}
	for cell in cells:
		if not _fog_stroke["was"].has(cell):
			_fog_stroke["was"][cell] = not hidden
		_fog_stroke["now"][cell] = hidden
	if not ongoing:
		history.record("fog", "", map, _apply_fog.bind(map, _fog_stroke["was"]),
			_apply_fog.bind(map, _fog_stroke["now"]))

func _apply_fog(map: MapData, cells: Dictionary) -> void:
	for cell in cells:
		map.fog.set_cell(cell, cells[cell])
	mark_dirty()
	fog_rect_changed.emit(maps.find(map))

func paint_fog_rect(map_index: int, top_left: Vector2i, bottom_right: Vector2i, hidden: bool) -> void:
	if map_index < 0 or map_index >= maps.size():
		return
	var fog := maps[map_index].fog
	var changed: Array = []
	for row in range(top_left.y, bottom_right.y + 1):
		for col in range(top_left.x, bottom_right.x + 1):
			var cell := Vector2i(col, row)
			if fog.is_hidden(cell) != hidden:
				changed.append(cell)
				fog.set_cell(cell, hidden)
	_record_fog(maps[map_index], changed, hidden)
	mark_dirty()
	fog_rect_changed.emit(map_index)

func is_fog_hidden(map_index: int, cell: Vector2i) -> bool:
	if map_index < 0 or map_index >= maps.size():
		return false
	return maps[map_index].fog.is_hidden(cell)

# --- Players ---

func add_player(player: PlayerData) -> void:
	if player.token_color.a == 0.0:
		var used: Array[Color] = []
		for p in players:
			if p.token_color.a > 0.0:
				used.append(p.token_color)
		player.token_color = PlayerData.pick_color(used)
	players.append(player)
	mark_dirty()
	player_added.emit(player)
	history.record("add", player.player_name, null, remove_player.bind(player),
		_restore_player.bind(player, players.size() - 1))

func _restore_player(player: PlayerData, index: int) -> void:
	players.insert(index, player)
	mark_dirty()
	player_added.emit(player)
	# Lists append who is added: this one has them follow the order again.
	player_updated.emit(player)

func remove_player(player: PlayerData) -> void:
	var idx := players.find(player)
	if idx < 0:
		return
	players.remove_at(idx)
	mark_dirty()
	if area.get("player") == player:
		clear_area()
	player_removed.emit(player)
	history.record("remove", player.player_name, null, _restore_player.bind(player, idx),
		remove_player.bind(player))

## Notify views that a player's display attributes (e.g. name) changed so they
## refresh the affected token (feature 009).
## Feature 038: the colour of a PC's disc, changeable at any time.
func set_player_color(player: PlayerData, color: Color) -> void:
	if player.token_color == color:
		return
	player.token_color = color
	mark_dirty()
	player_updated.emit(player)

func update_player(player: PlayerData) -> void:
	mark_dirty()
	player_updated.emit(player)

func move_player(player: PlayerData, map_id: String, cell: Vector2i) -> void:
	var was: Variant = player.positions.get(map_id)
	player.positions[map_id] = cell
	mark_dirty()
	player_moved.emit(player)
	if was != cell:
		var map: MapData = null
		for candidate in maps:
			if candidate.map_id == map_id:
				map = candidate
		history.record("move", player.player_name, map,
			_take_off_map.bind(player, map_id) if was == null else move_player.bind(player, map_id, was),
			move_player.bind(player, map_id, cell))

## Undo a PC's first placement on a map.
func _take_off_map(player: PlayerData, map_id: String) -> void:
	player.positions.erase(map_id)
	mark_dirty()
	player_moved.emit(player)

# --- Enemies (feature 010) ---

## Create an enemy on a map with a name unique to that map (a " N" suffix is
## appended on duplicates for the master's own disambiguation; players never see
## enemy names). Returns the created EnemyData.
## The icon is a creation parameter rather than something set afterwards: the
## enemy has to be complete before enemy_added fires, or every listener builds
## its view of a creature that has no icon yet and never hears otherwise.
func add_enemy(map_index: int, name: String, color: Color, size := 1, icon := "", attitude := "hostile") -> EnemyData:
	if map_index < 0 or map_index >= maps.size():
		push_error("Session.add_enemy: map index %d out of range" % map_index)
		return null
	var enemy := EnemyData.new()
	enemy.name = _unique_enemy_name(map_index, name)
	enemy.color = color
	enemy.size = maxi(1, size)
	enemy.icon = icon
	enemy.attitude = attitude if Attitude.is_valid(attitude) else "hostile"
	maps[map_index].enemies.append(enemy)
	mark_dirty()
	enemy_added.emit(map_index, enemy)
	_record_added_enemy(maps[map_index], enemy)
	return enemy

func _record_added_enemy(map: MapData, enemy: EnemyData) -> void:
	history.record("add", enemy.name, map, func() -> void: remove_enemy(maps.find(map), enemy),
		_restore_enemy.bind(map, enemy, map.enemies.find(enemy)))

func _restore_enemy(map: MapData, enemy: EnemyData, index: int) -> void:
	# Another may have been given its name since.
	enemy.name = _unique_enemy_name(maps.find(map), enemy.name)
	map.enemies.insert(index, enemy)
	mark_dirty()
	enemy_added.emit(maps.find(map), enemy)

func _map_of_enemy(enemy: EnemyData) -> MapData:
	for map in maps:
		if map.enemies.has(enemy):
			return map
	return null

func remove_enemy(map_index: int, enemy: EnemyData) -> void:
	if map_index < 0 or map_index >= maps.size():
		return
	var idx := maps[map_index].enemies.find(enemy)
	if idx < 0:
		return
	maps[map_index].enemies.remove_at(idx)
	mark_dirty()
	if area.get("enemy") == enemy:
		clear_area()
	enemy_removed.emit(map_index, enemy)
	var map := maps[map_index]
	history.record("remove", enemy.name, map, _restore_enemy.bind(map, enemy, idx),
		func() -> void: remove_enemy(maps.find(map), enemy))

func move_enemy(enemy: EnemyData, cell: Vector2i) -> void:
	var was := enemy.cell
	enemy.cell = cell
	mark_dirty()
	enemy_moved.emit(enemy)
	if was != cell:
		history.record("move", enemy.name, _map_of_enemy(enemy),
			move_enemy.bind(enemy, was), move_enemy.bind(enemy, cell))

## Hide an enemy from the players, or show it (feature 028).
func set_enemy_hidden(enemy: EnemyData, hidden: bool) -> void:
	var was := enemy.hidden
	enemy.hidden = hidden
	mark_dirty()
	enemy_updated.emit(enemy)
	if was != hidden:
		history.record("hidden" if hidden else "shown", enemy.name, _map_of_enemy(enemy),
			set_enemy_hidden.bind(enemy, was), set_enemy_hidden.bind(enemy, hidden))

## Feature 037: rename an NPC. Surrounding spaces go; an empty name is ignored;
## a name another NPC on the same map already has gets numbered.
func rename_enemy(enemy: EnemyData, new_name: String) -> void:
	var trimmed := new_name.strip_edges()
	if trimmed.is_empty() or trimmed == enemy.name:
		return
	var map_index := -1
	for i in maps.size():
		if maps[i].enemies.has(enemy):
			map_index = i
	enemy.name = _unique_enemy_name(map_index, trimmed) if map_index >= 0 else trimmed
	mark_dirty()
	enemy_updated.emit(enemy)

## Feature 034: the colour of an NPC's square, changeable at any time.
func set_enemy_color(enemy: EnemyData, color: Color) -> void:
	if enemy.color == color:
		return
	enemy.color = color
	mark_dirty()
	enemy_updated.emit(enemy)

## Feature 033: hostile, neutral or ally; an unknown name is ignored.
func set_enemy_attitude(enemy: EnemyData, attitude: String) -> void:
	if not Attitude.is_valid(attitude) or enemy.attitude == attitude:
		return
	enemy.attitude = attitude
	mark_dirty()
	enemy_updated.emit(enemy)

func set_enemy_dead(enemy: EnemyData, dead: bool) -> void:
	var was := enemy.is_dead
	enemy.is_dead = dead
	mark_dirty()
	enemy_updated.emit(enemy)
	if was != dead:
		history.record("dead" if dead else "alive", enemy.name, _map_of_enemy(enemy),
			set_enemy_dead.bind(enemy, was), set_enemy_dead.bind(enemy, dead))

## Set an enemy's icon to a TokenLibrary id, or "" for none (feature 021).
func set_enemy_icon(enemy: EnemyData, icon: String) -> void:
	enemy.icon = icon
	mark_dirty()
	enemy_updated.emit(enemy)

## Set an enemy's square size in cells (feature 014), clamped to >= 1.
func set_enemy_size(enemy: EnemyData, size: int) -> void:
	enemy.size = maxi(1, size)
	mark_dirty()
	enemy_updated.emit(enemy)

## Clone an enemy on the same map (feature 015): copies color and size, is alive,
## and gets a unique numbered name so no duplicates arise. The caller repositions
## it. Returns the clone, or null if the map index or source is invalid.
func clone_enemy(map_index: int, source: EnemyData) -> EnemyData:
	if map_index < 0 or map_index >= maps.size() or source == null:
		return null
	var clone := EnemyData.new()
	clone.color = source.color
	clone.size = source.size
	clone.icon = source.icon
	clone.is_dead = false
	clone.hidden = source.hidden
	clone.attitude = source.attitude
	clone.cell = source.cell
	clone.name = _numbered_enemy_name(map_index, _strip_trailing_number(source.name))
	maps[map_index].enemies.append(clone)
	mark_dirty()
	enemy_added.emit(map_index, clone)
	_record_added_enemy(maps[map_index], clone)
	return clone

## Return the trimmed name without a trailing " <digits>" token (e.g. "Goblin 2" →
## "Goblin"); the whole name if the last space-separated token is not all digits.
func _strip_trailing_number(name: String) -> String:
	var trimmed := name.strip_edges()
	var space := trimmed.rfind(" ")
	if space > 0:
		var last := trimmed.substr(space + 1)
		if last.length() > 0 and last.is_valid_int():
			return trimmed.substr(0, space)
	return trimmed

## Smallest suffix n >= 2 such that "base n" is unused on the map. Clones are
## always numbered (they never keep the bare base), guaranteeing uniqueness.
func _numbered_enemy_name(map_index: int, base: String) -> String:
	var existing: Array[String] = []
	for e in maps[map_index].enemies:
		existing.append(e.name)
	var n := 2
	while existing.has("%s %d" % [base, n]):
		n += 1
	return "%s %d" % [base, n]

func _unique_enemy_name(map_index: int, base_name: String) -> String:
	var existing: Array[String] = []
	for e in maps[map_index].enemies:
		existing.append(e.name)
	if not existing.has(base_name):
		return base_name
	var n := 2
	while existing.has("%s %d" % [base_name, n]):
		n += 1
	return "%s %d" % [base_name, n]

# --- Dice (feature 024) ---
#
# Only public rolls pass through here: the players' screen throws them and
# reports back. A secret roll never leaves the master's window. Rolls are not
# part of the project and do not make it dirty.

func throw_public_dice(roll: DiceRoll) -> void:
	dice_thrown.emit(roll)

func clear_public_dice() -> void:
	dice_cleared.emit()

func report_dice(roll: DiceRoll) -> void:
	dice_settled.emit(roll)

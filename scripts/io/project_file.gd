class_name ProjectFile
## Handles ZIP-based .yavtt project file serialization.
##
## Save: writes project.json + copies asset files into a ZIPPacker archive.
## Load: reads project.json from a ZIPReader, reconstructs Session state.
##
## All methods are static — no instance is needed.
## Returns "" on success, an error message string on failure.

const VERSION := "1"
const TMP_DIR := "user://tmp_project_assets"

## What project.json may hold, checked before anything of it is used (feature
## 051). A field may be absent - older files lack many - but one that is there
## must have its kind: "text", "number", "flag" (true/false), "numbers" (a list
## of them), "pair" (at least two), a list [kind of its items], a dictionary of
## fields, or {"*": kind} for a dictionary with any keys. A new field read by
## load_file belongs here too.
const SHAPE := {
	"player_map_index": "number", "master_map_index": "number",
	"player_view": {"zoom": "number", "center": "numbers"},
	"maps": [{
		"id": "text", "name": "text", "map_type": "number", "rotation": "number", "image": "text",
		"align": {"scale": "number", "offset": "numbers"},
		"grid": {"cell_size_px": "number", "offset_x": "number", "offset_y": "number"},
		"master_view": {"zoom": "number", "center": "numbers"},
		"fog": ["pair"],
		"enemies": [{"id": "text", "name": "text", "color": "numbers", "cell": "pair",
			"dead": "flag", "size": "number", "hidden": "flag"}],
		"forge": {"size_cells": "numbers", "px_per_cell": "number", "features": [{
			"anchors": ["numbers"], "seed": "number", "density": "number",
			"visible": "flag", "angle": "number"}]},
	}],
	"players": [{"id": "text", "name": "text", "always_visible": "flag", "token": "text",
		"token_color": "numbers", "positions": {"*": "pair"}}],
	"audio": [{"label": "text", "volume": "number", "is_playing": "flag", "file": "text"}],
}

# --- Save ---

## Save atomically: the archive is written next to the target and only swapped
## in once it is complete.
##
## Opening the target directly truncated it on the spot, so a save that failed
## half way - one map image moved off the disk is enough - destroyed the project
## it was meant to update. Now a failure costs the new save and nothing else.
static func save(path: String, session: Node) -> String:
	return write(path, snapshot(session))

## Write a snapshot(). It touches nothing but files, so it may run on a thread
## (feature 054).
static func write(path: String, project: Dictionary) -> String:
	var tmp := path + ".tmp"
	var sizes := {}
	var err := _write_archive(tmp, project, sizes)
	if err == "":
		err = archive_problem(tmp, sizes)
	if err != "":
		DirAccess.remove_absolute(tmp)
		return err
	return _replace_file(tmp, path)

## Move a finished archive over the target, keeping the old one until the move
## has succeeded so there is never a moment with neither.
static func _replace_file(from: String, to: String) -> String:
	var backup := to + ".bak"
	var had_previous := FileAccess.file_exists(to)
	if had_previous:
		DirAccess.remove_absolute(backup)
		var keep_err := DirAccess.rename_absolute(to, backup)
		if keep_err != OK:
			DirAccess.remove_absolute(from)
			return TranslationServer.translate("Could not replace '%s': %s") % [to.get_file(), error_string(keep_err)]
	var move_err := DirAccess.rename_absolute(from, to)
	if move_err != OK:
		if had_previous:
			DirAccess.rename_absolute(backup, to)
		DirAccess.remove_absolute(from)
		return TranslationServer.translate("Could not write '%s': %s") % [to.get_file(), error_string(move_err)]
	if had_previous:
		DirAccess.remove_absolute(backup)
	return ""

## Read a finished archive back: "" when every entry of `sizes` (key -> bytes)
## is there whole, otherwise what is wrong. A full disk does not always show
## while writing, and this archive is about to replace a good one.
static func archive_problem(path: String, sizes: Dictionary) -> String:
	var reader := ZIPReader.new()
	var err := reader.open(path)
	if err != OK:
		return TranslationServer.translate("The file was not written completely (is the disk full?)")
	var problem := ""
	for key in sizes:
		if not reader.file_exists(key) or reader.read_file(key).size() != sizes[key]:
			problem = TranslationServer.translate("The file was not written completely (is the disk full?)")
			break
	reader.close()
	return problem

## Write what snapshot() took. Fills `sizes` with what was written: key -> bytes.
static func _write_archive(path: String, project: Dictionary, sizes: Dictionary) -> String:
	var packer := ZIPPacker.new()
	var err := packer.open(path)
	if err != OK:
		return TranslationServer.translate("Could not open '%s' for writing: %s") % [path, error_string(err)]
	for asset in project["assets"]:
		var write_err := _write_file_to_zip(packer, asset[1], asset[0], sizes)
		if write_err != "":
			packer.close()
			return write_err
	var json_err := _write_entry(packer, "project.json", JSON.stringify(project["json"], "\t").to_utf8_buffer(), sizes)
	var close_err := packer.close()
	if json_err == "" and close_err != OK:
		return TranslationServer.translate("ZIP write error for '%s': %s") % [path.get_file(), error_string(close_err)]
	return json_err

## The whole project as it is now, sharing nothing with the session: {json: the
## content of project.json, assets: [[key in the archive, file on disk], ...]}.
static func snapshot(session: Node) -> Dictionary:
	var assets: Array = []
	var json_dict := {
		"version": VERSION,
		"player_map_index": session.player_map_index,
		"master_map_index": session.master_map_index,
		"diagonal_rule": session.diagonal_rule,
		"player_view": {
			"zoom": session.player_zoom_factor,
			"center": [session.player_view_center.x, session.player_view_center.y],
		},
		"maps": [],
		"players": [],
		"audio": [],
	}

	# --- Maps ---
	for map in session.maps:
		var map_entry := {
			"id": map.map_id,
			"name": map.name,
			"map_type": map.map_type,
			"rotation": map.rotation_degrees,
			"time_of_day": map.time_of_day,
			"image": "",
			"align": {
				"scale": map.map_scale,
				"offset": [map.map_offset.x, map.map_offset.y],
			},
			"fog": [],
			"enemies": [],
		}
		if map.image_path != "":
			var zip_key := _asset_key("maps", map.map_id, map.image_path)
			map_entry["image"] = zip_key
			assets.append([zip_key, map.image_path])
		if map.forge != null:
			map_entry["forge"] = map.forge.to_dict()
		if map.master_zoom > 0.0:
			map_entry["master_view"] = {
				"zoom": map.master_zoom,
				"center": [map.master_center.x, map.master_center.y],
			}
		for cell in map.fog.all_hidden_cells():
			map_entry["fog"].append([cell.x, cell.y])
		for enemy in map.enemies:
			map_entry["enemies"].append({
				"id": enemy.id,
				"name": enemy.name,
				"color": [enemy.color.r, enemy.color.g, enemy.color.b],
				"cell": [enemy.cell.x, enemy.cell.y],
				"dead": enemy.is_dead,
				"size": enemy.size,
				"icon": enemy.icon,
				"hidden": enemy.hidden,
				"attitude": enemy.attitude,
			})
		json_dict["maps"].append(map_entry)

	# --- Players ---
	for player in session.players:
		var pos_dict := {}
		for map_id in player.positions:
			var cell: Vector2i = player.positions[map_id]
			pos_dict[map_id] = [cell.x, cell.y]
		var player_entry := {
			"id": player.id,
			"name": player.player_name,
			"token": "",
			"icon": player.icon,
			"always_visible": player.always_visible,
			"token_color": [player.token_color.r, player.token_color.g, player.token_color.b],
			"positions": pos_dict,
		}
		if player.token_path != "":
			var zip_key := _asset_key("tokens", player.id, player.token_path)
			player_entry["token"] = zip_key
			assets.append([zip_key, player.token_path])
		json_dict["players"].append(player_entry)

	# --- Audio ---
	for track_index in session.audio_tracks.size():
		var track: AudioTrackData = session.audio_tracks[track_index]
		var audio_entry := {
			"label": track.label,
			"file": "",
			"volume": track.volume,
			"is_playing": track.is_playing,
		}
		if track.audio_path != "":
			var zip_key := _asset_key("audio", str(track_index), track.audio_path)
			audio_entry["file"] = zip_key
			assets.append([zip_key, track.audio_path])
		json_dict["audio"].append(audio_entry)

	return {"json": json_dict, "assets": assets}

# --- Load ---

static func load_file(path: String, session: Node) -> String:
	var reader := ZIPReader.new()
	var err := reader.open(path)
	if err != OK:
		return TranslationServer.translate("Could not open '%s': %s") % [path, error_string(err)]

	# Read project.json.
	if not reader.file_exists("project.json"):
		reader.close()
		return TranslationServer.translate("Not a valid .yavtt file: missing project.json")

	var json_bytes := reader.read_file("project.json")
	var json_str := json_bytes.get_string_from_utf8()
	var json := JSON.new()
	var parse_err := json.parse(json_str)
	if parse_err != OK:
		reader.close()
		return TranslationServer.translate("Corrupt project.json: %s") % json.get_error_message()

	if not json.data is Dictionary:
		reader.close()
		return TranslationServer.translate("Corrupt project.json: %s") % type_string(typeof(json.data))
	var data: Dictionary = json.data
	var version := str(data.get("version", "?"))
	if version != VERSION:
		reader.close()
		return TranslationServer.translate("Unsupported project version '%s'") % version
	# Everything is checked before the open project is closed: from here on
	# nothing can fail half way.
	var wrong := _shape_problem(data, SHAPE, "")
	if wrong != "":
		reader.close()
		return TranslationServer.translate("Corrupt project.json: %s") % wrong

	# Ensure temp dir exists.
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TMP_DIR))

	session.new_project()
	# Feature 040; files from before it count diagonals the default way.
	# Feature 049: diagonals always alternate, whatever the file says - unless
	# the hidden choice is switched on.
	var rule := str(data.get("diagonal_rule", AreaOfEffect.DEFAULT_RULE))
	session.diagonal_rule = rule if AreaOfEffect.is_rule(rule) and FeatureFlags.diagonal_rule_choice() \
		else AreaOfEffect.DEFAULT_RULE

	# --- Maps ---
	for map_data in data.get("maps", []):
		var map := MapData.new()
		map.map_id = map_data.get("id", map.map_id)
		map.name = map_data.get("name", "Unnamed")
		map.map_type = int(map_data.get("map_type", MapData.MapType.COMBAT))
		map.rotation_degrees = int(map_data.get("rotation", 0))
		var hour := str(map_data.get("time_of_day", "day"))
		map.time_of_day = hour if TimeOfDay.is_valid(hour) else "day"
		_read_alignment(map, map_data)
		var image_key: String = map_data.get("image", "")
		if image_key != "":
			map.image_path = _extract_asset(reader, image_key)
			if map.image_path == "":
				session.missing_assets.append(map.name)
		if map_data.get("forge") is Dictionary:
			map.forge = ForgeDocument.from_dict(map_data["forge"])
		var view = map_data.get("master_view")
		if view is Dictionary and float(view.get("zoom", 0.0)) > 0.0:
			map.master_zoom = float(view["zoom"])
			var c: Array = view.get("center", [0, 0])
			if c.size() == 2:
				map.master_center = Vector2(float(c[0]), float(c[1]))
		for pair in map_data.get("fog", []):
			map.fog.set_cell(Vector2i(int(pair[0]), int(pair[1])), true)
		for enemy_dict in map_data.get("enemies", []):
			var enemy := EnemyData.new()
			enemy.id = enemy_dict.get("id", enemy.id)
			enemy.name = enemy_dict.get("name", "Enemy")
			var color_arr: Array = enemy_dict.get("color", [])
			if color_arr.size() == 3:
				enemy.color = Color(float(color_arr[0]), float(color_arr[1]), float(color_arr[2]), 1.0)
			var cell_arr: Array = enemy_dict.get("cell", [0, 0])
			enemy.cell = Vector2i(int(cell_arr[0]), int(cell_arr[1]))
			enemy.is_dead = bool(enemy_dict.get("dead", false))
			enemy.size = maxi(1, int(enemy_dict.get("size", 1)))
			enemy.icon = str(enemy_dict.get("icon", ""))
			enemy.hidden = bool(enemy_dict.get("hidden", false))
			var attitude := str(enemy_dict.get("attitude", "hostile"))
			enemy.attitude = attitude if Attitude.is_valid(attitude) else "hostile"
			map.enemies.append(enemy)
		session.maps.append(map)
		session.map_added.emit(map)

	# --- Players ---
	for player_data in data.get("players", []):
		var player := PlayerData.new()
		player.id = player_data.get("id", player.id)
		player.player_name = player_data.get("name", "Player")
		player.always_visible = player_data.get("always_visible", true)
		var token_key: String = player_data.get("token", "")
		if token_key != "":
			player.token_path = _extract_asset(reader, token_key)
			if player.token_path == "":
				session.missing_assets.append(player.player_name)
		player.icon = str(player_data.get("icon", ""))
		var color_arr: Array = player_data.get("token_color", [])
		if color_arr.size() == 3:
			player.token_color = Color(float(color_arr[0]), float(color_arr[1]), float(color_arr[2]), 1.0)
		for map_id in player_data.get("positions", {}):
			var pair: Array = player_data["positions"][map_id]
			player.positions[map_id] = Vector2i(int(pair[0]), int(pair[1]))
		session.players.append(player)
		session.player_added.emit(player)

	# --- Audio ---
	for audio_data in data.get("audio", []):
		var track := AudioTrackData.new()
		track.label = audio_data.get("label", "")
		track.volume = float(audio_data.get("volume", 0.8))
		track.is_playing = bool(audio_data.get("is_playing", false))
		var audio_key: String = audio_data.get("file", "")
		if audio_key != "":
			track.audio_path = _extract_asset(reader, audio_key)
			if track.audio_path == "":
				session.missing_assets.append(track.label)
		session.audio_tracks.append(track)

	reader.close()

	# Restore player map index via the proper method so player_map_changed is emitted.
	var pmi: int = int(data.get("player_map_index", -1))
	if pmi >= 0 and pmi < session.maps.size():
		session.set_player_map(pmi)
		# Showing the map resets the players' framing; then it is put back as it
		# was saved (feature 028). Older projects have none: the default stays.
		var player_view = data.get("player_view")
		if player_view is Dictionary:
			session.set_player_zoom(float(player_view.get("zoom", 1.0)))
			var pc: Array = player_view.get("center", [0.5, 0.5])
			if pc.size() == 2:
				session.set_player_pan(Vector2(float(pc[0]), float(pc[1])))

	# Reopen on the map the master was using; projects saved before this was
	# recorded open on the first one, as they always did.
	if not session.maps.is_empty():
		var mmi := int(data.get("master_map_index", 0))
		session.switch_master_map(mmi if mmi >= 0 and mmi < session.maps.size() else 0)

	return ""

# --- Helpers ---

## What the master is told when `names` lack their image or sound.
static func missing_message(path: String, names: PackedStringArray) -> String:
	return TranslationServer.translate("The images or sounds of these could not be read from '%s':\n\n%s\n\nAuto-save is paused, so the file stays as it is. Saving by hand keeps the project without them.") % [
		path.get_file(), "\n".join(names)]

## Where `value` departs from `shape` (see SHAPE), as "maps[0].fog[3]", or "".
static func _shape_problem(value: Variant, shape: Variant, where: String) -> String:
	if shape is Dictionary:
		if not value is Dictionary:
			return where
		for key in value:
			var kind: Variant = shape.get("*", shape.get(key))
			if kind != null:
				var problem := _shape_problem(value[key], kind, "%s.%s" % [where, key] if where != "" else str(key))
				if problem != "":
					return problem
		return ""
	if shape is Array:
		if not value is Array:
			return where
		for i in value.size():
			var problem := _shape_problem(value[i], shape[0], "%s[%d]" % [where, i])
			if problem != "":
				return problem
		return ""
	var ok := false
	match shape:
		"text": ok = value is String
		"number": ok = _is_number(value)
		"flag": ok = value is bool or _is_number(value)
		"numbers": ok = value is Array and value.all(_is_number)
		"pair": ok = value is Array and value.size() >= 2 and value.all(_is_number)
	return "" if ok else where

static func _is_number(value: Variant) -> bool:
	return value is float or value is int

static func _write_file_to_zip(packer: ZIPPacker, os_path: String, zip_key: String, sizes: Dictionary) -> String:
	var bytes := FileAccess.get_file_as_bytes(os_path)
	if bytes.is_empty() and not FileAccess.file_exists(os_path):
		return TranslationServer.translate("Asset not found: '%s'") % os_path
	return _write_entry(packer, zip_key, bytes, sizes)

static func _write_entry(packer: ZIPPacker, zip_key: String, bytes: PackedByteArray, sizes: Dictionary) -> String:
	var err := packer.start_file(zip_key)
	if err == OK:
		err = packer.write_file(bytes)
	if err == OK:
		err = packer.close_file()
	if err != OK:
		return TranslationServer.translate("ZIP write error for '%s': %s") % [zip_key, error_string(err)]
	sizes[zip_key] = bytes.size()
	return ""

## Where an asset lives inside the archive. Keyed by its owner's id, never by
## its file name alone: two maps whose images were both called "map.jpg" in
## different folders used to land on the same entry, and on reopening both maps
## showed whichever image came back first. Archives written before this used
## the bare file name, and still load, since the key is read back from the JSON.
static func _asset_key(folder: String, owner_id: String, source_path: String) -> String:
	var extension := source_path.get_extension().to_lower()
	var name := owner_id.validate_filename()
	return "%s/%s.%s" % [folder, name, extension] if extension != "" else "%s/%s" % [folder, name]

## Extract an asset into TMP_DIR. Returns its path, or "" when the archive
## lacks it or it cannot be read.
##
## The key comes from the file, which may come from anyone: it is only used to
## look the asset up, never as a path. A key such as "maps/../../x" used to
## write outside the folder. Its digest is a safe name, and different for a map
## and a token sharing a file name in an older archive.
static func _extract_asset(reader: ZIPReader, zip_key: String) -> String:
	if not reader.file_exists(zip_key):
		return ""
	var bytes := reader.read_file(zip_key)
	if bytes.is_empty():
		return ""
	var extension := zip_key.get_extension().to_lower()
	var local_path := TMP_DIR.path_join(zip_key.md5_text())
	if extension.is_valid_identifier() and extension.length() <= 8:
		local_path += "." + extension
	var f := FileAccess.open(local_path, FileAccess.WRITE)
	if f == null:
		push_warning("ProjectFile: could not extract '%s' to '%s'" % [zip_key, local_path])
		return ""
	var stored := f.store_buffer(bytes)
	f.close()
	if not stored:
		push_warning("ProjectFile: could not extract '%s' to '%s'" % [zip_key, local_path])
		return ""
	return ProjectSettings.globalize_path(local_path)

## Read a map's image alignment under the global grid (feature 017).
##
## Projects saved before 017 stored a per-map grid instead: a cell size and an
## offset expressed in IMAGE pixels. Those two numbers convert exactly into an
## alignment, because "one cell = cell_size_px image pixels starting at
## grid_offset" is the same statement as "the image is scaled by
## GRID_CELL_UNIT / cell_size_px and its top-left sits that far before the
## origin". Cell indices therefore come out unchanged 1:1, which is what lets
## fog cells, player tokens and enemies be read back verbatim.
static func _read_alignment(map: MapData, map_data: Dictionary) -> void:
	var align: Dictionary = map_data.get("align", {})
	if not align.is_empty():
		map.map_scale = float(align.get("scale", map.map_scale))
		var off: Array = align.get("offset", [])
		if off.size() == 2:
			map.map_offset = Vector2(float(off[0]), float(off[1]))
		return

	var grid: Dictionary = map_data.get("grid", {})
	if grid.is_empty():
		return  # No alignment and no legacy grid: MapData's defaults apply.
	var cell_size_px := float(grid.get("cell_size_px", MapData.DEFAULT_IMAGE_PX_PER_CELL))
	if cell_size_px <= 0.0:
		cell_size_px = MapData.DEFAULT_IMAGE_PX_PER_CELL
	map.map_scale = MapData.GRID_CELL_UNIT / cell_size_px
	var legacy_offset := Vector2(float(grid.get("offset_x", 0)), float(grid.get("offset_y", 0)))
	map.map_offset = -legacy_offset * map.map_scale

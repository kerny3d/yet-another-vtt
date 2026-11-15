class_name UvttImport
## Import a Universal VTT battlemap (feature 019).
##
## .uvtt, .dd2vtt and .df2vtt are one JSON schema under three names: what
## Dungeondraft, DungeonFog and friends export. A single file holding the map
## image as base64 next to the map's physical properties.
##
## It is an INTERCHANGE format, not a session format. It describes one finished
## map and knows nothing about who is playing on it, while a .yavtt is the
## opposite - a whole campaign's live state. So importing means taking the one
## thing the two formats genuinely share, the image and the size of its grid,
## and producing an ordinary MapData from it. NOTHING HERE CHANGES OUR OWN FILE
## FORMAT: an imported map saves, loads and edits exactly like one added by hand.
##
## The conversion that makes this worth doing at all is a single line. Universal
## VTT puts the grid first and measures everything in grid units, with
## pixels_per_grid saying how many image pixels one cell spans - which is the
## same inversion feature 017 made here. An imported map therefore arrives
## already aligned, with the master never touching a control.

const SUPPORTED_EXTENSIONS := ["uvtt", "dd2vtt", "df2vtt"]
## The folder a loaded project extracts its assets into. Writing here means a
## subsequent Save packs an imported image into the archive like any other map.
const ASSET_DIR := "user://tmp_project_assets"

## Read a Universal VTT file and build a map from it.
## Returns {"error": String, "map": MapData, "report": String}; `error` is empty
## on success, and `map` is null otherwise.
static func import_file(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _failure(TranslationServer.translate("Could not open '%s': %s") % [
			path.get_file(), error_string(FileAccess.get_open_error())])
	var text := file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return _failure(TranslationServer.translate("'%s' does not contain valid JSON.") % path.get_file())
	var data: Dictionary = parsed

	var resolution: Dictionary = data.get("resolution", {})
	var pixels_per_grid := float(resolution.get("pixels_per_grid", 0.0))
	if pixels_per_grid <= 0.0:
		return _failure(TranslationServer.translate("'resolution.pixels_per_grid' is missing: without that number there is no knowing how big a cell is."))

	var encoded := str(data.get("image", ""))
	if encoded.is_empty():
		return _failure(TranslationServer.translate("The file does not contain an embedded image."))
	var bytes := Marshalls.base64_to_raw(encoded)
	if bytes.is_empty():
		return _failure(TranslationServer.translate("The embedded image is not valid base64."))

	# The spec says PNG, but decode by trying rather than by trusting: a file
	# that carries a JPEG is still perfectly usable.
	var probe := Image.new()
	var extension := "png"
	if probe.load_png_from_buffer(bytes) != OK:
		if probe.load_jpg_from_buffer(bytes) == OK:
			extension = "jpg"
		elif probe.load_webp_from_buffer(bytes) == OK:
			extension = "webp"
		else:
			return _failure(TranslationServer.translate("The embedded image is not in a recognised format (PNG expected)."))

	var base_name := path.get_file().get_basename()
	var image_path := _write_asset(bytes, base_name, extension)
	if image_path.is_empty():
		return _failure(TranslationServer.translate("Could not write the extracted image to '%s'.") % ASSET_DIR)

	var map := MapData.new()
	map.name = base_name
	map.map_type = MapData.MapType.COMBAT
	map.image_path = image_path
	# One cell spans pixels_per_grid image pixels, and our lattice wants it to
	# span GRID_CELL_UNIT.
	map.map_scale = MapData.GRID_CELL_UNIT / pixels_per_grid
	# A Universal VTT export is cropped to whole cells, so the image's own grid
	# starts at its top-left corner: putting that corner on our origin lines the
	# two up exactly. (resolution.map_origin places the map inside the SOURCE
	# document's grid, which says nothing about where it belongs on our table,
	# and honouring a fractional one would push the image off our lattice.)
	map.map_offset = Vector2.ZERO

	return {
		"error": "",
		"map": map,
		"report": _report(data, probe.get_size(), pixels_per_grid),
	}

static func _failure(message: String) -> Dictionary:
	return {"error": message, "map": null, "report": ""}

static func _write_asset(bytes: PackedByteArray, base_name: String, extension: String) -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ASSET_DIR))
	# The timestamp keeps a second import of the same file from overwriting the
	# first, which would quietly change a map already on the table.
	var local_path := ASSET_DIR.path_join("%s_%d.%s" % [base_name, Time.get_ticks_msec(), extension])
	var out := FileAccess.open(local_path, FileAccess.WRITE)
	if out == null:
		push_error("UvttImport: could not write '%s': %s" % [
			local_path, error_string(FileAccess.get_open_error())])
		return ""
	out.store_buffer(bytes)
	out.close()
	return ProjectSettings.globalize_path(local_path)

## Say plainly what came across and what did not. A Universal VTT carries vector
## walls, doors and lights for dynamic line of sight, which is a different model
## from fog painted by hand onto cells - so those fields are read only to be
## counted, and the master is told rather than left to wonder.
static func _report(data: Dictionary, size: Vector2i, pixels_per_grid: float) -> String:
	var lines := PackedStringArray()
	lines.append(TranslationServer.translate("Image %d x %d px, %d px per cell (%.0f x %.0f cells).") % [
		size.x, size.y, int(round(pixels_per_grid)),
		round(size.x / pixels_per_grid), round(size.y / pixels_per_grid)])
	lines.append(TranslationServer.translate("Automatically aligned to the global grid."))

	var walls := int(_array(data, "line_of_sight").size() + _array(data, "objects_line_of_sight").size())
	var portals := _array(data, "portals").size()
	var lights := _array(data, "lights").size()
	var skipped := PackedStringArray()
	if walls > 0:
		skipped.append(TranslationServer.translate("%d walls") % walls)
	if portals > 0:
		skipped.append(TranslationServer.translate("%d doors") % portals)
	if lights > 0:
		skipped.append(TranslationServer.translate("%d lights") % lights)
	if not skipped.is_empty():
		lines.append(TranslationServer.translate("Ignored (dynamic visibility not supported): %s.") % ", ".join(skipped))
	return "\n".join(lines)

static func _array(data: Dictionary, key: String) -> Array:
	var value: Variant = data.get(key, [])
	return value if value is Array else []

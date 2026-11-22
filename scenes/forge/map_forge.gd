extends Control
class_name MapForge
## Map Forge (feature 018): a small top-down map drawing surface.
##
## Deliberately a SEPARATE tool from the VTT. It shares no state with Session:
## the only thing that crosses the boundary is a PNG the master exports and then
## adds to a project by hand, exactly like a map downloaded from the internet.
##
## There is no perspective and no camera here - a top-down map IS plain 2D
## drawing, so the whole tool is Polygon2D / Line2D / MultiMesh composited into a
## SubViewport, which doubles as the thing we save to disk.
##
## Since feature 025 a drawing becomes a map of the project directly: "Add to
## project" hands the master window the document and a rendered image, and a
## map drawn here reopens here to be edited ("Update map"). The PNG export
## stays, for maps meant to leave the app.
##
## THE DOCUMENT is a list of ForgeFeature in drawing order, and every one of them
## stays editable for as long as it exists. Clicking corners and painting
## freehand are two ways of producing the same thing - a ring of anchors - so how
## a shape was drawn never limits what can be done to it later. Each edit
## rebuilds the board from those anchors, which means there is exactly one code
## path producing what you see and what you export.

const CANVAS_SIZE := Vector2i(1400, 1000)
## Working space around the map. Shapes are free to extend past the map edge -
## that is how you fill right up to the last pixel instead of stopping short of
## it - but a shape can only be drawn where the mouse is heard, so the drawing
## surface has to reach beyond the map for that freedom to be usable at all.
const CANVAS_MARGIN := 240.0
const NOISE_FREQUENCY := 0.006
## How close the mouse must be to grab a handle or land on an edge.
const HANDLE_RADIUS := 9.0
const EDGE_GRAB := 10.0
## Distance the mouse must travel before a painted stroke records another point.
const PAINT_STEP := 6.0
## The widest contour step of a slope in the relief, in drawing pixels: the
## blur that smooths the steps away spans about as much.
const RELIEF_STEP_MAX := 14.0

@onready var _holder: Control = $VBox/CanvasScroll/CanvasHolder
@onready var _canvas_container: SubViewportContainer = $VBox/CanvasScroll/CanvasHolder/CanvasContainer
@onready var _viewport: SubViewport = $VBox/CanvasScroll/CanvasHolder/CanvasContainer/Canvas
@onready var _board: Node2D = $VBox/CanvasScroll/CanvasHolder/CanvasContainer/Canvas/Board
@onready var _overlay: Control = $VBox/CanvasScroll/CanvasHolder/Overlay
@onready var _terrain_option: OptionButton = $VBox/Toolbar/TerrainOption
@onready var _close_btn: Button = $VBox/Toolbar/CloseShapeButton
@onready var _undo_btn: Button = $VBox/Toolbar/UndoButton
@onready var _clear_btn: Button = $VBox/Toolbar/ClearButton
@onready var _radius_spin: SpinBox = $VBox/Toolbar/RadiusSpin
@onready var _seed_spin: SpinBox = $VBox/Toolbar/SeedSpin
@onready var _export_btn: Button = $VBox/Toolbar/ExportButton
@onready var _save_btn: Button = $VBox/Toolbar/SaveButton
@onready var _selection_label: Label = $VBox/SelectionBar/SelectionLabel
@onready var _area_seed_spin: SpinBox = $VBox/SelectionBar/AreaSeedSpin
@onready var _density_spin: SpinBox = $VBox/SelectionBar/DensitySpin
@onready var _delete_btn: Button = $VBox/SelectionBar/DeleteButton
@onready var _hint: Label = $VBox/HintLabel
@onready var _export_dialog: FileDialog = $ExportDialog

## The master pressed "Add to project" / "Update map" (feature 025). Whoever
## owns this window takes document() and render_image() from here.
signal save_requested

var _features: Array[ForgeFeature] = []
## True once the drawing belongs to a map of the project: saving updates it.
var editing_map := false :
	set(value):
		editing_map = value
		if _save_btn != null:
			_retranslate_save_button()
## The document as last saved, to tell whether there is anything to lose.
var _saved_snapshot := ""
var _selected_index := -1

## Outline being clicked out with the area/path tool, not yet committed.
var _draft := PackedVector2Array()

## Freehand stroke in progress. Only the overlay follows it while the mouse is
## down; the board is rebuilt once, on release, because regenerating every
## scatter on every mouse motion would be pointless work.
var _painting := false
var _paint_path := PackedVector2Array()

var _drag_anchor := -1
var _cursor := Vector2.ZERO
var _cursor_on := false

## The look every map is rendered with (feature 026). The board is drawn in
## drawing coordinates (CANVAS_SIZE) but rendered at the style's resolution:
## the board node is scaled up inside the viewport and the viewport shown
## scaled down, so what the master sees is exactly what gets saved.
var _style := ForgeStyle.current()
var _render_scale := 1.0
var _materials := {}
var _edge_noise: Texture2D = null
## Every stroke of the map as [points, half width, key], for props to keep off
## and for bridges to find where roads cross rivers.
var _clear_paths: Array = []
## Outlines of the areas drawn after the one being built: its props keep out.
var _covering: Array = []
## The relief: a float viewport of heights (ForgeStyle.relief_value), one texel
## per drawing pixel, painted by every shape that rises or sinks.
var _relief: SubViewport = null
var _relief_board: Node2D = null
## The same, smoothed: what the terrain and the shadows read.
var _relief_smooth: SubViewport = null
## Trees, rocks, reeds: over every terrain, so no ground drawn later slices a
## crown in half. Added to the board last.
var _props_layer: Node2D = null

var _noise := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _syncing := false

func _ready() -> void:
	# One source of truth for the margin: the holder is the map plus a working
	# border on every side, with the map itself inset into the middle of it.
	var margin := Vector2(CANVAS_MARGIN, CANVAS_MARGIN)
	_holder.custom_minimum_size = Vector2(CANVAS_SIZE) + margin * 2.0
	_holder.size = _holder.custom_minimum_size
	_canvas_container.position = margin
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_render_scale = _style.px_per_cell / float(ForgeDocument.DEFAULT_PX_PER_CELL)
	_viewport.size = Vector2i((Vector2(CANVAS_SIZE) * _render_scale).round())
	_board.scale = Vector2(_render_scale, _render_scale)
	_canvas_container.stretch = false
	_canvas_container.size = Vector2(_viewport.size)
	_canvas_container.scale = Vector2.ONE / _render_scale
	_edge_noise = _make_edge_noise()
	_make_relief()
	_add_relief_shadow()
	_add_grade()
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_noise.frequency = NOISE_FREQUENCY

	_populate_tools()
	_overlay.gui_input.connect(_on_canvas_input)
	_overlay.draw.connect(_draw_overlay)
	_overlay.mouse_exited.connect(_on_canvas_exited)
	_close_btn.pressed.connect(_commit_draft)
	_undo_btn.pressed.connect(_undo)
	_clear_btn.pressed.connect(_clear)
	_export_btn.pressed.connect(func() -> void: _export_dialog.popup_centered_ratio(0.6))
	_export_dialog.file_selected.connect(_export_png)
	_save_btn.pressed.connect(func() -> void: save_requested.emit())
	_retranslate_save_button()
	_area_seed_spin.value_changed.connect(_on_selection_edited)
	_density_spin.value_changed.connect(_on_selection_edited)
	_delete_btn.pressed.connect(_delete_selected)
	_select(-1)
	_rebuild()
	_saved_snapshot = _snapshot()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _save_btn != null:
		_retranslate_save_button()

func _retranslate_save_button() -> void:
	_save_btn.text = tr("Update map") if editing_map else tr("Add to project")

# --- The drawing as a map of the project (feature 025) -------------------------

## Start editing this drawing (a copy: nothing reaches the project until saved).
func open_document(document: ForgeDocument) -> void:
	_features = document.features.duplicate()
	_draft = PackedVector2Array()
	_select(-1)
	_rebuild()
	_saved_snapshot = _snapshot()

## The drawing as it is now, detached from the board.
func document() -> ForgeDocument:
	var doc := ForgeDocument.new()
	doc.features = _features.duplicate()
	return doc.duplicate_document()

func is_modified() -> bool:
	return _snapshot() != _saved_snapshot

## Called once the project holds what is on the board.
func mark_saved(message: String) -> void:
	_saved_snapshot = _snapshot()
	_hint.text = message

func _snapshot() -> String:
	var doc := ForgeDocument.new()
	doc.features = _features
	return JSON.stringify(doc.to_dict())

## The map exactly as exported, without the editing aids.
func render_image() -> Image:
	_overlay.visible = false
	await RenderingServer.frame_post_draw
	var image := _viewport.get_texture().get_image()
	_overlay.visible = true
	return image

func _populate_tools() -> void:
	# Selection comes first: it is the tool the master returns to between edits.
	_terrain_option.add_item(tr("Select / Edit"))
	_terrain_option.set_item_metadata(0, {"mode": "select", "key": ""})
	for key in ForgePalette.regions():
		_terrain_option.add_item(tr("Area: %s") % _palette_label(ForgePalette.regions(), key))
		_terrain_option.set_item_metadata(_terrain_option.item_count - 1, {"mode": "area", "key": key})
	for key in ForgePalette.regions():
		_terrain_option.add_item(tr("Brush: %s") % _palette_label(ForgePalette.regions(), key))
		_terrain_option.set_item_metadata(_terrain_option.item_count - 1, {"mode": "brush", "key": key})
	for key in ForgePalette.paths():
		_terrain_option.add_item(tr("Stroke: %s") % _palette_label(ForgePalette.paths(), key))
		_terrain_option.set_item_metadata(_terrain_option.item_count - 1, {"mode": "path", "key": key})
	_terrain_option.select(0)
	_terrain_option.item_selected.connect(func(_i: int) -> void:
		# Switching tool abandons a half-drawn outline rather than committing it
		# to the wrong terrain.
		_draft = PackedVector2Array()
		_refresh_hint()
		_overlay.queue_redraw())

func _tool() -> Dictionary:
	var idx := _terrain_option.selected
	if idx < 0:
		return {"mode": "select", "key": ""}
	return _terrain_option.get_item_metadata(idx)

func _tool_mode() -> String:
	return str(_tool()["mode"])

func _selected() -> ForgeFeature:
	if _selected_index < 0 or _selected_index >= _features.size():
		return null
	return _features[_selected_index]

# --- Input -------------------------------------------------------------------

## Overlay coordinates run from -CANVAS_MARGIN to the map size plus the margin;
## subtracting it once here means everything downstream works in map coordinates,
## where negative and past-the-edge are perfectly ordinary values.
func _to_canvas(position: Vector2) -> Vector2:
	return position - Vector2(CANVAS_MARGIN, CANVAS_MARGIN)

func _on_canvas_input(event: InputEvent) -> void:
	var mode := _tool_mode()

	if event is InputEventMouseMotion:
		_cursor = _to_canvas((event as InputEventMouseMotion).position)
		_cursor_on = true
		# A button released outside the window never comes back as a release
		# here, which would otherwise leave a handle stuck to the mouse.
		if (_drag_anchor >= 0 or _painting) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_drag_anchor = -1
			if _painting:
				_painting = false
				_commit_stroke()
			_overlay.queue_redraw()
			return
		if _drag_anchor >= 0:
			_move_anchor(_cursor)
		elif _painting:
			_extend_stroke(_cursor)
		_overlay.queue_redraw()
		return

	if not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	var at := _to_canvas(mb.position)
	_cursor = at

	if mb.button_index == MOUSE_BUTTON_LEFT:
		if mode == "select":
			if mb.pressed:
				if mb.double_click:
					_insert_anchor(at)
				else:
					_press_select(at)
			else:
				_drag_anchor = -1
		elif mode == "brush":
			if mb.pressed:
				_painting = true
				_paint_path = PackedVector2Array([at])
			else:
				_painting = false
				_commit_stroke()
		elif mb.pressed:
			_draft.append(at)
			_refresh_hint()
		_overlay.queue_redraw()

	elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
		if mode == "select":
			_remove_anchor(at)
		else:
			_commit_draft()

func _on_canvas_exited() -> void:
	_cursor_on = false
	_overlay.queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	var ke := event as InputEventKey
	if ke == null or not ke.pressed:
		return
	if ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER:
		_commit_draft()
		accept_event()
	elif ke.keycode == KEY_ESCAPE:
		if not _draft.is_empty():
			_draft = PackedVector2Array()
		else:
			_select(-1)
		_refresh_hint()
		_overlay.queue_redraw()
		accept_event()
	elif ke.keycode == KEY_DELETE and _selected() != null and _draft.is_empty():
		_delete_selected()
		accept_event()

# --- Clicked outlines (area / path tools) ------------------------------------

func _commit_draft() -> void:
	var tool_ := _tool()
	var mode := str(tool_["mode"])
	if mode != "area" and mode != "path":
		return
	var feature := ForgeFeature.make(mode, str(tool_["key"]), _draft, int(_seed_spin.value))
	if _draft.size() < feature.min_anchors():
		_refresh_hint()
		return
	_features.append(feature)
	_draft = PackedVector2Array()
	_select(_features.size() - 1)
	_rebuild()

# --- Freehand painting -------------------------------------------------------

func _extend_stroke(at: Vector2) -> void:
	if _paint_path.is_empty() or at.distance_to(_paint_path[_paint_path.size() - 1]) >= PAINT_STEP:
		_paint_path.append(at)

## Turn the painted stroke into an editable area.
##
## The stroke is the path swept by a disc, so offsetting the polyline by the
## brush radius gives exactly the shape that was painted. That hull has hundreds
## of vertices, which would be useless as handles, so it is simplified down to
## the points that actually carry the shape.
func _commit_stroke() -> void:
	var radius := float(_radius_spin.value)
	var hull := ForgeGeometry.stroke_hull(_paint_path, radius)
	_paint_path = PackedVector2Array()
	if hull.size() < 3:
		return
	var key := str(_tool()["key"])
	var epsilon := maxf(6.0, radius * 0.35)

	# Painting over an area of the same terrain extends it, instead of stacking a
	# second one on top with a seam down the middle.
	for i in _features.size():
		var existing := _features[i]
		if existing.mode != "area" or existing.key != key:
			continue
		var merged := ForgeGeometry.union_rings(existing.outline(), hull)
		if merged.is_empty():
			continue
		existing.anchors = ForgeGeometry.simplify(merged, epsilon)
		_select(i)
		_rebuild()
		return

	var simplified := ForgeGeometry.simplify(hull, epsilon)
	if simplified.size() < 3:
		return
	_features.append(ForgeFeature.make("area", key, simplified, int(_seed_spin.value)))
	_select(_features.size() - 1)
	_rebuild()

# --- Selection and anchor editing --------------------------------------------

func _press_select(at: Vector2) -> void:
	# Grabbing a handle of what is already selected beats re-picking, so a handle
	# lying over another shape stays reachable.
	var current := _selected()
	if current != null:
		var anchor := current.anchor_at(at, HANDLE_RADIUS)
		if anchor >= 0:
			_drag_anchor = anchor
			return
	# Topmost first: pick what the master can actually see at that point.
	for i in range(_features.size() - 1, -1, -1):
		if _features[i].contains(at, _path_width(_features[i])):
			_select(i)
			return
	_select(-1)

func _move_anchor(to: Vector2) -> void:
	var feature := _selected()
	if feature == null or _drag_anchor < 0 or _drag_anchor >= feature.anchors.size():
		return
	feature.anchors[_drag_anchor] = to
	_rebuild()

func _insert_anchor(at: Vector2) -> void:
	var feature := _selected()
	if feature == null:
		return
	var index := feature.edge_insert_index(at, EDGE_GRAB)
	if index < 0:
		return
	feature.insert_anchor(index, at)
	_rebuild()

func _remove_anchor(at: Vector2) -> void:
	var feature := _selected()
	if feature == null:
		return
	var index := feature.anchor_at(at, HANDLE_RADIUS)
	if index < 0 or feature.anchors.size() <= feature.min_anchors():
		return
	feature.remove_anchor(index)
	_rebuild()

func _select(index: int) -> void:
	_selected_index = index
	_drag_anchor = -1
	_sync_selection_controls()

func _delete_selected() -> void:
	if _selected_index < 0 or _selected_index >= _features.size():
		return
	_features.remove_at(_selected_index)
	_select(-1)
	_rebuild()

func _sync_selection_controls() -> void:
	var feature := _selected()
	var has := feature != null
	var is_area: bool = has and feature.mode == "area"
	_area_seed_spin.editable = has
	_density_spin.editable = is_area
	_delete_btn.disabled = not has
	if not has:
		_selection_label.text = tr("nothing selected")
		return
	_selection_label.text = tr("%s · %d anchors") % [_label_of(feature), feature.anchors.size()]
	# Writing the widgets back must not look like the master editing them.
	_syncing = true
	_area_seed_spin.set_value_no_signal(feature.seed)
	_density_spin.set_value_no_signal(feature.density)
	_syncing = false

func _on_selection_edited(_value: float) -> void:
	var feature := _selected()
	if feature == null or _syncing:
		return
	feature.seed = int(_area_seed_spin.value)
	feature.density = float(_density_spin.value)
	_rebuild()

func _label_of(feature: ForgeFeature) -> String:
	var table: Dictionary = ForgePalette.regions() if feature.mode == "area" else ForgePalette.paths()
	var cfg: Dictionary = table.get(feature.key, {})
	var label_text := tr(str(cfg.get("label", feature.key)))
	return tr("Area: %s") % label_text if feature.mode == "area" else tr("Stroke: %s") % label_text

## A palette entry's name, in the interface language (feature 023).
func _palette_label(table: Dictionary, key: String) -> String:
	return tr(str(table[key]["label"]))

func _path_width(feature: ForgeFeature) -> float:
	if feature.mode != "path":
		return 0.0
	var cfg: Dictionary = ForgePalette.paths().get(feature.key, {})
	return float(cfg.get("width", 20.0))

# --- History -----------------------------------------------------------------

func _undo() -> void:
	if not _draft.is_empty():
		_draft = PackedVector2Array()
	elif not _features.is_empty():
		_features.pop_back()
		_select(-1)
	_rebuild()

func _clear() -> void:
	_features.clear()
	_draft = PackedVector2Array()
	_select(-1)
	_rebuild()

# --- Rendering ---------------------------------------------------------------

func _rebuild() -> void:
	for child in _board.get_children():
		child.queue_free()
	for child in _relief_board.get_children():
		child.queue_free()
	var plain := Polygon2D.new()
	plain.polygon = PackedVector2Array([Vector2(-8, -8), Vector2(CANVAS_SIZE.x + 8, -8),
		Vector2(CANVAS_SIZE) + Vector2(8, 8), Vector2(-8, CANVAS_SIZE.y + 8)])
	var level := ForgeStyle.relief_value(0.0)
	plain.color = Color(level, level, level, 1.0)
	_relief_board.add_child(plain)
	_board.add_child(_make_ground())
	_clear_paths.clear()
	for feature in _features:
		if feature.mode == "path":
			_build_banks(feature)
			var cfg: Dictionary = ForgePalette.paths().get(feature.key, {})
			if not cfg.is_empty() and feature.anchors.size() >= 2:
				_noise.seed = feature.seed
				_clear_paths.append([ForgeGeometry.wobble_polyline(
					feature.outline(), _noise, float(cfg["wobble"])), float(cfg["width"]) * 0.5,
					feature.key])
	_covering.clear()
	_strew_clutter()
	_props_layer = Node2D.new()
	for index in _features.size():
		var feature: ForgeFeature = _features[index]
		if not feature.visible:
			continue
		_covering.clear()
		for later in range(index + 1, _features.size()):
			if _features[later].mode == "area" and _features[later].visible 					and _features[later].anchors.size() >= 3:
				_covering.append(_features[later].outline())
		# Each object carries its own seed, so re-rolling one wood leaves every
		# other shape on the board exactly as it was.
		_noise.seed = feature.seed
		_rng.seed = feature.seed
		if feature.mode == "area":
			_build_area(feature)
		else:
			_build_path(feature)
	_build_bridges()
	_board.add_child(_props_layer)
	_refresh_hint()
	_overlay.queue_redraw()

## The style's small stones, over the whole map: the same ones on every redraw.
func _strew_clutter() -> void:
	var files: Array = _style.clutter.get("props", [])
	if files.is_empty():
		return
	_noise.seed = 2026
	_rng.seed = 2026
	var field := PackedVector2Array([Vector2.ZERO, Vector2(CANVAS_SIZE.x, 0),
		Vector2(CANVAS_SIZE), Vector2(0, CANVAS_SIZE.y)])
	var places := ForgeGeometry.scatter(field, float(_style.clutter["spacing"]), 0.0,
		_style.clutter["scale"], files.size(), _noise, _rng)
	# Under everything drawn later: a lake or a road covers its stones.
	_add_props(files, places, float(_style.clutter["height"]), Color.WHITE, _board)

func _make_ground() -> Polygon2D:
	var poly := Polygon2D.new()
	poly.polygon = PackedVector2Array([
		Vector2(-8, -8), Vector2(CANVAS_SIZE.x + 8, -8),
		Vector2(CANVAS_SIZE) + Vector2(8, 8), Vector2(-8, CANVAS_SIZE.y + 8)])
	poly.material = _terrain_material(_style.ground)
	return poly

# --- The style (feature 026) ---------------------------------------------------

## One shader material per terrain, shared by every shape of that terrain.
func _terrain_material(key: String, stroke := false) -> ShaderMaterial:
	var cache_key := key + ("|stroke" if stroke else "")
	if _materials.has(cache_key):
		return _materials[cache_key]
	var look := _style.look(key)
	if bool(look.get("water", false)):
		_materials[cache_key] = _water_material(look, stroke)
		return _materials[cache_key]
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scenes/forge/forge_terrain.gdshader")
	mat.set_shader_parameter("albedo_tex", load(str(look["albedo"])))
	mat.set_shader_parameter("normal_tex", load(str(look["normal"])))
	var variation := str(look.get("variation", ""))
	if variation != "":
		mat.set_shader_parameter("variation_tex", load(variation))
	mat.set_shader_parameter("variation_amount", float(look.get("variation_amount", 0.0)) if variation != "" else 0.0)
	mat.set_shader_parameter("variation_patch", float(look.get("variation_patch", 900.0)))
	mat.set_shader_parameter("noise_tex", _edge_noise)
	mat.set_shader_parameter("tex_scale", float(look["scale"]))
	mat.set_shader_parameter("tint", look["tint"])
	mat.set_shader_parameter("saturation", float(look["saturation"]))
	mat.set_shader_parameter("relief_tex", _relief_smooth.get_texture())
	mat.set_shader_parameter("has_relief", true)
	mat.set_shader_parameter("relief_texel", Vector2.ONE / Vector2(CANVAS_SIZE))
	mat.set_shader_parameter("relief_step", _render_scale)
	mat.set_shader_parameter("relief_unit", ForgeStyle.RELIEF_UNIT)
	mat.set_shader_parameter("slope_light", _style.slope_light)
	mat.set_shader_parameter("relief", float(look["relief"]))
	mat.set_shader_parameter("light_dir", _style.light_direction())
	mat.set_shader_parameter("ragged", float(look["ragged"]))
	mat.set_shader_parameter("across_stroke", stroke)
	_materials[cache_key] = mat
	return mat

func _water_material(look: Dictionary, stroke: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scenes/forge/forge_water.gdshader")
	mat.set_shader_parameter("bed_tex", load(str(look["albedo"])))
	mat.set_shader_parameter("bed_normal_tex", load(str(look["normal"])))
	mat.set_shader_parameter("noise_tex", _edge_noise)
	mat.set_shader_parameter("tex_scale", float(look["scale"]))
	mat.set_shader_parameter("bed_tint", look["tint"])
	mat.set_shader_parameter("shallow", look["shallow"])
	mat.set_shader_parameter("deep", look["deep"])
	mat.set_shader_parameter("depth_px", float(look["depth"]))
	mat.set_shader_parameter("clarity", float(look["clarity"]))
	mat.set_shader_parameter("sky_sheen", float(look["sky_sheen"]))
	mat.set_shader_parameter("glint", float(look["glint"]))
	mat.set_shader_parameter("light_dir", _style.light_direction())
	mat.set_shader_parameter("ragged", float(look["ragged"]))
	mat.set_shader_parameter("across_stroke", stroke)
	return mat

## Seamless map-space noise for ragged blends and variation patches.
func _make_edge_noise() -> Texture2D:
	var fnl := FastNoiseLite.new()
	fnl.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fnl.fractal_octaves = 3
	fnl.frequency = 0.012
	fnl.seed = 2026
	var image := fnl.get_seamless_image(512, 512)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

## The colour grade, over the whole board and under nothing.
func _add_grade() -> void:
	var rect := ColorRect.new()
	rect.size = Vector2(_viewport.size)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scenes/forge/forge_grade.gdshader")
	for param in _style.grade:
		mat.set_shader_parameter(param, float(_style.grade[param]))
	rect.material = mat
	_viewport.add_child(rect)

## Water measures its depth as the distance from the shore, which the canvas
## signed distance field provides for every occluder: so each lake is one.
func _add_depth_source(ring: PackedVector2Array) -> void:
	var shape := OccluderPolygon2D.new()
	shape.polygon = ring
	shape.cull_mode = OccluderPolygon2D.CULL_DISABLED
	var occluder := LightOccluder2D.new()
	occluder.occluder = shape
	occluder.sdf_collision = true
	_board.add_child(occluder)

## The relief, rendered off screen: heights as floats, read by the terrain
## (slopes) and by the shadow pass.
func _make_relief() -> void:
	_relief = SubViewport.new()
	_relief.name = "Relief"
	_relief.size = CANVAS_SIZE
	_relief.use_hdr_2d = true
	_relief.disable_3d = true
	_relief.transparent_bg = false
	_relief.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_relief_board = Node2D.new()
	_relief.add_child(_relief_board)
	add_child(_relief)
	var across := _blur_pass("ReliefAcross", _relief.get_texture(), Vector2(1, 0))
	_relief_smooth = _blur_pass("ReliefSmooth", across.get_texture(), Vector2(0, 1))

## One pass of the relief's blur, into a viewport of its own.
func _blur_pass(pass_name: String, source: Texture2D, direction: Vector2) -> SubViewport:
	var pass_viewport := SubViewport.new()
	pass_viewport.name = pass_name
	pass_viewport.size = CANVAS_SIZE
	pass_viewport.use_hdr_2d = true
	pass_viewport.disable_3d = true
	pass_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var rect := ColorRect.new()
	rect.size = Vector2(CANVAS_SIZE)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scenes/forge/forge_relief_blur.gdshader")
	mat.set_shader_parameter("relief_tex", source)
	mat.set_shader_parameter("direction", direction)
	mat.set_shader_parameter("sigma", RELIEF_STEP_MAX * 0.45)
	rect.material = mat
	pass_viewport.add_child(rect)
	add_child(pass_viewport)
	return pass_viewport

## The shadows of the relief, over the whole board and under the grade.
func _add_relief_shadow() -> void:
	var rect := ColorRect.new()
	rect.name = "ReliefShadow"
	rect.size = Vector2(_viewport.size)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scenes/forge/forge_relief_shadow.gdshader")
	mat.set_shader_parameter("relief_tex", _relief_smooth.get_texture())
	mat.set_shader_parameter("light_dir", _style.light_direction())
	mat.set_shader_parameter("opacity", _style.relief_shadow)
	mat.set_shader_parameter("relief_unit", ForgeStyle.RELIEF_UNIT)
	mat.set_shader_parameter("map_px", Vector2(_viewport.size))
	rect.material = mat
	_viewport.add_child(rect)

func _relief_material(delta: float, rugged := 0.0, crag_scale := 260.0, ridged := true,
		stroke := false) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scenes/forge/forge_relief.gdshader")
	mat.set_shader_parameter("noise_tex", _edge_noise)
	mat.set_shader_parameter("delta", delta)
	mat.set_shader_parameter("rugged", rugged)
	mat.set_shader_parameter("crag_scale", crag_scale)
	mat.set_shader_parameter("ridged", ridged)
	mat.set_shader_parameter("across_stroke", stroke)
	return mat

## A shape's height in the relief: a slope `rise_spread` wide across its
## border, as a stack of sharp contour steps - each one the border moved in or
## out, exactly, by Clipper - that the blur pass turns into a smooth slope.
## Eased, so it starts and ends gently; then the crags on top.
func _lay_relief(ring: PackedVector2Array, look: Dictionary) -> void:
	var rise := float(look["rise"]) / ForgeStyle.RELIEF_UNIT
	var spread := float(look["rise_spread"]) / _render_scale
	var steps := maxi(1, int(ceil(spread / RELIEF_STEP_MAX)))
	for k in steps:
		# From the foot (outside the border) to the top (inside it).
		var at := spread * 0.5 - (k + 0.5) * spread / steps
		var share := smoothstep(0.0, 1.0, float(k + 1) / steps) - smoothstep(0.0, 1.0, float(k) / steps)
		_relief_step(ring, at, _relief_material(rise * share))
	var rugged := float(look["rugged"]) * absf(rise)
	if rugged > 0.0:
		var smooth := float(look["rise"]) < 120.0
		_relief_step(ring, -spread * 0.5,
			_relief_material(0.0, rugged, 700.0 if smooth else 260.0, not smooth))

func _relief_step(ring: PackedVector2Array, at: float, mat: ShaderMaterial) -> void:
	for contour in ForgeGeometry.offset_closed(ring, at):
		var poly := Polygon2D.new()
		poly.polygon = contour
		poly.material = mat
		_relief_board.add_child(poly)

func _strip_mesh(strip: Dictionary) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = strip["points"]
	arrays[Mesh.ARRAY_COLOR] = strip["colors"]
	arrays[Mesh.ARRAY_INDEX] = strip["indices"]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
		Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	return mesh

## A terrain laid over a ring: solid inside, blending out across its border.
func _lay_terrain(ring: PackedVector2Array, key: String) -> void:
	var look := _style.look(key)
	var feather := float(look["feather"]) / _render_scale
	# The fill reaches well under the band's inner half, where the band is still
	# nearly opaque, so the two meet without a gap even where the band's edge
	# strays from an exact inset.
	for filled in ForgeGeometry.offset_closed(ring, -feather * 0.35):
		var poly := Polygon2D.new()
		poly.polygon = filled
		poly.material = _terrain_material(key)
		_board.add_child(poly)
	var strip := ForgeGeometry.feather_strip(ring, feather)
	if (strip["indices"] as PackedInt32Array).is_empty():
		return
	var band := MeshInstance2D.new()
	band.mesh = _strip_mesh(strip)
	band.material = _terrain_material(key)
	_board.add_child(band)

func _build_area(feature: ForgeFeature) -> void:
	var cfg: Dictionary = ForgePalette.regions().get(feature.key, {})
	if cfg.is_empty():
		return
	var shape := feature.outline()
	if shape.size() < 3:
		return
	# The outline is never filled as drawn: noise pushes it in and out so the
	# region gets a natural edge instead of the master's straight segments.
	var edge := ForgeGeometry.perturb_closed(shape, _noise, float(cfg["edge"]))
	# An outline dragged across itself, or pinched shut by the perturbation, is
	# untangled into simple rings first - otherwise the scatter's point test sees
	# the crossing lobes cancel and the region comes out nearly bare.
	var rings := ForgeGeometry.simple_rings(edge)
	if rings.is_empty():
		return

	# Some terrains are ringed by another first: wet sand around a lake.
	var look := _style.look(feature.key)
	var shore := str(look.get("shore", ""))
	if shore != "":
		var reach := float(look.get("shore_width", 0.0)) / _render_scale
		for ring in rings:
			for wide in ForgeGeometry.offset_closed(ring, reach):
				_lay_terrain(wide, shore)
	for ring in rings:
		if bool(look["paint"]):
			_lay_terrain(ring, feature.key)
		if bool(look.get("water", false)):
			_add_depth_source(ring)
		if float(look["rise"]) != 0.0:
			_lay_relief(ring, look)

	var edge_props: Array = look["edge_props"]
	if not edge_props.is_empty():
		var reach: Array = look["edge_reach"]
		var along: Array = []
		for ring in rings:
			along.append_array(ForgeGeometry.along_edge(ring, float(look["edge_spacing"]),
				float(reach[0]), float(reach[1]), look["edge_scale"], edge_props.size(),
				_noise, _rng))
		_add_props(edge_props, along, float(look["edge_height"]))
	var props: Array = look.get("props", [])
	if props.is_empty():
		return
	# Denser means closer together, which is the direction the word points in.
	var spacing := maxf(6.0, float(look["prop_spacing"]) / maxf(feature.density, 0.05))
	var places: Array = []
	for ring in rings:
		places.append_array(ForgeGeometry.scatter(
			ring, spacing, float(look["prop_fringe"]),
			look["prop_scale"], props.size(), _noise, _rng))
	_add_props(props, places, float(look["prop_height"]), look["prop_tint"])

## The props of one shape: their shadows first, all in one CanvasGroup so that
## overlapping shadows do not darken twice, then the props.
##
## One MultiMesh per picture: thousands of trees in a handful of draw calls.
## Pictures are drawn at the map's resolution, one pixel for one pixel at scale 1.
func _add_props(files: Array, places: Array, height: float, tint := Color.WHITE,
		layer: Node = null) -> void:
	if layer == null:
		layer = _props_layer
	var by_picture := {}
	for place in places:
		by_picture.get_or_add(place.stamp, []).append(place)
	var shadows := CanvasGroup.new()
	shadows.self_modulate = Color(1.0, 1.0, 1.0, _style.shadow_opacity)
	layer.add_child(shadows)
	var shadow_material := ShaderMaterial.new()
	shadow_material.shader = preload("res://scenes/forge/forge_shadow.gdshader")
	shadow_material.set_shader_parameter("blur", _style.shadow_blur)
	for index in by_picture:
		var file := ForgeStyle.PROPS_DIR + str(files[index])
		if not ResourceLoader.exists(file):
			continue
		var texture: Texture2D = load(file)
		var size := texture.get_size() / _render_scale
		# Props keep off roads and rivers, but a crown may overhang them a bit.
		var list: Array = by_picture[index].filter(func(place) -> bool:
			return ForgeGeometry.outside_all(place.position, _covering) 				and ForgeGeometry.clear_of(place.position, _clear_paths, size.x * 0.2 * place.scale))
		if list.is_empty():
			continue
		var mesh := _quad_mesh(size)
		var cast := MultiMesh.new()
		cast.transform_format = MultiMesh.TRANSFORM_2D
		cast.use_colors = true
		cast.mesh = mesh
		# Twice per prop: the shadow thrown away from the sun, and a softer
		# shade right round it where it meets the ground.
		cast.instance_count = list.size() * 2
		var drawn := MultiMesh.new()
		drawn.transform_format = MultiMesh.TRANSFORM_2D
		drawn.mesh = mesh
		drawn.instance_count = list.size()
		for i in list.size():
			var place = list[i]
			# Never turned nor mirrored: the light is baked in, and must keep
			# coming from the sun.
			var scale := Vector2(place.scale, place.scale)
			var thrown := _style.shadow_offset(height * place.scale) / _render_scale
			cast.set_instance_transform_2d(i * 2,
				Transform2D(0.0, scale, 0.0, place.position + thrown))
			cast.set_instance_color(i * 2, Color.WHITE)
			cast.set_instance_transform_2d(i * 2 + 1,
				Transform2D(0.0, scale * 1.08, 0.0, place.position))
			cast.set_instance_color(i * 2 + 1, Color(1.0, 1.0, 1.0,
				_style.contact_opacity / maxf(_style.shadow_opacity, 0.01)))
			drawn.set_instance_transform_2d(i,
				Transform2D(0.0, scale, 0.0, place.position))
		var shadow := MultiMeshInstance2D.new()
		shadow.multimesh = cast
		shadow.texture = texture
		shadow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		shadow.material = shadow_material
		shadows.add_child(shadow)
		var node := MultiMeshInstance2D.new()
		node.multimesh = drawn
		node.texture = texture
		node.self_modulate = tint
		node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		layer.add_child(node)

## A plank bridge wherever a road or a trail crosses a river, reaching from
## bank to bank: as long as the river is wide there, plus its banks.
func _build_bridges() -> void:
	var river := _style.look("river")
	var banks := float(river.get("shore_width", 0.0)) / _render_scale
	var reach := float(_style.bridge["reach"]) / _render_scale
	var river_width := float(ForgePalette.paths()["river"]["width"])
	for road in _clear_paths:
		if road[2] == "river":
			continue
		for water in _clear_paths:
			if water[2] != "river":
				continue
			for crossing in ForgeGeometry.crossings(road[0], water[0]):
				# The river is a trickle at its source (see _stroke_line's taper).
				var wide := river_width * lerpf(0.18, 1.0, float(crossing["along"]))
				_lay_bridge(crossing["point"], crossing["direction"],
					wide + 2.0 * (banks + reach), float(road[1]) * 2.0 + 4.0)

func _lay_bridge(at: Vector2, direction: Vector2, length: float, width: float) -> void:
	var across := Vector2(-direction.y, direction.x)
	var corners := PackedVector2Array([
		at - direction * length * 0.5 - across * width * 0.5,
		at + direction * length * 0.5 - across * width * 0.5,
		at + direction * length * 0.5 + across * width * 0.5,
		at - direction * length * 0.5 + across * width * 0.5])
	var shadow := Polygon2D.new()
	var thrown := _style.shadow_offset(float(_style.bridge["height"])) / _render_scale
	var moved := PackedVector2Array()
	for corner in corners:
		moved.append(corner + thrown)
	shadow.polygon = moved
	shadow.color = Color(0.0, 0.0, 0.0, _style.shadow_opacity)
	_props_layer.add_child(shadow)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = corners
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
		Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scenes/forge/forge_bridge.gdshader")
	mat.set_shader_parameter("noise_tex", _edge_noise)
	mat.set_shader_parameter("wood", _style.bridge["wood"])
	mat.set_shader_parameter("length_px", length * _render_scale)
	mat.set_shader_parameter("width_px", width * _render_scale)
	mat.set_shader_parameter("plank", float(_style.bridge["plank"]))
	# A side beam facing the sun is brighter, the other darker.
	var sun := _style.light_direction()
	var toward := Vector2(sun.x, sun.y).normalized()
	mat.set_shader_parameter("beam_light", Vector2(
		1.0 + 0.4 * (-across).dot(toward), 1.0 + 0.4 * across.dot(toward)))
	var deck := MeshInstance2D.new()
	deck.mesh = mesh
	deck.material = mat
	_props_layer.add_child(deck)

## Centred quad with explicit UVs (QuadMesh's orientation in 2D is easy to get
## wrong, and a flipped stamp is a confusing thing to debug).
func _quad_mesh(size: Vector2, uv := Rect2(0.0, 0.0, 1.0, 1.0)) -> ArrayMesh:
	var half := size * 0.5
	var corners := [
		Vector2(-half.x, -half.y), Vector2(half.x, -half.y),
		Vector2(half.x, half.y), Vector2(-half.x, half.y)]
	var uvs := [
		uv.position, uv.position + Vector2(uv.size.x, 0.0),
		uv.end, uv.position + Vector2(0.0, uv.size.y)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for idx in [0, 1, 2, 0, 2, 3]:
		st.set_uv(uvs[idx])
		st.add_vertex(Vector3(corners[idx].x, corners[idx].y, 0.0))
	return st.commit()

func _build_path(feature: ForgeFeature) -> void:
	var cfg: Dictionary = ForgePalette.paths().get(feature.key, {})
	if cfg.is_empty() or feature.anchors.size() < 2:
		return
	var stroke := ForgeGeometry.wobble_polyline(
		feature.outline(), _noise, float(cfg["wobble"]))
	var line := _stroke_line(stroke, cfg, float(cfg["width"]))
	line.material = _terrain_material(feature.key, true)
	_board.add_child(line)
	var look := _style.look(feature.key)
	if float(look["rise"]) != 0.0:
		# A river cuts its bed into the ground, banks included.
		var bed := _stroke_line(stroke, cfg,
			float(cfg["width"]) + 2.0 * float(look["shore_width"]) / _render_scale)
		bed.material = _relief_material(float(look["rise"]) / ForgeStyle.RELIEF_UNIT,
			0.0, 260.0, true, true)
		_relief_board.add_child(bed)

## A river's banks, laid before every area: a lake or a beach the river runs
## into covers them, instead of a strip of mud crossing the water.
func _build_banks(feature: ForgeFeature) -> void:
	var cfg: Dictionary = ForgePalette.paths().get(feature.key, {})
	var look := _style.look(feature.key)
	var shore := str(look.get("shore", ""))
	if cfg.is_empty() or shore == "" or feature.anchors.size() < 2:
		return
	# Same seed, same wobble: the banks follow the water exactly.
	_noise.seed = feature.seed
	var stroke := ForgeGeometry.wobble_polyline(
		feature.outline(), _noise, float(cfg["wobble"]))
	var bank := _stroke_line(stroke, cfg,
		float(cfg["width"]) + 2.0 * float(look.get("shore_width", 0.0)) / _render_scale)
	bank.material = _terrain_material(shore, true)
	_board.add_child(bank)

func _stroke_line(stroke: PackedVector2Array, cfg: Dictionary, width: float) -> Line2D:
	var line := Line2D.new()
	line.points = stroke
	line.width = width
	# The texture only makes the line carry UVs (across the stroke is UV.y);
	# the style's shader paints it, in map space.
	line.texture = ForgePalette.texture(str(cfg["tile"]))
	line.texture_mode = Line2D.LINE_TEXTURE_STRETCH
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	line.round_precision = 8
	if bool(cfg["taper"]):
		# A river is a trickle where it starts and a proper watercourse by the
		# time it leaves the map.
		var taper := Curve.new()
		taper.add_point(Vector2(0.0, 0.18))
		taper.add_point(Vector2(1.0, 1.0))
		line.width_curve = taper
	return line

# --- Overlay (editing aids, never exported) ----------------------------------

func _draw_overlay() -> void:
	var mode := _tool_mode()
	# Draw in map coordinates, so every shape below can ignore the margin.
	_overlay.draw_set_transform(Vector2(CANVAS_MARGIN, CANVAS_MARGIN))
	_draw_margin()

	# Every shape keeps a faint outline whatever tool is active: an area you
	# cannot see is an area you cannot go back and edit.
	for i in _features.size():
		if i == _selected_index:
			continue
		_stroke_shape(_features[i], Color(1, 1, 1, 0.22), 1.0)

	var feature := _selected()
	if feature != null:
		if feature.mode == "area":
			var shape := feature.outline()
			if shape.size() >= 3:
				_overlay.draw_colored_polygon(shape, Color(0.35, 0.75, 1.0, 0.10))
		_stroke_shape(feature, Color(0.45, 0.85, 1.0, 0.95), 2.0)
		for p in feature.anchors:
			var hot: bool = _cursor_on and p.distance_to(_cursor) <= HANDLE_RADIUS
			_overlay.draw_circle(p, 6.5, Color(0, 0, 0, 0.6))
			_overlay.draw_circle(p, 5.0,
				Color(1.0, 0.9, 0.35) if hot else Color(0.45, 0.85, 1.0))

	if not _draft.is_empty():
		var accent := Color(1.0, 0.85, 0.2)
		if _draft.size() >= 2:
			var pts := _draft
			if mode == "area" and _draft.size() >= 3:
				pts = _draft + PackedVector2Array([_draft[0]])
			_overlay.draw_polyline(pts, accent, 2.0)
		for p in _draft:
			_overlay.draw_circle(p, 4.0, accent)

	if mode == "brush":
		if _paint_path.size() >= 2:
			_overlay.draw_polyline(_paint_path, Color(0.4, 0.9, 1.0, 0.45),
				float(_radius_spin.value) * 2.0)
		if _cursor_on:
			_overlay.draw_arc(_cursor, float(_radius_spin.value), 0.0, TAU, 48,
				Color(0.4, 0.9, 1.0), 1.5)

## Dim everything outside the map and outline the edge, so it is obvious both
## that work can continue out here and exactly where the export will cut.
func _draw_margin() -> void:
	var map_size := Vector2(CANVAS_SIZE)
	var m := CANVAS_MARGIN
	var veil := Color(0, 0, 0, 0.45)
	_overlay.draw_rect(Rect2(-m, -m, map_size.x + m * 2.0, m), veil)
	_overlay.draw_rect(Rect2(-m, map_size.y, map_size.x + m * 2.0, m), veil)
	_overlay.draw_rect(Rect2(-m, 0.0, m, map_size.y), veil)
	_overlay.draw_rect(Rect2(map_size.x, 0.0, m, map_size.y), veil)
	_overlay.draw_rect(Rect2(Vector2.ZERO, map_size), Color(1, 1, 1, 0.5), false, 2.0)

func _stroke_shape(feature: ForgeFeature, color: Color, width: float) -> void:
	var shape := feature.outline()
	if shape.size() < 2:
		return
	if feature.mode == "area":
		shape = shape + PackedVector2Array([shape[0]])
	_overlay.draw_polyline(shape, color, width)

func _refresh_hint() -> void:
	var help := ""
	match _tool_mode():
		"select": help = tr("Click: select · Drag an anchor: move it · Double click on the edge: add an anchor · Right click on an anchor: remove it · Del: delete")
		"area": help = tr("Click: add a point · Right click/Enter: close the area (min 3 points) · Esc: cancel")
		"path": help = tr("Click: add a point · Right click/Enter: finish the stroke (min 2 points) · Esc: cancel")
		"brush": help = tr("Drag to paint · the stroke becomes an area with editable anchors · Brush = radius")
	_hint.text = tr("%s · elements: %d") % [help, _features.size()]

# --- Export ------------------------------------------------------------------

func _export_png(path: String) -> void:
	if not path.to_lower().ends_with(".png"):
		path += ".png"
	# Wait for a frame that does not contain the editing aids, then grab exactly
	# what the SubViewport rendered.
	_overlay.visible = false
	await RenderingServer.frame_post_draw
	var image := _viewport.get_texture().get_image()
	_overlay.visible = true
	var err := image.save_png(path)
	if err != OK:
		_hint.text = tr("Export failed: %s") % error_string(err)
	else:
		_hint.text = tr("Exported: %s (%dx%d)") % [path, image.get_width(), image.get_height()]

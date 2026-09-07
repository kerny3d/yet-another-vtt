extends Control
class_name MapForge
## Map Forge (feature 018): a small top-down map drawing surface.
##
## Deliberately a SEPARATE tool from the VTT. It shares no state with Session:
## the only thing that crosses the boundary is a PNG the master exports and then
## adds to a project by hand, exactly like a map downloaded from the internet.
## That keeps the VTT untouched while this idea is still being tried out.
##
## There is no perspective and no camera here - a top-down map IS plain 2D
## drawing, so the whole tool is Polygon2D / Line2D / MultiMesh composited into a
## SubViewport, which doubles as the thing we save to disk.
##
## The document is just a list of features in drawing order; every edit rebuilds
## the board from scratch. At this scale that is instant, and it means there is
## exactly one code path producing what you see and what you export.

const CANVAS_SIZE := Vector2i(1400, 1000)
const NOISE_FREQUENCY := 0.006

@onready var _viewport: SubViewport = $VBox/CanvasCenter/CanvasHolder/CanvasContainer/Canvas
@onready var _board: Node2D = $VBox/CanvasCenter/CanvasHolder/CanvasContainer/Canvas/Board
@onready var _overlay: Control = $VBox/CanvasCenter/CanvasHolder/Overlay
@onready var _terrain_option: OptionButton = $VBox/Toolbar/TerrainOption
@onready var _close_btn: Button = $VBox/Toolbar/CloseShapeButton
@onready var _undo_btn: Button = $VBox/Toolbar/UndoButton
@onready var _clear_btn: Button = $VBox/Toolbar/ClearButton
@onready var _size_spin: SpinBox = $VBox/Toolbar/SizeSpin
@onready var _radius_spin: SpinBox = $VBox/Toolbar/RadiusSpin
@onready var _seed_spin: SpinBox = $VBox/Toolbar/SeedSpin
@onready var _export_btn: Button = $VBox/Toolbar/ExportButton
@onready var _hint: Label = $VBox/HintLabel
@onready var _export_dialog: FileDialog = $ExportDialog

## One drawn feature, in drawing order. Regions and paths carry the outline the
## master clicked; a brush stroke carries the stamps it actually laid down, with
## their size and variant, because a hand-placed tree must never move or change
## when something unrelated is edited.
##   {mode: "region"|"path", key: String, points: PackedVector2Array}
##   {mode: "brush", key: String, points: ..., scales: ..., variants: ...}
var _features: Array[Dictionary] = []
## The outline currently being clicked out, not yet committed.
var _draft := PackedVector2Array()

# Brush stroke in progress.
var _painting := false
var _stroke_points := PackedVector2Array()
var _stroke_scales := PackedFloat32Array()
var _stroke_variants := PackedInt32Array()
## Free-running randomness for hand placement: unlike region scatter this is not
## reproducible from the seed, and must not be - the master is placing these one
## by one, so their sizes are recorded, not recomputed.
var _brush_rng := RandomNumberGenerator.new()

var _cursor := Vector2.ZERO
var _cursor_on := false

var _noise := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_viewport.size = CANVAS_SIZE
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_noise.frequency = NOISE_FREQUENCY

	_populate_terrains()
	_overlay.gui_input.connect(_on_canvas_input)
	_overlay.draw.connect(_draw_overlay)
	_overlay.mouse_exited.connect(_on_canvas_exited)
	_close_btn.pressed.connect(_commit_draft)
	_undo_btn.pressed.connect(_undo)
	_clear_btn.pressed.connect(_clear)
	_export_btn.pressed.connect(func() -> void: _export_dialog.popup_centered_ratio(0.6))
	_export_dialog.file_selected.connect(_export_png)
	_seed_spin.value_changed.connect(func(v: float) -> void:
		_noise.seed = int(v)
		_rebuild())
	_noise.seed = int(_seed_spin.value)
	_rebuild()

func _populate_terrains() -> void:
	# Regions first, then paths; the item's metadata carries which is which.
	for key in ForgePalette.regions():
		_terrain_option.add_item("Area: " + str(ForgePalette.regions()[key]["label"]))
		_terrain_option.set_item_metadata(_terrain_option.item_count - 1, {"mode": "region", "key": key})
	for key in ForgePalette.paths():
		_terrain_option.add_item("Tratto: " + str(ForgePalette.paths()[key]["label"]))
		_terrain_option.set_item_metadata(_terrain_option.item_count - 1, {"mode": "path", "key": key})
	for key in ForgePalette.brushes():
		_terrain_option.add_item("Pennello: " + str(ForgePalette.brushes()[key]["label"]))
		_terrain_option.set_item_metadata(_terrain_option.item_count - 1, {"mode": "brush", "key": key})
	_terrain_option.add_item("Gomma (solo pennelli)")
	_terrain_option.set_item_metadata(_terrain_option.item_count - 1, {"mode": "erase", "key": ""})
	_terrain_option.select(0)
	_terrain_option.item_selected.connect(func(_i: int) -> void:
		# Switching tool abandons a half-drawn outline rather than committing it
		# to the wrong terrain.
		_draft = PackedVector2Array()
		_refresh_hint()
		_overlay.queue_redraw())

func _selected() -> Dictionary:
	var idx := _terrain_option.selected
	if idx < 0:
		return {"mode": "region", "key": "forest"}
	return _terrain_option.get_item_metadata(idx)

# --- Input -------------------------------------------------------------------

func _on_canvas_input(event: InputEvent) -> void:
	# The overlay sits exactly over the canvas at 1:1, so its local coordinates
	# already ARE canvas coordinates - no mapping needed.
	var mode: String = str(_selected()["mode"])

	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		_cursor = mm.position
		_cursor_on = true
		if _painting:
			if mode == "erase":
				_erase_at(_cursor)
			else:
				_extend_stroke(_cursor)
		if mode == "brush" or mode == "erase" or not _draft.is_empty():
			_overlay.queue_redraw()
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mode == "brush" or mode == "erase":
				if mb.pressed:
					_painting = true
					_cursor = mb.position
					if mode == "erase":
						_erase_at(mb.position)
					else:
						_begin_stroke(mb.position)
				else:
					_painting = false
					_commit_stroke()
				return
			if mb.pressed:
				_draft.append(mb.position)
				_refresh_hint()
				_overlay.queue_redraw()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			_commit_draft()

func _on_canvas_exited() -> void:
	_cursor_on = false
	_overlay.queue_redraw()

# --- Brush strokes -----------------------------------------------------------

func _brush_config() -> Dictionary:
	return ForgePalette.brushes().get(str(_selected()["key"]), {})

## Stamp spacing for the current brush, scaled with the stamp size so a bigger
## brush does not simply pile more of them on the same spot.
func _stroke_spacing() -> float:
	var cfg := _brush_config()
	if cfg.is_empty():
		return 30.0
	return maxf(4.0, float(cfg["spacing"]) * float(_size_spin.value))

func _begin_stroke(at: Vector2) -> void:
	_stroke_points = PackedVector2Array()
	_stroke_scales = PackedFloat32Array()
	_stroke_variants = PackedInt32Array()
	_place_stamp(at)

func _extend_stroke(at: Vector2) -> void:
	if _stroke_points.is_empty():
		_place_stamp(at)
		return
	if at.distance_to(_stroke_points[_stroke_points.size() - 1]) >= _stroke_spacing():
		_place_stamp(at)

func _place_stamp(at: Vector2) -> void:
	var cfg := _brush_config()
	if cfg.is_empty():
		return
	var stamps: Array = ForgePalette.existing_stamps(cfg["stamps"])
	if stamps.is_empty():
		return
	# Radius 0 drops the stamp exactly under the cursor, for deliberate placement;
	# any radius turns the same brush into a spray.
	var radius := float(_radius_spin.value)
	var pos := at
	if radius > 0.0:
		pos += Vector2.RIGHT.rotated(_brush_rng.randf() * TAU) * sqrt(_brush_rng.randf()) * radius
	var range_: Array = cfg["scale"]
	var factor := _brush_rng.randf_range(float(range_[0]), float(range_[1])) * float(_size_spin.value)
	_stroke_points.append(pos)
	_stroke_scales.append(factor)
	_stroke_variants.append(_brush_rng.randi_range(0, stamps.size() - 1))
	_rebuild_with_stroke()

func _commit_stroke() -> void:
	if _stroke_points.is_empty():
		return
	_features.append({
		"mode": "brush", "key": str(_selected()["key"]),
		"points": _stroke_points, "scales": _stroke_scales, "variants": _stroke_variants,
	})
	_stroke_points = PackedVector2Array()
	_stroke_scales = PackedFloat32Array()
	_stroke_variants = PackedInt32Array()
	_rebuild()

## Erase hand-placed stamps under the cursor. Region scatter is generated rather
## than stored, so it is not erasable one tree at a time - reshape the region.
func _erase_at(at: Vector2) -> void:
	var radius := maxf(24.0, float(_radius_spin.value))
	var changed := false
	for i in range(_features.size() - 1, -1, -1):
		var feature := _features[i]
		if feature["mode"] != "brush":
			continue
		var points: PackedVector2Array = feature["points"]
		var scales: PackedFloat32Array = feature["scales"]
		var variants: PackedInt32Array = feature["variants"]
		for j in range(points.size() - 1, -1, -1):
			if points[j].distance_to(at) <= radius:
				points.remove_at(j)
				scales.remove_at(j)
				variants.remove_at(j)
				changed = true
		if points.is_empty():
			_features.remove_at(i)
		else:
			feature["points"] = points
			feature["scales"] = scales
			feature["variants"] = variants
	if changed:
		_rebuild()

func _unhandled_key_input(event: InputEvent) -> void:
	var ke := event as InputEventKey
	if ke == null or not ke.pressed:
		return
	if ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER:
		_commit_draft()
		accept_event()
	elif ke.keycode == KEY_ESCAPE and not _draft.is_empty():
		_draft = PackedVector2Array()
		_refresh_hint()
		_overlay.queue_redraw()
		accept_event()

func _commit_draft() -> void:
	var sel := _selected()
	var minimum: int = 3 if str(sel["mode"]) == "region" else 2
	if _draft.size() < minimum:
		_refresh_hint()
		return
	_features.append({"mode": sel["mode"], "key": sel["key"], "points": _draft})
	_draft = PackedVector2Array()
	_rebuild()

func _undo() -> void:
	if not _stroke_points.is_empty():
		_stroke_points = PackedVector2Array()
		_stroke_scales = PackedFloat32Array()
		_stroke_variants = PackedInt32Array()
	elif not _draft.is_empty():
		_draft = PackedVector2Array()
	elif not _features.is_empty():
		_features.pop_back()
	_rebuild()

func _clear() -> void:
	_features.clear()
	_draft = PackedVector2Array()
	_rebuild()

# --- Rendering ---------------------------------------------------------------

func _rebuild() -> void:
	for child in _board.get_children():
		child.queue_free()
	# A deterministic seed means the same document always scatters the same way,
	# so nothing shuffles under the master's eyes when an unrelated edit happens.
	_rng.seed = int(_seed_spin.value)
	_board.add_child(_make_ground())
	for feature in _features:
		match str(feature["mode"]):
			"region": _build_region(feature["key"], feature["points"])
			"path": _build_path(feature["key"], feature["points"])
			"brush": _build_brush(feature)
	_refresh_hint()
	_overlay.queue_redraw()

## Same rebuild, plus the stroke still under the mouse, so painting is visible as
## it happens without the stroke being part of the document yet.
func _rebuild_with_stroke() -> void:
	_rebuild()
	if not _stroke_points.is_empty():
		_build_brush({
			"key": str(_selected()["key"]), "points": _stroke_points,
			"scales": _stroke_scales, "variants": _stroke_variants,
		})

func _build_brush(feature: Dictionary) -> void:
	var cfg: Dictionary = ForgePalette.brushes().get(str(feature["key"]), {})
	if cfg.is_empty():
		return
	var stamps: Array = ForgePalette.existing_stamps(cfg["stamps"])
	if stamps.is_empty():
		return
	var points: PackedVector2Array = feature["points"]
	var scales: PackedFloat32Array = feature["scales"]
	var variants: PackedInt32Array = feature["variants"]
	var places: Array = []
	for i in points.size():
		places.append(ForgeGeometry.Placement.new(
			points[i], scales[i], mini(variants[i], stamps.size() - 1)))
	places.sort_custom(func(a, b) -> bool: return a.position.y < b.position.y)
	_add_scatter(stamps, places, str(cfg.get("anchor", "center")))

func _make_ground() -> Polygon2D:
	var poly := Polygon2D.new()
	poly.polygon = PackedVector2Array([
		Vector2.ZERO, Vector2(CANVAS_SIZE.x, 0),
		Vector2(CANVAS_SIZE), Vector2(0, CANVAS_SIZE.y)])
	poly.texture = ForgePalette.texture("tile_grass.png")
	poly.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	return poly

func _build_region(key: String, points: PackedVector2Array) -> void:
	var cfg: Dictionary = ForgePalette.regions().get(key, {})
	if cfg.is_empty():
		return
	# The drawn outline is never used as-is: noise pushes it in and out so the
	# region gets a natural edge instead of the master's straight segments.
	var outline := ForgeGeometry.perturb_closed(points, _noise, float(cfg["edge"]))

	# The ground fill retreats a little inside the scatter, so stamps overhang it
	# and the boundary reads as a treeline rather than a painted border.
	for ring in ForgeGeometry.offset_closed(outline, -float(cfg["inset"])):
		var poly := Polygon2D.new()
		poly.polygon = ring
		poly.texture = ForgePalette.texture(str(cfg["tile"]))
		poly.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		_board.add_child(poly)

	var stamps: Array = ForgePalette.existing_stamps(cfg["stamps"])
	if stamps.is_empty():
		return
	var places := ForgeGeometry.scatter(
		outline, float(cfg["spacing"]), float(cfg["fringe"]),
		cfg["scale"], stamps.size(), _noise, _rng)
	_add_scatter(stamps, places, str(cfg.get("anchor", "center")))

## One MultiMesh per stamp texture: thousands of trees in a handful of draw calls.
func _add_scatter(stamps: Array, places: Array, anchor := "center") -> void:
	var by_stamp := {}
	for place in places:
		by_stamp.get_or_add(place.stamp, []).append(place)
	for stamp_index in by_stamp:
		var texture := ForgePalette.texture(str(stamps[stamp_index]))
		if texture == null:
			continue
		var list: Array = by_stamp[stamp_index]
		var size := texture.get_size()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_2D
		mm.mesh = _quad_mesh(size)
		mm.instance_count = list.size()
		for i in list.size():
			var place = list[i]
			# Art seen from straight above is centred on its spot; art drawn in
			# elevation is lifted so it stands on it instead.
			var lift: float = size.y * 0.5 * place.scale if anchor == "base" else 0.0
			var origin: Vector2 = place.position - Vector2(0.0, lift)
			mm.set_instance_transform_2d(i,
				Transform2D(0.0, Vector2(place.scale, place.scale), 0.0, origin))
		var node := MultiMeshInstance2D.new()
		node.multimesh = mm
		node.texture = texture
		_board.add_child(node)

## Centred quad with explicit UVs (QuadMesh's orientation in 2D is easy to get
## wrong, and a flipped stamp is a confusing thing to debug).
func _quad_mesh(size: Vector2) -> ArrayMesh:
	var half := size * 0.5
	var corners := [
		Vector2(-half.x, -half.y), Vector2(half.x, -half.y),
		Vector2(half.x, half.y), Vector2(-half.x, half.y)]
	var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for idx in [0, 1, 2, 0, 2, 3]:
		st.set_uv(uvs[idx])
		st.add_vertex(Vector3(corners[idx].x, corners[idx].y, 0.0))
	return st.commit()

func _build_path(key: String, points: PackedVector2Array) -> void:
	var cfg: Dictionary = ForgePalette.paths().get(key, {})
	if cfg.is_empty() or points.size() < 2:
		return
	var curve := ForgeGeometry.curve_through(points)
	var stroke := ForgeGeometry.wobble_polyline(
		curve.tessellate(5, 2.0), _noise, float(cfg["wobble"]))
	var line := Line2D.new()
	line.points = stroke
	line.width = float(cfg["width"])
	line.texture = ForgePalette.texture(str(cfg["tile"]))
	line.texture_mode = Line2D.LINE_TEXTURE_TILE
	line.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	line.round_precision = 8
	if bool(cfg["taper"]):
		# A river is a trickle where it starts and a proper watercourse by the
		# time it leaves the map.
		var taper := Curve.new()
		taper.add_point(Vector2(0.0, 0.35))
		taper.add_point(Vector2(1.0, 1.0))
		line.width_curve = taper
	_board.add_child(line)

# --- Overlay (drawing aids, never exported) ----------------------------------

func _draw_overlay() -> void:
	var mode: String = str(_selected()["mode"])
	if _cursor_on and (mode == "brush" or mode == "erase"):
		# Show what the brush will actually cover before it is committed.
		var erasing := mode == "erase"
		var radius := maxf(24.0, float(_radius_spin.value)) if erasing else float(_radius_spin.value)
		var tint := Color(1.0, 0.35, 0.3) if erasing else Color(0.4, 0.9, 1.0)
		if radius > 0.0:
			_overlay.draw_arc(_cursor, radius, 0.0, TAU, 48, tint, 1.5)
		_overlay.draw_arc(_cursor, 5.0, 0.0, TAU, 16, tint, 1.5)

	if _draft.is_empty():
		return
	var accent := Color(1.0, 0.85, 0.2)
	if _draft.size() >= 2:
		var closed: bool = str(_selected()["mode"]) == "region"
		var pts := _draft
		if closed and _draft.size() >= 3:
			pts = _draft + PackedVector2Array([_draft[0]])
		_overlay.draw_polyline(pts, accent, 2.0)
	for p in _draft:
		_overlay.draw_circle(p, 4.0, accent)

func _refresh_hint() -> void:
	var mode: String = str(_selected()["mode"])
	var help := ""
	match mode:
		"region": help = "Click: aggiungi punto · Destro/Invio: chiudi area (min 3 punti) · Esc: annulla"
		"path": help = "Click: aggiungi punto · Destro/Invio: chiudi tratto (min 2 punti) · Esc: annulla"
		"brush": help = "Click: posa uno stampo · Trascina: dipingi · Dim. = taglia · Raggio 0 = posa precisa, >0 = spruzzo"
		"erase": help = "Trascina per cancellare gli stampi posati a mano (le aree si modificano ridisegnandole)"
	_hint.text = "%s · punti: %d · elementi: %d" % [help, _draft.size(), _features.size()]

# --- Export ------------------------------------------------------------------

func _export_png(path: String) -> void:
	if not path.to_lower().ends_with(".png"):
		path += ".png"
	# Wait for a frame that does not contain the drawing aids, then grab exactly
	# what the SubViewport rendered.
	_overlay.visible = false
	await RenderingServer.frame_post_draw
	var image := _viewport.get_texture().get_image()
	_overlay.visible = true
	var err := image.save_png(path)
	if err != OK:
		_hint.text = "Esportazione fallita: %s" % error_string(err)
	else:
		_hint.text = "Esportata: %s (%dx%d)" % [path, image.get_width(), image.get_height()]

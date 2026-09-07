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
@onready var _seed_spin: SpinBox = $VBox/Toolbar/SeedSpin
@onready var _export_btn: Button = $VBox/Toolbar/ExportButton
@onready var _hint: Label = $VBox/HintLabel
@onready var _export_dialog: FileDialog = $ExportDialog

## One drawn feature: {mode: "region"|"path", key: String, points: PackedVector2Array}
var _features: Array[Dictionary] = []
## The outline currently being clicked out, not yet committed.
var _draft := PackedVector2Array()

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
	_terrain_option.select(0)

func _selected() -> Dictionary:
	var idx := _terrain_option.selected
	if idx < 0:
		return {"mode": "region", "key": "forest"}
	return _terrain_option.get_item_metadata(idx)

# --- Input -------------------------------------------------------------------

func _on_canvas_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if not mb.pressed:
			return
		# The overlay sits exactly over the canvas at 1:1, so its local
		# coordinates already ARE canvas coordinates - no mapping needed.
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_draft.append(mb.position)
			_refresh_hint()
			_overlay.queue_redraw()
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_commit_draft()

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
	if not _draft.is_empty():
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
		if feature["mode"] == "region":
			_build_region(feature["key"], feature["points"])
		else:
			_build_path(feature["key"], feature["points"])
	_refresh_hint()
	_overlay.queue_redraw()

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

	var stamps: Array = cfg["stamps"]
	if stamps.is_empty():
		return
	var places := ForgeGeometry.scatter(
		outline, float(cfg["spacing"]), float(cfg["fringe"]),
		cfg["scale"], stamps.size(), _noise, _rng)
	_add_scatter(stamps, places)

## One MultiMesh per stamp texture: thousands of trees in a handful of draw calls.
func _add_scatter(stamps: Array, places: Array) -> void:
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
			# Anchor each stamp by its base, not its centre, so a tree stands on
			# the spot it was scattered to and overlaps correctly.
			var origin: Vector2 = place.position - Vector2(0.0, size.y * 0.5 * place.scale)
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
	var sel := _selected()
	var what: String = "area (min 3 punti)" if str(sel["mode"]) == "region" else "tratto (min 2 punti)"
	_hint.text = "Click sinistro: aggiungi punto · Click destro o Invio: chiudi · Esc: annulla · %s · punti: %d · elementi: %d" % [
		what, _draft.size(), _features.size()]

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

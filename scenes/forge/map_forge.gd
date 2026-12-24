extends Control
class_name MapForge
## Map Forge (feature 018): drawing top-down maps.
##
## THE DOCUMENT is a list of ForgeFeature in drawing order (the last one is drawn
## on top), and every one of them stays editable for as long as it exists. Each
## edit rebuilds the board from the document, so there is exactly one code path
## producing what you see and what you save. How things LOOK is ForgeStyle's
## business (feature 026); this file draws them and edits them.
##
## Since feature 025 a drawing becomes a map of the project: "Add to project"
## hands the master window the document and a rendered image, and a map drawn
## here reopens here ("Update map").
##
## THE EDITOR (feature 027) works like the rest of the app: a tool bar of icon
## buttons and terrain swatches, the elements listed on the left (top = drawn on
## top), the selection's properties on the right. Areas are painted with a
## brush, as many strokes as wanted - right button or Shift erases - and Enter
## turns the painting into areas (ForgeMask); strokes are drawn freehand and
## confirmed the same way; the polygon tool clicks corners for straight edges.
## Everything goes through a small public API (set_tool, paint, confirm, ...),
## which is what the widgets call and what the tests drive.

## Working space around the map. Shapes are free to extend past the map edge -
## that is how you fill right up to the last pixel instead of stopping short of
## it - but a shape can only be drawn where the mouse is heard, so the drawing
## surface has to reach beyond the map for that freedom to be usable at all.
const CANVAS_MARGIN := 240.0
const NOISE_FREQUENCY := 0.006
## How close the mouse must be to grab a handle or land on an edge.
const HANDLE_RADIUS := 9.0
const EDGE_GRAB := 10.0
## Distance the mouse must travel before a stroke records another point.
const PAINT_STEP := 6.0
## The widest contour step of a slope in the relief, in drawing pixels: the
## blur that smooths the steps away spans about as much.
const RELIEF_STEP_MAX := 14.0
## How far a painted outline or a freehand stroke may stray when it is reduced
## to editable points, in drawing pixels.
const OUTLINE_TOLERANCE := 6.0
const STROKE_TOLERANCE := 8.0
const HISTORY_LIMIT := 100

const ICON_SELECT := preload("res://assets/ui/forge/pointer.svg")
const ICON_BRUSH := preload("res://assets/ui/tabler/brush.svg")
const ICON_POLYGON := preload("res://assets/ui/forge/polygon.svg")
const ICON_STROKE := preload("res://assets/ui/forge/route.svg")
const ICON_UNDO := preload("res://assets/ui/forge/undo.svg")
const ICON_EYE := preload("res://assets/ui/tabler/eye.svg")
const ICON_EYE_OFF := preload("res://assets/ui/forge/eye-off.svg")
const ICON_TRASH := preload("res://assets/ui/tabler/trash.svg")
const ICON_REROLL := preload("res://assets/ui/tabler/dice-5.svg")
const ICON_GRID := preload("res://assets/ui/tabler/grid-dots.svg")
const ICON_PLACE := preload("res://assets/ui/forge/flame.svg")

const ICON_TOWN := preload("res://assets/ui/forge/village.svg")
const ICON_WALL := preload("res://assets/ui/forge/wall.svg")
const ICON_BUILD := preload("res://assets/ui/forge/home.svg")

const TOOLS := ["select", "brush", "polygon", "stroke", "build", "wall", "place"]

@onready var _holder: Control = %CanvasHolder
@onready var _canvas_container: SubViewportContainer = %CanvasContainer
@onready var _viewport: SubViewport = %Canvas
@onready var _board: Node2D = %Board
@onready var _overlay: Control = %Overlay
@onready var _tool_buttons := {
	"select": $VBox/TopBar/ToolGroup/Tools/SelectTool,
	"brush": $VBox/TopBar/ToolGroup/Tools/BrushTool,
	"polygon": $VBox/TopBar/ToolGroup/Tools/PolygonTool,
	"stroke": $VBox/TopBar/ToolGroup/Tools/StrokeTool,
	"build": $VBox/TopBar/ToolGroup/Tools/BuildTool,
	"wall": $VBox/TopBar/ToolGroup/Tools/WallTool,
	"place": $VBox/TopBar/ToolGroup/Tools/PlaceTool,
}
@onready var _palette: HBoxContainer = $VBox/TopBar/PaletteGroup/Palette
@onready var _size_spin: SpinBox = $VBox/TopBar/SizeSpin
@onready var _undo_btn: Button = $VBox/TopBar/UndoButton
@onready var _town_btn: Button = $VBox/TopBar/TownButton
@onready var _grid_btn: Button = $VBox/TopBar/GridButton
@onready var _map_properties: GridContainer = $VBox/Workspace/InnerSplit/RightPanel/MapProperties
@onready var _width_spin: SpinBox = $VBox/Workspace/InnerSplit/RightPanel/MapProperties/WidthSpin
@onready var _height_spin: SpinBox = $VBox/Workspace/InnerSplit/RightPanel/MapProperties/HeightSpin
@onready var _biome_option: OptionButton = $VBox/Workspace/InnerSplit/RightPanel/MapProperties/BiomeOption
@onready var _export_btn: Button = $VBox/TopBar/ExportButton
@onready var _save_btn: Button = $VBox/TopBar/SaveButton
@onready var _workspace: HSplitContainer = $VBox/Workspace
@onready var _inner_split: HSplitContainer = $VBox/Workspace/InnerSplit
@onready var _element_rows: VBoxContainer = $VBox/Workspace/LeftPanel/ElementScroll/ElementRows
@onready var _empty_list: Label = $VBox/Workspace/LeftPanel/EmptyListLabel
@onready var _no_selection: Label = $VBox/Workspace/InnerSplit/RightPanel/NoSelectionLabel
@onready var _properties: GridContainer = $VBox/Workspace/InnerSplit/RightPanel/Properties
@onready var _type_option: OptionButton = $VBox/Workspace/InnerSplit/RightPanel/Properties/TypeOption
@onready var _density_spin: SpinBox = $VBox/Workspace/InnerSplit/RightPanel/Properties/DensitySpin
@onready var _seed_spin: SpinBox = $VBox/Workspace/InnerSplit/RightPanel/Properties/SeedRow/SeedSpin
@onready var _reroll_btn: Button = $VBox/Workspace/InnerSplit/RightPanel/Properties/SeedRow/RerollButton
@onready var _density_label: Label = $VBox/Workspace/InnerSplit/RightPanel/Properties/DensityLabel
@onready var _seed_label: Label = $VBox/Workspace/InnerSplit/RightPanel/Properties/SeedLabel
@onready var _seed_row: HBoxContainer = $VBox/Workspace/InnerSplit/RightPanel/Properties/SeedRow
@onready var _angle_label: Label = $VBox/Workspace/InnerSplit/RightPanel/Properties/AngleLabel
@onready var _angle_spin: SpinBox = $VBox/Workspace/InnerSplit/RightPanel/Properties/AngleSpin
@onready var _hint: Label = $VBox/Workspace/InnerSplit/Center/HintLabel
@onready var _export_dialog: FileDialog = $ExportDialog

## The master pressed "Add to project" / "Update map" (feature 025). Whoever
## owns this window takes document() and render_image() from here.
signal save_requested

var _features: Array[ForgeFeature] = []
## The map's size in cells, and the board in drawing pixels (50 per cell).
var _map_cells := ForgeDocument.DEFAULT_SIZE_CELLS
var _canvas_size := ForgeDocument.DEFAULT_SIZE_CELLS * ForgeDocument.DEFAULT_PX_PER_CELL
## Viewports and rects that follow the board's size.
var _relief_passes: Array[SubViewport] = []
var _relief_shadow_rect: ColorRect = null
var _grade_rect: ColorRect = null
var _grid_on := true
## True once the drawing belongs to a map of the project: saving updates it.
var editing_map := false :
	set(value):
		editing_map = value
		if _save_btn != null:
			_retranslate_save_button()
## The document as last saved, to tell whether there is anything to lose.
var _saved_snapshot := ""
var _selected_index := -1
## Earlier states of the drawing, for undo (snapshots, newest last).
var _history: Array[String] = []

var _tool := "brush"
## The terrain the brush and the polygon paint, and the stroke type.
var _area_key := "forest"
var _stroke_key := "road"
## What the place tool puts down (feature 031).
## What the place tool puts down: a fire or an object (feature 058).
var _place_key := "campfire"
## Which way the next object faces.
var _place_angle := 0
var _town_popup: TownPopup
## Counts the changes to the drawing, and where it stood when a town was made:
## as long as they agree, that town is untouched (feature 059).
var _edits := 0
var _town_edit := -1
## The picture under the mouse, held here: a canvas does not keep what it draws.
var _ghost: Texture2D
## Drawn before the click, so that the preview is what will be there.
var _place_seed := randi_range(1, 99999)
## The roof the building tool draws (feature 056), and the corner the drag that
## draws one started from.
var _roof_key := "thatch"
## The boundary the wall tool draws (feature 057).
var _wall_key := "fence"
var _building_from := Vector2.INF
## The selected building under the mouse: "" when it is still, or "move",
## "resize" (by the corner _drag_anchor) or "turn". It starts from the corners
## it had when it was grabbed, at the point it was grabbed by.
var _building_drag := ""
var _grabbed_at := Vector2.ZERO
var _grabbed_corners := PackedVector2Array()
## The fires' flames, live over the board (feature 031): never in the image.
var _lighting := LightLayer.new()

## The painting in progress (brush), null when there is none; the element it
## repaints (-1 for new areas) and the terrain it is for.
var _mask: ForgeMask = null
var _mask_target := -1
var _mask_key := ""
var _mask_preview: Array[PackedVector2Array] = []
## The brush stroke under the mouse, and whether it adds or erases.
var _brushing := false
var _brush_adds := true
var _brush_last := Vector2.ZERO
## Corners clicked with the polygon tool.
var _draft := PackedVector2Array()
## A freehand stroke drawn and not yet confirmed, and whether it is being drawn.
var _freehand := PackedVector2Array()
var _drawing_freehand := false

var _drag_anchor := -1
var _drag_moved := false
var _cursor := Vector2.ZERO
var _cursor_on := false
var _syncing := false

## The look every map is rendered with (feature 026). The board is drawn in
## drawing coordinates (_canvas_size) but rendered at the style's resolution:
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
## The buildings standing on the map, as closed outlines in the same form as
## _clear_paths: no prop grows in a house, wherever the wood is in the list.
var _footprints: Array = []
## The relief: a float viewport of heights (ForgeStyle.relief_value), one texel
## per drawing pixel, painted by every shape that rises or sinks.
var _relief: SubViewport = null
var _relief_board: Node2D = null
## The same, smoothed: what the terrain and the shadows read.
var _relief_smooth: SubViewport = null
## Trees, rocks, reeds: over every terrain, so no ground drawn later slices a
## crown in half. Added to the board last.
var _props_layer: Node2D = null
var _swatches := {}
## The tool the palette is showing the swatches of.
var _palette_tool := ""

var _noise := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	theme = AppTheme.build()
	# One source of truth for the margin: the holder is the map plus a working
	# border on every side, with the map itself inset into the middle of it.
	_canvas_container.position = Vector2(CANVAS_MARGIN, CANVAS_MARGIN)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_render_scale = _style.px_per_cell / float(ForgeDocument.DEFAULT_PX_PER_CELL)
	_board.scale = Vector2(_render_scale, _render_scale)
	_canvas_container.stretch = false
	_canvas_container.scale = Vector2.ONE / _render_scale
	_edge_noise = _make_edge_noise()
	_make_relief()
	_add_relief_shadow()
	_add_grade()
	_apply_canvas_size()
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_noise.frequency = NOISE_FREQUENCY

	_build_tool_bar()
	_build_palette()
	# Drawn over the editing aids (a child draws over its parent): the flames
	# are small and the handles stay reachable.
	_lighting.position = Vector2(CANVAS_MARGIN, CANVAS_MARGIN)
	_overlay.add_child(_lighting)
	_angle_spin.value_changed.connect(func(v: float) -> void:
		if not _syncing:
			set_element_angle(_selected_index, int(v)))
	_overlay.gui_input.connect(_on_canvas_input)
	_overlay.draw.connect(_draw_overlay)
	_overlay.mouse_exited.connect(_on_canvas_exited)
	_export_btn.pressed.connect(func() -> void: _export_dialog.popup_centered_ratio(0.6))
	_export_dialog.file_selected.connect(_export_png)
	_save_btn.pressed.connect(func() -> void: save_requested.emit())
	_retranslate_save_button()
	_type_option.item_selected.connect(_on_type_chosen)
	# Swatches are photos: shown small, in the button and in its list.
	_type_option.add_theme_constant_override("icon_max_width", 18)
	_type_option.get_popup().add_theme_constant_override("icon_max_width", 18)
	_density_spin.value_changed.connect(_on_density_changed)
	_seed_spin.value_changed.connect(_on_seed_changed)
	_reroll_btn.pressed.connect(func() -> void: reroll_seed())
	_width_spin.min_value = ForgeDocument.MIN_CELLS
	_width_spin.max_value = ForgeDocument.MAX_CELLS
	_height_spin.min_value = ForgeDocument.MIN_CELLS
	_height_spin.max_value = ForgeDocument.MAX_CELLS
	_width_spin.value_changed.connect(func(v: float) -> void:
		if not _syncing:
			set_map_size(Vector2i(int(v), _map_cells.y)))
	_height_spin.value_changed.connect(func(v: float) -> void:
		if not _syncing:
			set_map_size(Vector2i(_map_cells.x, int(v))))
	_biome_option.item_selected.connect(func(item: int) -> void:
		if not _syncing:
			set_biome(ForgeStyle.BIOMES[item]))
	_restore_layout()
	_workspace.dragged.connect(func(_offset: int) -> void: _save_layout())
	_inner_split.dragged.connect(func(_offset: int) -> void: _save_layout())
	set_tool("brush")
	_changed()
	_saved_snapshot = _snapshot()
	_show_map_corner.call_deferred()

## Size everything that follows the board: the working surface, the rendered
## map, the relief and the passes over it. Materials are rebuilt (they know
## the relief's texel size).
func _apply_canvas_size() -> void:
	_canvas_size = _map_cells * ForgeDocument.DEFAULT_PX_PER_CELL
	var margin := Vector2(CANVAS_MARGIN, CANVAS_MARGIN)
	_holder.custom_minimum_size = Vector2(_canvas_size) + margin * 2.0
	_holder.size = _holder.custom_minimum_size
	_viewport.size = Vector2i((Vector2(_canvas_size) * _render_scale).round())
	_canvas_container.size = Vector2(_viewport.size)
	var passes: Array = [_relief]
	passes.append_array(_relief_passes)
	for pass_viewport in passes:
		if pass_viewport == null:
			continue
		pass_viewport.size = _canvas_size
		for child in pass_viewport.get_children():
			if child is ColorRect:
				child.size = Vector2(_canvas_size)
	for rect in [_relief_shadow_rect, _grade_rect]:
		if rect != null:
			rect.size = Vector2(_viewport.size)
	if _relief_shadow_rect != null:
		(_relief_shadow_rect.material as ShaderMaterial).set_shader_parameter("map_px", Vector2(_viewport.size))
	_materials.clear()
	_overlay.queue_redraw()

## Open on the map itself, not on the empty working margin around it.
func _show_map_corner() -> void:
	var scroll := _holder.get_parent() as ScrollContainer
	scroll.scroll_horizontal = int(CANVAS_MARGIN) - 16
	scroll.scroll_vertical = int(CANVAS_MARGIN) - 16

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _save_btn != null:
		_retranslate_save_button()
		_build_palette(true)
		_refresh_list()
		_refresh_properties()
		_refresh_hint()

func _retranslate_save_button() -> void:
	_save_btn.text = tr("Update map") if editing_map else tr("Add to project")
	_width_spin.suffix = tr("cells")
	_height_spin.suffix = tr("cells")

# --- The drawing as a map of the project (feature 025) -------------------------

## Start editing this drawing (a copy: nothing reaches the project until saved).
func open_document(document: ForgeDocument) -> void:
	_features = document.features.duplicate()
	_map_cells = document.size_cells
	_apply_canvas_size()
	_apply_biome(document.biome)
	_mask = null
	_draft = PackedVector2Array()
	_freehand = PackedVector2Array()
	_history.clear()
	_selected_index = -1
	_changed()
	_saved_snapshot = _snapshot()

## The drawing as it is now, detached from the board.
func document() -> ForgeDocument:
	return _as_document().duplicate_document()

## The drawing as a document, sharing the board's own elements.
func _as_document() -> ForgeDocument:
	var doc := ForgeDocument.new()
	doc.features = _features
	doc.size_cells = _map_cells
	doc.biome = _style.biome
	return doc

func is_modified() -> bool:
	return _snapshot() != _saved_snapshot

## Called once the project holds what is on the board.
func mark_saved(message: String) -> void:
	_saved_snapshot = _snapshot()
	_hint.text = message

func _snapshot() -> String:
	return JSON.stringify(_as_document().to_dict())

## The map exactly as exported, without the editing aids.
func render_image() -> Image:
	_overlay.visible = false
	await RenderingServer.frame_post_draw
	var image := _viewport.get_texture().get_image()
	_overlay.visible = true
	return image

# --- Public editing API (what the widgets call, and the tests drive) -----------

## The elements of the drawing, bottom (drawn first) to top.
func elements() -> Array[ForgeFeature]:
	return _features

func selected_index() -> int:
	return _selected_index

func current_tool() -> String:
	return _tool

## One of TOOLS. A painting, polygon or stroke in
## progress is confirmed first rather than lost.
func set_tool(tool_name: String) -> void:
	if not TOOLS.has(tool_name):
		return
	if tool_name != _tool:
		confirm()
	_tool = tool_name
	for key in _tool_buttons:
		(_tool_buttons[key] as Button).set_pressed_no_signal(key == _tool)
	_size_spin.editable = _tool == "brush"
	_build_palette()
	_refresh_hint()
	_overlay.queue_redraw()

## What the brush and polygon paint (an area type), or what the stroke tool
## draws (a stroke type). Choosing a terrain means drawing something new: the
## selection is dropped, and the tool follows the kind of terrain.
func set_terrain(key: String) -> void:
	confirm()
	if ForgePalette.regions().has(key):
		_area_key = key
		if _tool != "brush" and _tool != "polygon":
			set_tool("brush")
	elif ForgePalette.paths().has(key):
		_stroke_key = key
		set_tool("stroke")
	elif ForgePalette.lights().has(key) or ForgePalette.objects().has(key):
		_place_key = key
		set_tool("place")
	elif ForgePalette.walls().has(key):
		_wall_key = key
		set_tool("wall")
	elif ForgePalette.buildings().has(key):
		_roof_key = key
		set_tool("build")
	else:
		return
	select_element(-1)
	_sync_swatches()

func brush_radius() -> float:
	return float(_size_spin.value)

func set_brush_radius(radius: float) -> void:
	_size_spin.value = radius

## Paint (or erase) along `points` with the brush. With an area selected the
## painting repaints that area; otherwise it makes new ones. Nothing changes in
## the drawing until confirm().
func paint(points: PackedVector2Array, add := true) -> void:
	if points.is_empty():
		return
	if _mask == null:
		_start_painting()
	_mask.stroke(points, brush_radius(), add)
	_mask_preview = _mask.rings()
	_refresh_hint()
	_overlay.queue_redraw()

func is_painting() -> bool:
	return _mask != null

## A freehand stroke (road, river, trail), pending until confirm().
func draw_stroke(points: PackedVector2Array) -> void:
	_freehand = points
	_refresh_hint()
	_overlay.queue_redraw()

## Put a fire of the chosen kind at `point` (feature 031): one click, done.
func place(point: Vector2) -> void:
	confirm()
	_remember()
	var feature := ForgeFeature.make("light" if ForgePalette.lights().has(_place_key) else "object",
		_place_key, PackedVector2Array([point]), _place_seed)
	_place_seed = randi_range(1, 99999)
	if feature.mode == "object":
		feature.angle = _place_angle
	feature.name = _free_name(_place_key)
	_features.append(feature)
	_selected_index = _features.size() - 1
	_changed()

## Put up a building between two opposite corners (feature 056), on the grid
## lines unless `snap` is off. Less than a cell wide or deep, it is no building.
func place_building(from: Vector2, to: Vector2, snap := true) -> void:
	confirm()
	var corners := ForgeBuilding.dragged(from, to, snap)
	if corners.is_empty():
		return
	_remember()
	var feature := ForgeFeature.make("building", _roof_key, corners, randi_range(1, 99999))
	feature.name = _free_name(_roof_key)
	_features.append(feature)
	_selected_index = _features.size() - 1
	_changed()

func move_building(index: int, by: Vector2, snap := true) -> void:
	var house := _building(index)
	if house != null:
		_set_corners(house, ForgeBuilding.moved(house.anchors, house.angle, by, snap), house.angle)

## Drag one corner of a building to a point; the opposite one stays put.
func resize_building(index: int, corner: int, to: Vector2, snap := true) -> void:
	var house := _building(index)
	if house != null:
		_set_corners(house, ForgeBuilding.resized(house.anchors, house.angle, corner, to, snap), house.angle)

func _building(index: int) -> ForgeFeature:
	if index < 0 or index >= _features.size() or _features[index].mode != "building":
		return null
	return _features[index]

func _set_corners(house: ForgeFeature, corners: PackedVector2Array, angle: int) -> void:
	if corners == house.anchors and angle == house.angle:
		_refresh_properties()
		return
	_remember()
	house.anchors = corners
	house.angle = angle
	_changed()

## The flames over the board, as the table will show them.
func lighting() -> LightLayer:
	return _lighting

## A corner of the polygon or the boundary in progress. A boundary's sits on
## half cells unless `snap` is off.
func add_corner(point: Vector2, snap := true) -> void:
	if _tool == "wall" and snap:
		point = ForgeWall.snapped_point(point)
	_draft.append(point)
	_refresh_hint()
	_overlay.queue_redraw()

## Enter: whatever is in progress becomes part of the drawing.
func confirm() -> void:
	if _mask != null:
		_confirm_painting()
	elif not _draft.is_empty():
		_confirm_polygon()
	elif not _freehand.is_empty():
		_confirm_stroke()

## Esc: whatever is in progress is dropped; with nothing in progress, the
## selection is.
func cancel() -> void:
	if _building_from != Vector2.INF:
		_building_from = Vector2.INF
	elif _mask != null or not _draft.is_empty() or not _freehand.is_empty():
		_mask = null
		_mask_preview.clear()
		_brushing = false
		_draft = PackedVector2Array()
		_freehand = PackedVector2Array()
		_drawing_freehand = false
	else:
		select_element(-1)
	_refresh_hint()
	_overlay.queue_redraw()

func select_element(index: int) -> void:
	if index >= _features.size() or (index >= 0 and not _features[index].visible):
		index = -1
	_selected_index = index
	_drag_anchor = -1
	_refresh_list()
	_refresh_properties()
	_refresh_hint()
	_overlay.queue_redraw()

func delete_element(index: int) -> void:
	if index < 0 or index >= _features.size():
		return
	_remember()
	_features.remove_at(index)
	if _selected_index == index:
		_selected_index = -1
	elif _selected_index > index:
		_selected_index -= 1
	_changed()

func rename_element(index: int, new_name: String) -> void:
	if index < 0 or index >= _features.size():
		return
	var feature := _features[index]
	var clean := new_name.strip_edges()
	if clean == "":
		# An empty name falls back to the default one, not to nothing.
		feature.name = ""
		var others: Array[ForgeFeature] = _features.duplicate()
		others.remove_at(index)
		var doc := ForgeDocument.new()
		doc.features = others
		clean = doc.next_name(feature.key)
	if clean == feature.name:
		_refresh_list()
		return
	_remember()
	feature.name = clean
	_refresh_list()

func set_element_visible(index: int, shown: bool) -> void:
	if index < 0 or index >= _features.size() or _features[index].visible == shown:
		return
	_remember()
	_features[index].visible = shown
	if not shown and _selected_index == index:
		_selected_index = -1
	_changed()

## Move an element to another place in the drawing order (indices count from
## the bottom: the last element is drawn on top).
func move_element(from: int, to: int) -> void:
	if from < 0 or from >= _features.size():
		return
	to = clampi(to, 0, _features.size() - 1)
	if from == to:
		return
	_remember()
	var selected := _selected()
	var feature := _features[from]
	_features.remove_at(from)
	_features.insert(to, feature)
	_selected_index = _features.find(selected) if selected != null else -1
	_changed()

func set_element_type(index: int, key: String) -> void:
	if index < 0 or index >= _features.size():
		return
	var feature := _features[index]
	var table := _types_for(feature)
	if not table.has(key) or feature.key == key:
		return
	_remember()
	feature.key = key
	_changed()

## The kinds an element can be turned into: areas into areas, and so on.
static func _types_for(feature: ForgeFeature) -> Dictionary:
	match feature.mode:
		"area": return ForgePalette.regions()
		"light": return ForgePalette.lights()
		"object": return ForgePalette.objects()
		"building": return ForgePalette.buildings()
		"wall": return ForgePalette.walls()
	return ForgePalette.paths()

## Turn a light (feature 031) in 45-degree steps, or a building (feature 056) in
## 15-degree ones, round the full circle.
func set_element_angle(index: int, degrees: int) -> void:
	var house := _building(index)
	if house != null:
		var turn := ForgeBuilding.nearest_step(degrees)
		var corners := house.anchors if turn == house.angle else ForgeBuilding.turned(house.anchors, turn)
		_set_corners(house, corners, turn)
		return
	if index < 0 or index >= _features.size():
		return
	if _has_rows(_features[index]) or _features[index].mode == "object":
		var rows := ForgeBuilding.nearest_step(degrees)
		if rows == _features[index].angle:
			_refresh_properties()
			return
		_remember()
		_features[index].angle = rows
		_changed()
		return
	if _features[index].mode != "light":
		return
	var angle := posmod(int(round(degrees / 45.0)) * 45, 360)
	if _features[index].angle == angle:
		_refresh_properties()
		return
	_remember()
	_features[index].angle = angle
	_changed()

## Whether an element is an area with rows, that can be laid either way.
func _has_rows(feature: ForgeFeature) -> bool:
	return feature.mode == "area" and bool(ForgePalette.regions().get(feature.key, {}).get("turns", false))

func set_element_density(index: int, density: float) -> void:
	if index < 0 or index >= _features.size() or is_equal_approx(_features[index].density, density):
		return
	_remember()
	_features[index].density = density
	_changed()

func set_element_seed(index: int, value: int) -> void:
	if index < 0 or index >= _features.size() or _features[index].seed == value:
		return
	_remember()
	_features[index].seed = value
	_changed()

## The map's size in cells.
func map_size() -> Vector2i:
	return _map_cells

## Resize the map. Elements stay where they are, anchored to the top-left
## corner: what falls outside stays in the working margin, not lost.
func set_map_size(cells: Vector2i) -> void:
	cells = Vector2i(clampi(cells.x, ForgeDocument.MIN_CELLS, ForgeDocument.MAX_CELLS),
		clampi(cells.y, ForgeDocument.MIN_CELLS, ForgeDocument.MAX_CELLS))
	if cells == _map_cells:
		_refresh_properties()
		return
	confirm()
	_remember()
	_map_cells = cells
	_apply_canvas_size()
	_changed()

## The biome the map is drawn in (feature 030).
func biome() -> String:
	return _style.biome

## Draw the whole map in another biome: the same drawing, another world.
func set_biome(name: String) -> void:
	if not ForgeStyle.BIOMES.has(name) or name == _style.biome:
		return
	confirm()
	_remember()
	_apply_biome(name)
	_changed()

## Switch the style: materials, grade and swatches all come from it.
func _apply_biome(name: String) -> void:
	_style = ForgeStyle.for_biome(name)
	_materials.clear()
	if _grade_rect != null:
		var grade_mat := _grade_rect.material as ShaderMaterial
		for param in _style.grade:
			grade_mat.set_shader_parameter(param, float(_style.grade[param]))
	if _palette != null:
		_build_palette(true)

func grid_visible() -> bool:
	return _grid_on

## The grid: one square per cell, as on the table. An editing aid, never in
## the saved image.
func set_grid_visible(shown: bool) -> void:
	_grid_on = shown
	_grid_btn.set_pressed_no_signal(shown)
	UILayoutStore.save_layout({"forge_grid": shown})
	_overlay.queue_redraw()

## A new random seed for the selection: same shape, different details.
func reroll_seed() -> void:
	if _selected() == null:
		return
	var value := _features[_selected_index].seed
	while value == _features[_selected_index].seed:
		value = randi_range(1, 99999)
	set_element_seed(_selected_index, value)

## Fill the map with a village or a city (feature 059): see ForgeTown for the
## options. A town just made and not touched since is replaced, not built upon.
func generate_town(options: Dictionary) -> void:
	confirm()
	if _town_edit == _edits:
		undo()
	var town := ForgeTown.generate(_map_cells, _features, options)
	if town.is_empty():
		_town_edit = -1
		_hint.text = tr("No room for a single house here.")
		return
	_remember()
	# Numbered here, once per kind: asking for a free name each time would read
	# the whole drawing again for every house.
	var used := {}
	for feature in _features:
		used[feature.name] = true
	var next := {}
	for feature in town:
		var label := ForgeDocument.type_label(feature.key)
		var n: int = next.get(feature.key, 1)
		while used.has("%s %d" % [label, n]):
			n += 1
		feature.name = "%s %d" % [label, n]
		used[feature.name] = true
		next[feature.key] = n + 1
	for feature in town:
		if ForgeTown.is_bed(feature):
			_features.push_front(feature)
		else:
			_features.append(feature)
	_selected_index = -1
	set_tool("select")
	_changed()
	_town_edit = _edits

func undo() -> void:
	if _mask != null or not _draft.is_empty() or not _freehand.is_empty():
		# Undoing a painting in progress drops it: nothing was committed yet.
		cancel()
		return
	if _history.is_empty():
		return
	var state: Dictionary = JSON.parse_string(_history.pop_back())
	var doc := ForgeDocument.from_dict(state["document"])
	_features = doc.features
	if doc.size_cells != _map_cells:
		_map_cells = doc.size_cells
		_apply_canvas_size()
	if doc.biome != _style.biome:
		_apply_biome(doc.biome)
	_selected_index = int(state["selected"])
	_changed()

# --- Painting, polygons and strokes --------------------------------------------

func _start_painting() -> void:
	_mask = ForgeMask.new(-Vector2(CANVAS_MARGIN, CANVAS_MARGIN),
		Vector2(_canvas_size) + Vector2(CANVAS_MARGIN, CANVAS_MARGIN) * 2.0)
	var target := _selected()
	if target != null and target.mode == "area":
		# Painting with an area selected repaints that area.
		_mask_target = _selected_index
		_mask_key = target.key
		_mask.fill(target.outline())
	else:
		_mask_target = -1
		_mask_key = _area_key

func _confirm_painting() -> void:
	var mask := _mask
	_mask = null
	_mask_preview.clear()
	_brushing = false
	var holes := mask.has_holes()
	var rings := mask.rings()
	var shapes: Array[PackedVector2Array] = []
	for ring in rings:
		var simplified := ForgeGeometry.simplify(ring, OUTLINE_TOLERANCE)
		if simplified.size() >= 3:
			shapes.append(simplified)
	# The biggest part keeps the element being repainted; the rest are new.
	shapes.sort_custom(func(a, b) -> bool: return absf(_ring_area(a)) > absf(_ring_area(b)))
	if _mask_target >= 0 and _mask_target < _features.size():
		_remember()
		var target := _features[_mask_target]
		if shapes.is_empty():
			_features.remove_at(_mask_target)
			_selected_index = -1
		else:
			target.anchors = shapes.pop_front()
			_selected_index = _mask_target
		for shape in shapes:
			_add_area(shape, target.key)
	elif not shapes.is_empty():
		_remember()
		for shape in shapes:
			_add_area(shape, _mask_key)
		_selected_index = _features.size() - shapes.size()
	_changed()
	if holes:
		_hint.text = tr("Areas have no holes: to open one, draw another area (a clearing) over it.")

func _confirm_polygon() -> void:
	var corners := _draft
	_draft = PackedVector2Array()
	if _tool == "wall":
		_confirm_wall(corners)
		return
	if corners.size() < 3:
		_refresh_hint()
		_hint.text = tr("A polygon needs at least 3 corners.")
		_overlay.queue_redraw()
		return
	_remember()
	_add_area(corners, _area_key)
	_selected_index = _features.size() - 1
	_changed()

func _confirm_wall(corners: PackedVector2Array) -> void:
	if corners.size() < 2:
		_refresh_hint()
		_hint.text = tr("A boundary needs at least 2 points.")
		_overlay.queue_redraw()
		return
	_remember()
	var feature := ForgeFeature.make("wall", _wall_key, corners, randi_range(1, 99999))
	feature.name = _free_name(_wall_key)
	_features.append(feature)
	_selected_index = _features.size() - 1
	_changed()

func _confirm_stroke() -> void:
	var line := ForgeGeometry.simplify(_freehand, STROKE_TOLERANCE)
	_freehand = PackedVector2Array()
	_drawing_freehand = false
	if line.size() < 2 or line[0].distance_to(line[line.size() - 1]) < PAINT_STEP:
		_changed()
		return
	_remember()
	var feature := ForgeFeature.make("path", _stroke_key, line, randi_range(1, 99999))
	feature.name = _free_name(_stroke_key)
	_features.append(feature)
	_selected_index = _features.size() - 1
	_changed()

func _add_area(ring: PackedVector2Array, key: String) -> void:
	var feature := ForgeFeature.make("area", key, ring, randi_range(1, 99999))
	feature.name = _free_name(key)
	_features.append(feature)

func _free_name(key: String) -> String:
	var doc := ForgeDocument.new()
	doc.features = _features
	return doc.next_name(key)

static func _ring_area(points: PackedVector2Array) -> float:
	var total := 0.0
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		total += a.x * b.y - b.x * a.y
	return total * 0.5

## Remember the drawing as it is, before a change, for undo.
func _remember() -> void:
	_history.append(JSON.stringify({"document": _as_document().to_dict(), "selected": _selected_index}))
	if _history.size() > HISTORY_LIMIT:
		_history.pop_front()

## After any change to the drawing: redraw it and every view of it.
func _changed() -> void:
	_edits += 1
	if _selected_index >= _features.size():
		_selected_index = -1
	_rebuild()
	_refresh_list()
	_refresh_properties()
	_refresh_hint()
	_undo_btn.disabled = _history.is_empty() and _mask == null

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
	if event is InputEventMouseMotion:
		_on_mouse_moved(_to_canvas((event as InputEventMouseMotion).position))
		return
	var mb := event as InputEventMouseButton
	if mb == null:
		return
	var at := _to_canvas(mb.position)
	_cursor = at
	# Ctrl + wheel sizes the brush; the plain wheel keeps scrolling the canvas.
	if mb.pressed and mb.ctrl_pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		var step := 2.0 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -2.0
		set_brush_radius(brush_radius() + step)
		_overlay.accept_event()
		_overlay.queue_redraw()
		return
	if mb.pressed:
		_overlay.grab_focus()
	match _tool:
		"select": _select_button(mb, at)
		"brush": _brush_button(mb, at)
		"polygon": _polygon_button(mb, at)
		"stroke": _stroke_button(mb, at)
		"build": _build_button(mb, at)
		"wall": _wall_button(mb, at)
		"place":
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				place(at)
	_overlay.queue_redraw()

func _on_mouse_moved(at: Vector2) -> void:
	_cursor = at
	_cursor_on = true
	# A button released outside the window never comes back as a release here,
	# which would otherwise leave a handle or a brush stuck to the mouse.
	var held := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if not held:
		_end_drag()
	if _building_drag != "":
		_drag_building(at)
	elif _drag_anchor >= 0:
		_move_anchor(at)
	elif _brushing:
		paint(PackedVector2Array([_brush_last, at]), _brush_adds)
		_brush_last = at
	elif _drawing_freehand:
		if _freehand.is_empty() or at.distance_to(_freehand[_freehand.size() - 1]) >= PAINT_STEP:
			_freehand.append(at)
	_overlay.queue_redraw()

func _end_drag() -> void:
	if (_drag_anchor >= 0 or _building_drag != "") and _drag_moved:
		_changed()
	_building_drag = ""
	_building_from = Vector2.INF
	_drag_anchor = -1
	_drag_moved = false
	_brushing = false
	_drawing_freehand = false

func _select_button(mb: InputEventMouseButton, at: Vector2) -> void:
	if mb.button_index == MOUSE_BUTTON_LEFT:
		if not mb.pressed:
			_end_drag()
		elif mb.double_click:
			_insert_anchor(at)
		else:
			_press_select(at)
	elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
		_remove_anchor(at)

func _brush_button(mb: InputEventMouseButton, at: Vector2) -> void:
	if mb.button_index != MOUSE_BUTTON_LEFT and mb.button_index != MOUSE_BUTTON_RIGHT:
		return
	if not mb.pressed:
		_brushing = false
		return
	_brushing = true
	_brush_adds = mb.button_index == MOUSE_BUTTON_LEFT and not mb.shift_pressed
	_brush_last = at
	paint(PackedVector2Array([at]), _brush_adds)

func _polygon_button(mb: InputEventMouseButton, at: Vector2) -> void:
	if not mb.pressed:
		return
	if mb.button_index == MOUSE_BUTTON_LEFT:
		# Clicking the first corner again closes the shape.
		if _draft.size() >= 3 and at.distance_to(_draft[0]) <= HANDLE_RADIUS:
			confirm()
		else:
			add_corner(at)
	elif mb.button_index == MOUSE_BUTTON_RIGHT:
		confirm()

func _wall_button(mb: InputEventMouseButton, at: Vector2) -> void:
	if not mb.pressed:
		return
	if mb.button_index == MOUSE_BUTTON_RIGHT:
		confirm()
	elif mb.button_index == MOUSE_BUTTON_LEFT:
		var point := ForgeWall.snapped_point(at) if _snapping() else at
		if _draft.size() >= 3 and point.distance_to(_draft[0]) <= HANDLE_RADIUS:
			# Back to the first corner: a closed ring.
			_draft.append(_draft[0])
			confirm()
		elif _draft.is_empty() or not point.is_equal_approx(_draft[_draft.size() - 1]):
			add_corner(point, false)

func _stroke_button(mb: InputEventMouseButton, at: Vector2) -> void:
	if mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if mb.pressed:
		# A new gesture replaces a stroke drawn but not confirmed.
		_drawing_freehand = true
		_freehand = PackedVector2Array([at])
	else:
		_drawing_freehand = false
	_refresh_hint()

func _build_button(mb: InputEventMouseButton, at: Vector2) -> void:
	if mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if mb.pressed:
		_building_from = at
	elif _building_from != Vector2.INF:
		var from := _building_from
		_building_from = Vector2.INF
		place_building(from, at, _snapping())

## Alt lets go of the grid.
func _snapping() -> bool:
	return not Input.is_key_pressed(KEY_ALT)

func _on_canvas_exited() -> void:
	_cursor_on = false
	_overlay.queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	var ke := event as InputEventKey
	if ke == null or not ke.pressed or ke.echo:
		return
	# Typing a name in the list owns the keyboard.
	var focused := get_viewport().gui_get_focus_owner()
	if focused is LineEdit or focused is SpinBox:
		return
	var handled := true
	if ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER:
		confirm()
	elif ke.keycode == KEY_ESCAPE:
		cancel()
	elif ke.keycode == KEY_Z and ke.ctrl_pressed:
		undo()
	elif ke.keycode == KEY_DELETE and _selected() != null and not is_painting():
		delete_element(_selected_index)
	elif ke.keycode == KEY_V and not ke.ctrl_pressed:
		set_tool("select")
	elif ke.keycode == KEY_B and not ke.ctrl_pressed:
		set_tool("brush")
	elif ke.keycode == KEY_P and not ke.ctrl_pressed:
		set_tool("polygon")
	elif ke.keycode == KEY_S and not ke.ctrl_pressed:
		set_tool("stroke")
	elif ke.keycode == KEY_H and not ke.ctrl_pressed:
		set_tool("build")
	elif ke.keycode == KEY_W and not ke.ctrl_pressed:
		set_tool("wall")
	elif ke.keycode == KEY_R and not ke.ctrl_pressed and _tool == "place":
		_place_angle = posmod(_place_angle + 90, 360)
		_overlay.queue_redraw()
	elif ke.keycode == KEY_R and not ke.ctrl_pressed and _selected() != null and _selected().mode == "object":
		set_element_angle(_selected_index, _selected().angle + 90)
	elif ke.keycode == KEY_R and not ke.ctrl_pressed and _building(_selected_index) != null and _building_drag == "":
		set_element_angle(_selected_index, _selected().angle + 90)
	elif ke.keycode == KEY_L and not ke.ctrl_pressed:
		set_tool("place")
	else:
		handled = false
	if handled:
		accept_event()

# --- Selection and anchor editing --------------------------------------------

func _press_select(at: Vector2) -> void:
	# Grabbing a handle of what is already selected beats re-picking, so a handle
	# lying over another shape stays reachable.
	var current := _selected()
	if current != null and current.mode == "building":
		if at.distance_to(ForgeBuilding.turn_handle(current.anchors)) <= HANDLE_RADIUS:
			_grab_building("turn", at)
			return
		var corner := current.anchor_at(at, HANDLE_RADIUS)
		if corner >= 0:
			_grab_building("resize", at)
			_drag_anchor = corner
			return
	elif current != null:
		var anchor := current.anchor_at(at, HANDLE_RADIUS)
		if anchor >= 0:
			_remember()
			_drag_anchor = anchor
			_drag_moved = false
			return
	# Topmost first: pick what the master can actually see at that point.
	for i in range(_features.size() - 1, -1, -1):
		if _features[i].visible and _features[i].contains(at, _path_width(_features[i])):
			select_element(i)
			if _features[i].mode == "building":
				_grab_building("move", at)
			# A fire is only its point: picking it up is already grabbing it.
			if _features[i].mode == "light" or _features[i].mode == "object":
				_remember()
				_drag_anchor = 0
				_drag_moved = false
			return
	select_element(-1)

func _grab_building(how: String, at: Vector2) -> void:
	_building_drag = how
	_grabbed_at = at
	_grabbed_corners = _selected().anchors
	_drag_moved = false

## The building follows the mouse. The drawing is remembered for undo only once
## something really changes: a click alone is not an edit.
func _drag_building(at: Vector2) -> void:
	var house := _building(_selected_index)
	if house == null:
		return
	var corners := house.anchors
	var angle := house.angle
	match _building_drag:
		"move":
			# A hand is never quite still: a click must not nudge a house that
			# stands off the grid.
			if not _drag_moved and at.distance_to(_grabbed_at) < PAINT_STEP:
				return
			corners = ForgeBuilding.moved(_grabbed_corners, angle, at - _grabbed_at, _snapping())
		"resize":
			corners = ForgeBuilding.resized(_grabbed_corners, angle, _drag_anchor, at, _snapping())
		"turn":
			var towards := at - ForgeBuilding.centre_of(_grabbed_corners)
			angle = ForgeBuilding.nearest_step(rad_to_deg(towards.angle()) + 90.0)
			if angle != house.angle:
				corners = ForgeBuilding.turned(_grabbed_corners, angle)
	if corners == house.anchors and angle == house.angle:
		return
	if not _drag_moved:
		_remember()
	_drag_moved = true
	house.anchors = corners
	house.angle = angle
	_rebuild()

func _move_anchor(to: Vector2) -> void:
	var feature := _selected()
	if feature == null or _drag_anchor < 0 or _drag_anchor >= feature.anchors.size():
		return
	if feature.mode == "wall":
		var point := ForgeWall.snapped_point(to) if _snapping() else to
		if point.is_equal_approx(feature.anchors[_drag_anchor]):
			return
		feature.anchors = ForgeWall.with_point(feature.anchors, _drag_anchor, point)
	else:
		feature.anchors[_drag_anchor] = to
	_drag_moved = true
	_rebuild()

func _insert_anchor(at: Vector2) -> void:
	var feature := _selected()
	if feature == null:
		return
	var index := feature.edge_insert_index(at, EDGE_GRAB)
	if index < 0:
		return
	_remember()
	feature.insert_anchor(index, at)
	_changed()

func _remove_anchor(at: Vector2) -> void:
	var feature := _selected()
	if feature == null:
		return
	var index := feature.anchor_at(at, HANDLE_RADIUS)
	if index < 0 or feature.anchors.size() <= feature.min_anchors():
		return
	_remember()
	feature.remove_anchor(index)
	_changed()

func _path_width(feature: ForgeFeature) -> float:
	if feature.mode == "wall":
		return float(ForgePalette.walls().get(feature.key, {}).get("width", 0.0)) * 0.5
	if feature.mode != "path":
		return 0.0
	var cfg: Dictionary = ForgePalette.paths().get(feature.key, {})
	return float(cfg.get("width", 20.0))

# --- Tool bar and palette ------------------------------------------------------

func _build_tool_bar() -> void:
	var icons := {"select": ICON_SELECT, "brush": ICON_BRUSH, "polygon": ICON_POLYGON,
		"stroke": ICON_STROKE, "build": ICON_BUILD, "wall": ICON_WALL, "place": ICON_PLACE}
	for key in _tool_buttons:
		var button: Button = _tool_buttons[key]
		button.icon = icons[key]
		button.pressed.connect(func() -> void: set_tool(key))
	_town_btn.icon = ICON_TOWN
	_town_btn.pressed.connect(func() -> void:
		if _town_popup == null:
			_town_popup = TownPopup.new()
			_town_popup.requested.connect(generate_town)
			add_child(_town_popup)
		_town_popup.open_under(_town_btn))
	_undo_btn.icon = ICON_UNDO
	_undo_btn.pressed.connect(undo)
	_grid_btn.icon = ICON_GRID
	_grid_btn.toggled.connect(func(on: bool) -> void: set_grid_visible(on))
	_reroll_btn.icon = ICON_REROLL
	_size_spin.value_changed.connect(func(_v: float) -> void: _overlay.queue_redraw())

## The kinds a tool can draw; the select tool draws nothing, so it keeps showing
## what the last tool did.
static func _kinds_of(tool_name: String) -> Dictionary:
	match tool_name:
		"brush", "polygon": return ForgePalette.regions()
		"stroke": return ForgePalette.paths()
		"build": return ForgePalette.buildings()
		"wall": return ForgePalette.walls()
		"place": return ForgePalette.lights().merged(ForgePalette.objects())
	return {}

## What the palette offers right now.
func palette_keys() -> Array:
	return _swatches.keys()

## A swatch for everything the current tool can draw (feature 057: there are too
## many kinds for one row), each a small piece of what it looks like.
func _build_palette(again := false) -> void:
	var tool_name := _tool if _tool != "select" else _palette_tool
	if tool_name == "":
		tool_name = "brush"
	if not again and _kinds_of(tool_name).keys() == _swatches.keys():
		_sync_swatches()
		return
	_palette_tool = tool_name
	for child in _palette.get_children():
		_palette.remove_child(child)
		child.queue_free()
	_swatches.clear()
	for key in _kinds_of(tool_name):
		var swatch := Button.new()
		swatch.theme_type_variation = &"ToolButton"
		swatch.toggle_mode = true
		swatch.icon = swatch_texture(key)
		swatch.expand_icon = true
		swatch.custom_minimum_size = Vector2(30, 30)
		swatch.add_theme_constant_override("icon_max_width", 24)
		if tool_name == "place":
			# Small dark things on a dark bar.
			for state in ["normal", "hover", "pressed", "hover_pressed"]:
				swatch.add_theme_color_override("icon_%s_color" % state, Color(1.5, 1.5, 1.5))
		swatch.tooltip_text = ForgeDocument.type_label(key)
		swatch.pressed.connect(func() -> void: set_terrain(key))
		_palette.add_child(swatch)
		_swatches[key] = swatch
	_sync_swatches()

func _sync_swatches() -> void:
	for key in _swatches:
		var current := _area_key
		if ForgePalette.paths().has(key):
			current = _stroke_key
		elif ForgePalette.lights().has(key) or ForgePalette.objects().has(key):
			current = _place_key
		elif ForgePalette.buildings().has(key):
			current = _roof_key
		elif ForgePalette.walls().has(key):
			current = _wall_key
		(_swatches[key] as Button).set_pressed_no_signal(key == current)

## A small picture of a terrain or stroke type, from the style's own texture.
func swatch_texture(key: String) -> Texture2D:
	if ForgePalette.lights().has(key):
		return load(ForgeStyle.PROPS_DIR + str(ForgePalette.lights()[key]["prop"]))
	if ForgePalette.objects().has(key):
		return ForgeObjects.swatch(key)
	if ForgePalette.walls().has(key):
		return {"fence": preload("res://assets/ui/forge/fence.svg"), "hedge": preload("res://assets/ui/forge/hedge.svg"),
			"palisade": preload("res://assets/ui/forge/palisade.svg"), "wall": ICON_WALL}[key]
	if ForgePalette.buildings().has(key):
		return ForgeRoofs.swatch(_style.roofs[key], _style.roof_weather)
	var look := _style.look(key)
	if bool(look.get("water", false)):
		var gradient := Gradient.new()
		gradient.set_color(0, look["shallow"])
		gradient.set_color(1, look["deep"])
		var water := GradientTexture2D.new()
		water.gradient = gradient
		water.fill = GradientTexture2D.FILL_RADIAL
		water.fill_from = Vector2(1, 1)
		water.fill_to = Vector2(0, 0)
		water.width = 48
		water.height = 48
		return water
	var albedo: Texture2D = load(str(look["albedo"]))
	var piece := AtlasTexture.new()
	piece.atlas = albedo
	# A corner of the photo, about as much as a few cells of the map.
	var side := minf(albedo.get_width(), 360.0)
	piece.region = Rect2(0, 0, side, side)
	return piece

# --- Element list ----------------------------------------------------------------

## One row per element, topmost-drawn first: [swatch] name [eye] [bin].
func _refresh_list() -> void:
	if _element_rows == null:
		return
	for child in _element_rows.get_children():
		_element_rows.remove_child(child)
		child.queue_free()
	for index in range(_features.size() - 1, -1, -1):
		_element_rows.add_child(_make_row(index))
	_empty_list.visible = _features.is_empty()

func _make_row(index: int) -> PanelContainer:
	var feature := _features[index]
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", _row_style(index == _selected_index))
	frame.mouse_filter = Control.MOUSE_FILTER_STOP
	frame.tooltip_text = tr("Drag to change what is drawn on top")
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	frame.add_child(row)

	var icon := TextureRect.new()
	icon.texture = swatch_texture(feature.key)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	icon.custom_minimum_size = Vector2(18, 18)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_PASS
	icon.modulate.a = 1.0 if feature.visible else 0.4
	row.add_child(icon)

	var name_edit := LineEdit.new()
	name_edit.text = feature.name
	name_edit.flat = true
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.select_all_on_focus = true
	name_edit.tooltip_text = tr("Click to rename")
	name_edit.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	if not feature.visible:
		name_edit.add_theme_color_override("font_color", AppTheme.TEXT_DIM)
	name_edit.focus_entered.connect(func() -> void:
		if _selected_index != index and feature.visible:
			_select_from_list(index))
	name_edit.text_submitted.connect(func(text: String) -> void:
		rename_element(index, text)
		name_edit.release_focus())
	name_edit.focus_exited.connect(func() -> void:
		if index < _features.size() and _features[index] == feature and name_edit.text != feature.name:
			rename_element(index, name_edit.text))
	row.add_child(name_edit)

	var eye := Button.new()
	eye.theme_type_variation = &"ToolButton"
	eye.icon = ICON_EYE if feature.visible else ICON_EYE_OFF
	eye.tooltip_text = tr("Hide") if feature.visible else tr("Show")
	eye.pressed.connect(func() -> void: set_element_visible(index, not feature.visible))
	row.add_child(eye)

	var bin := Button.new()
	bin.theme_type_variation = &"ToolButton"
	bin.icon = ICON_TRASH
	bin.tooltip_text = tr("Delete")
	bin.pressed.connect(func() -> void: delete_element(index))
	row.add_child(bin)

	frame.gui_input.connect(func(event: InputEvent) -> void:
		var mb := event as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and feature.visible:
			_select_from_list(index))
	frame.set_drag_forwarding(
		func(_at: Vector2) -> Variant:
			var preview := Label.new()
			preview.text = feature.name
			frame.set_drag_preview(preview)
			return {"forge_element": index},
		func(_at: Vector2, data: Variant) -> bool:
			return data is Dictionary and data.has("forge_element"),
		func(at: Vector2, data: Variant) -> void:
			var from := int(data["forge_element"])
			# Rows run top (drawn last) to bottom: dropping on the top half of
			# a row puts the element above it in the drawing.
			var to := index if at.y >= frame.size.y * 0.5 else index + 1
			if from < to:
				to -= 1
			move_element(from, to))
	return frame

func _select_from_list(index: int) -> void:
	confirm()
	if _tool != "select":
		set_tool("select")
	select_element(index)

## Same as the master window's map list: the selected row is lit, with an
## accent edge.
func _row_style(selected: bool) -> StyleBox:
	var style: StyleBox
	if selected:
		var flat := StyleBoxFlat.new()
		flat.bg_color = AppTheme.PANEL_HI
		flat.border_color = AppTheme.ACCENT
		flat.border_width_left = 3
		flat.corner_radius_top_right = 3
		flat.corner_radius_bottom_right = 3
		style = flat
	else:
		style = StyleBoxEmpty.new()
	style.content_margin_left = 5
	style.content_margin_right = 2
	style.content_margin_top = 1
	style.content_margin_bottom = 1
	return style

# --- Properties ------------------------------------------------------------------

func _refresh_properties() -> void:
	if _properties == null:
		return
	var feature := _selected()
	_no_selection.visible = feature == null
	_properties.visible = feature != null
	_map_properties.visible = feature == null
	if feature == null:
		_syncing = true
		_width_spin.value = _map_cells.x
		_height_spin.value = _map_cells.y
		_biome_option.clear()
		for name in ForgeStyle.BIOMES:
			_biome_option.add_item(ForgeStyle.biome_label(name))
		_biome_option.select(ForgeStyle.BIOMES.find(_style.biome))
		_syncing = false
		return
	_syncing = true
	_type_option.clear()
	var table := _types_for(feature)
	for key in table:
		_type_option.add_icon_item(swatch_texture(key), ForgeDocument.type_label(key))
		_type_option.set_item_metadata(_type_option.item_count - 1, key)
		if key == feature.key:
			_type_option.select(_type_option.item_count - 1)
	_density_spin.value = feature.density
	_density_spin.editable = feature.mode == "area"
	_seed_spin.value = feature.seed
	# A fire has no density nor randomness, but a direction.
	var light := feature.mode == "light"
	# An object turns freely too, and its seed picks its version.
	var building := feature.mode == "building" or feature.mode == "object"
	for node in [_density_label, _density_spin]:
		node.visible = not light and not building
	for node in [_seed_label, _seed_row]:
		node.visible = not light
	var rows := _has_rows(feature)
	_angle_label.visible = light or building or rows
	_angle_spin.visible = light or building or rows
	_angle_spin.step = 45 if light else ForgeBuilding.ANGLE_STEP
	_angle_spin.max_value = 360 - _angle_spin.step
	_angle_spin.tooltip_text = tr("Which way it is turned (R: a quarter turn)") if building \
		else tr("Which way its rows run") if rows \
		else tr("Which way it faces: a torch hangs on the wall behind it")
	_angle_spin.value = feature.angle
	_syncing = false

func _on_type_chosen(item: int) -> void:
	if not _syncing:
		set_element_type(_selected_index, str(_type_option.get_item_metadata(item)))

func _on_density_changed(value: float) -> void:
	if not _syncing:
		set_element_density(_selected_index, value)

func _on_seed_changed(value: float) -> void:
	if not _syncing:
		set_element_seed(_selected_index, int(value))

# --- Layout ----------------------------------------------------------------------

## The side panels' sizes, per computer, like the master window's.
func _restore_layout() -> void:
	var layout := UILayoutStore.load_layout()
	if layout.has("forge_left_split"):
		_workspace.split_offset = int(layout["forge_left_split"])
	if layout.has("forge_inner_split"):
		_inner_split.split_offset = int(layout["forge_inner_split"])
	_grid_on = bool(layout.get("forge_grid", true))
	_grid_btn.set_pressed_no_signal(_grid_on)

func _save_layout() -> void:
	UILayoutStore.save_layout({
		"forge_left_split": _workspace.split_offset,
		"forge_inner_split": _inner_split.split_offset,
	})

# --- Rendering ---------------------------------------------------------------

func _rebuild() -> void:
	for child in _board.get_children():
		child.queue_free()
	for child in _relief_board.get_children():
		child.queue_free()
	var plain := Polygon2D.new()
	plain.polygon = PackedVector2Array([Vector2(-8, -8), Vector2(_canvas_size.x + 8, -8),
		Vector2(_canvas_size) + Vector2(8, 8), Vector2(-8, _canvas_size.y + 8)])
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
	var houses: Array[ForgeFeature] = []
	_footprints.clear()
	for feature in _features:
		if feature.mode == "building" and feature.visible:
			houses.append(feature)
			_footprints.append([feature.anchors + PackedVector2Array([feature.anchors[0]]), 0.0, true])
		elif feature.mode == "wall" and feature.visible:
			_footprints.append([feature.anchors, _path_width(feature), false])
		elif feature.mode == "object" and feature.visible:
			var room := feature.footprint()
			_footprints.append([room + PackedVector2Array([room[0]]), 0.0, true])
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
		match feature.mode:
			"area": _build_area(feature)
			"light": _build_light(feature)
			"building", "wall", "object": pass
			_: _build_path(feature)
	_build_bridges()
	_board.add_child(_props_layer)
	_build_standing(houses)
	_lighting.set_area(Rect2(Vector2.ZERO, Vector2(_canvas_size)))
	_lighting.set_lights(_as_document().lights(), float(ForgeDocument.DEFAULT_PX_PER_CELL), Vector2.ZERO)
	_refresh_hint()
	_overlay.queue_redraw()

## Boundaries and buildings, over the trees, which keep off them anyway: a crown
## never hides an eave. All their shadows lie in one group underneath, so that
## overlapping ones do not darken twice.
func _build_standing(houses: Array[ForgeFeature]) -> void:
	var standing := Node2D.new()
	_board.add_child(standing)
	var shadows := CanvasGroup.new()
	shadows.self_modulate = Color(1.0, 1.0, 1.0, _style.shadow_opacity)
	standing.add_child(shadows)
	for feature in _features:
		if feature.mode != "wall" or not feature.visible:
			continue
		if feature.key == "hedge":
			_build_hedge(feature, standing)
		else:
			ForgeWall.build(feature, _clear_paths, standing, shadows, _style, _render_scale, _edge_noise)
	for feature in _features:
		if feature.visible and (feature.mode == "object" or _is_lamp(feature)):
			ForgeObjects.build(feature.key, feature.anchors[0], feature.angle, feature.seed,
				standing, shadows, _style, _render_scale, _edge_noise)
	ForgeRoofs.build(houses, standing, shadows, _style, _render_scale, _edge_noise)

## A light that is an object too, standing in the open.
func _is_lamp(feature: ForgeFeature) -> bool:
	return feature.mode == "light" and bool(ForgePalette.lights().get(feature.key, {}).get("stands", false))

## A hedge is a row of bushes, clipped to one size.
func _build_hedge(feature: ForgeFeature, layer: Node2D) -> void:
	var cfg: Dictionary = ForgePalette.walls()["hedge"]
	var props: Array = _style.hedge["props"]
	var sizes: Array = _style.hedge["scale"]
	var places: Array = []
	_rng.seed = feature.seed
	for piece in ForgeWall.pieces(feature.anchors, _clear_paths, float(cfg["room"])):
		var steps := ForgeWall.post_count(piece[0].distance_to(piece[1]), 11.0)
		for i in steps + 1:
			places.append(ForgeGeometry.Placement.new(
				piece[0].lerp(piece[1], float(i) / steps) + Vector2(_rng.randf_range(-2.0, 2.0), _rng.randf_range(-2.0, 2.0)),
				_rng.randf_range(float(sizes[0]), float(sizes[1])), _rng.randi_range(0, props.size() - 1)))
	var row := Node2D.new()
	row.name = "Wall_hedge"
	layer.add_child(row)
	_add_props(props, places, float(cfg["height"]) / float(sizes[1]), _style.hedge["tint"], row, true)

## The style's small stones, over the whole map: the same ones on every redraw.
func _strew_clutter() -> void:
	var files: Array = _style.clutter.get("props", [])
	if files.is_empty():
		return
	_noise.seed = 2026
	_rng.seed = 2026
	var field := PackedVector2Array([Vector2.ZERO, Vector2(_canvas_size.x, 0),
		Vector2(_canvas_size), Vector2(0, _canvas_size.y)])
	var places := ForgeGeometry.scatter(field, float(_style.clutter["spacing"]), 0.0,
		_style.clutter["scale"], files.size(), _noise, _rng)
	# Under everything drawn later: a lake or a road covers its stones.
	_add_props(files, places, float(_style.clutter["height"]), Color.WHITE, _board)

func _make_ground() -> Polygon2D:
	var poly := Polygon2D.new()
	poly.polygon = PackedVector2Array([
		Vector2(-8, -8), Vector2(_canvas_size.x + 8, -8),
		Vector2(_canvas_size) + Vector2(8, 8), Vector2(-8, _canvas_size.y + 8)])
	poly.material = _terrain_material(_style.ground)
	return poly

# --- The style (feature 026) ---------------------------------------------------

## One shader material per terrain, shared by every shape of that terrain.
func _terrain_material(key: String, stroke := false, angle := 0) -> ShaderMaterial:
	var cache_key := key + ("|stroke" if stroke else "") + ("|%d" % angle if angle != 0 else "")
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
	mat.set_shader_parameter("lay", Vector2.from_angle(deg_to_rad(angle)))
	mat.set_shader_parameter("tint", look["tint"])
	mat.set_shader_parameter("saturation", float(look["saturation"]))
	mat.set_shader_parameter("relief_tex", _relief_smooth.get_texture())
	mat.set_shader_parameter("has_relief", true)
	mat.set_shader_parameter("relief_texel", Vector2.ONE / Vector2(_canvas_size))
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
	_grade_rect = rect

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
	_relief.size = _canvas_size
	_relief.use_hdr_2d = true
	_relief.disable_3d = true
	_relief.transparent_bg = false
	_relief.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_relief_board = Node2D.new()
	_relief.add_child(_relief_board)
	add_child(_relief)
	var across := _blur_pass("ReliefAcross", _relief.get_texture(), Vector2(1, 0))
	_relief_smooth = _blur_pass("ReliefSmooth", across.get_texture(), Vector2(0, 1))
	_relief_passes = [across, _relief_smooth]

## One pass of the relief's blur, into a viewport of its own.
func _blur_pass(pass_name: String, source: Texture2D, direction: Vector2) -> SubViewport:
	var pass_viewport := SubViewport.new()
	pass_viewport.name = pass_name
	pass_viewport.size = _canvas_size
	pass_viewport.use_hdr_2d = true
	pass_viewport.disable_3d = true
	pass_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var rect := ColorRect.new()
	rect.size = Vector2(_canvas_size)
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
	_relief_shadow_rect = rect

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

## A terrain laid over a ring: solid inside, blending out across its border.
func _lay_terrain(ring: PackedVector2Array, key: String, angle := 0) -> void:
	var look := _style.look(key)
	var feather := float(look["feather"]) / _render_scale
	# The fill reaches well under the band's inner half, where the band is still
	# nearly opaque, so the two meet without a gap even where the band's edge
	# strays from an exact inset.
	for filled in ForgeGeometry.offset_closed(ring, -feather * 0.35):
		var poly := Polygon2D.new()
		poly.polygon = filled
		poly.material = _terrain_material(key, false, angle)
		_board.add_child(poly)
	var strip := ForgeGeometry.feather_strip(ring, feather)
	if (strip["indices"] as PackedInt32Array).is_empty():
		return
	var band := MeshInstance2D.new()
	band.mesh = ForgeGeometry.strip_mesh(strip)
	band.material = _terrain_material(key, false, angle)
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
			_lay_terrain(ring, feature.key, feature.angle)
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
## `planted` props were put there on purpose: nothing clears them away.
## Pictures are drawn at the map's resolution, one pixel for one pixel at scale 1.
func _add_props(files: Array, places: Array, height: float, tint := Color.WHITE,
		layer: Node = null, planted := false) -> void:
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
			return planted or _off_buildings(place.position, size.x * 0.3 * place.scale) \
				and ForgeGeometry.outside_all(place.position, _covering) \
				and ForgeGeometry.clear_of(place.position, _clear_paths, size.x * 0.2 * place.scale))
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

## Whether a prop whose crown reaches `reach` stands clear of every building and
## every boundary.
func _off_buildings(point: Vector2, reach: float) -> bool:
	for footprint in _footprints:
		if footprint[2] and Geometry2D.is_point_in_polygon(point, footprint[0]):
			return false
	return ForgeGeometry.clear_of(point, _footprints, reach)

## A fire's picture (feature 031): stones and logs, or the torch on its
## bracket, turned to face its way. The flame is not drawn here but live over
## the board, so it never ends up frozen in the map's image.
func _build_light(feature: ForgeFeature) -> void:
	var cfg: Dictionary = ForgePalette.lights().get(feature.key, {})
	var file := ForgeStyle.PROPS_DIR + str(cfg.get("prop", ""))
	if cfg.is_empty() or feature.anchors.is_empty() or _is_lamp(feature) or not ResourceLoader.exists(file):
		return
	var sprite := Sprite2D.new()
	sprite.texture = load(file)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.position = feature.anchors[0]
	sprite.rotation = deg_to_rad(feature.angle)
	sprite.scale = Vector2.ONE / _render_scale
	_props_layer.add_child(sprite)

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

const _PAINT := Color(0.4, 0.9, 1.0)
const _ERASE := Color(1.0, 0.45, 0.4)
const _DRAFT := Color(1.0, 0.85, 0.2)

func _draw_overlay() -> void:
	# Draw in map coordinates, so every shape below can ignore the margin.
	_overlay.draw_set_transform(Vector2(CANVAS_MARGIN, CANVAS_MARGIN))
	if _grid_on:
		_draw_grid()
	_draw_margin()

	# Every shape keeps a faint outline whatever tool is active: an area you
	# cannot see is an area you cannot go back and edit.
	for i in _features.size():
		if i == _selected_index or not _features[i].visible:
			continue
		if _mask != null and i == _mask_target:
			continue
		_stroke_shape(_features[i], Color(1, 1, 1, 0.22), 1.0)

	var feature := _selected()
	if feature != null and not (_mask != null and _selected_index == _mask_target):
		if feature.mode == "area":
			var shape := feature.outline()
			if shape.size() >= 3:
				_overlay.draw_colored_polygon(shape, Color(0.35, 0.75, 1.0, 0.10))
		_stroke_shape(feature, Color(0.45, 0.85, 1.0, 0.95), 2.0)
		if _tool == "select" and feature.mode == "building":
			var handle := ForgeBuilding.turn_handle(feature.anchors)
			_overlay.draw_line((feature.anchors[0] + feature.anchors[1]) * 0.5, handle, Color(0.45, 0.85, 1.0, 0.95), 2.0)
			_draw_handle(handle)
			if _building_drag == "resize":
				_draw_size(feature.anchors)
		if _tool == "select":
			for p in feature.anchors:
				_draw_handle(p)

	if _tool == "place" and _cursor_on and ForgePalette.objects().has(_place_key):
		# What the click would put down, where it would.
		_ghost = load(ForgeObjects.files(_place_key, ForgeObjects.variant_of(_place_key, _place_seed))[0])
		var margin := Vector2(CANVAS_MARGIN, CANVAS_MARGIN)
		_overlay.draw_set_transform(margin + _cursor, deg_to_rad(_place_angle), Vector2.ONE / _render_scale)
		_overlay.draw_texture(_ghost, -_ghost.get_size() * 0.5, Color(1, 1, 1, 0.6))
		_overlay.draw_set_transform(margin)

	# The painting in progress: what Enter will make of it.
	for ring in _mask_preview:
		if ring.size() >= 3:
			_overlay.draw_colored_polygon(ring, Color(_PAINT, 0.18))
			_overlay.draw_polyline(ring + PackedVector2Array([ring[0]]), Color(_PAINT, 0.9), 1.5)

	if not _draft.is_empty():
		var pts := _draft
		if _tool == "wall":
			if _cursor_on:
				pts = _draft + PackedVector2Array([ForgeWall.snapped_point(_cursor) if _snapping() else _cursor])
			_overlay.draw_polyline(pts + PackedVector2Array([pts[pts.size() - 1]]),
				Color(_DRAFT, 0.35), float(ForgePalette.walls()[_wall_key]["width"]))
		elif _draft.size() >= 3:
			pts = _draft + PackedVector2Array([_draft[0]])
		if pts.size() >= 2:
			_overlay.draw_polyline(pts, _DRAFT, 2.0)
		for p in _draft:
			_overlay.draw_circle(p, 4.0, _DRAFT)

	if _building_from != Vector2.INF:
		var house := ForgeBuilding.dragged(_building_from, _cursor, _snapping())
		if not house.is_empty():
			_overlay.draw_colored_polygon(house, Color(_DRAFT, 0.25))
			_overlay.draw_polyline(house + PackedVector2Array([house[0]]), _DRAFT, 2.0)
			_draw_size(house)

	if _freehand.size() >= 2:
		var width := float(ForgePalette.paths().get(_stroke_key, {}).get("width", 20.0))
		_overlay.draw_polyline(_freehand, Color(_DRAFT, 0.35), width)
		_overlay.draw_polyline(_freehand, _DRAFT, 1.5)

	if _tool == "brush" and _cursor_on:
		var erasing := Input.is_key_pressed(KEY_SHIFT) or (_brushing and not _brush_adds)
		_overlay.draw_arc(_cursor, brush_radius(), 0.0, TAU, 48, _ERASE if erasing else _PAINT, 1.5)

func _draw_handle(at: Vector2) -> void:
	var hot: bool = _cursor_on and at.distance_to(_cursor) <= HANDLE_RADIUS
	_overlay.draw_circle(at, 6.5, Color(0, 0, 0, 0.6))
	_overlay.draw_circle(at, 5.0, Color(1.0, 0.9, 0.35) if hot else Color(0.45, 0.85, 1.0))

## A building's size in cells, in the middle of it, while it is being sized.
func _draw_size(corners: PackedVector2Array) -> void:
	var size := (ForgeBuilding.size_of(corners) / ForgeBuilding.CELL).snapped(Vector2(0.1, 0.1))
	var text := "%s × %s" % [String.num(size.x, 1).trim_suffix(".0"), String.num(size.y, 1).trim_suffix(".0")]
	var font := _overlay.get_theme_default_font()
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
	var at := ForgeBuilding.centre_of(corners) + Vector2(-wide.x * 0.5, wide.y * 0.3)
	_overlay.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 6, Color(0, 0, 0, 0.8))
	_overlay.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)

## One line per cell edge across the map, faint enough to draw through.
func _draw_grid() -> void:
	var cell := float(ForgeDocument.DEFAULT_PX_PER_CELL)
	var line := Color(1, 1, 1, 0.16)
	var points := PackedVector2Array()
	for x in range(1, _map_cells.x):
		points.append(Vector2(x * cell, 0.0))
		points.append(Vector2(x * cell, _canvas_size.y))
	for y in range(1, _map_cells.y):
		points.append(Vector2(0.0, y * cell))
		points.append(Vector2(_canvas_size.x, y * cell))
	_overlay.draw_multiline(points, line, 1.0)

## Dim everything outside the map and outline the edge, so it is obvious both
## that work can continue out here and exactly where the export will cut.
func _draw_margin() -> void:
	var map_size := Vector2(_canvas_size)
	var m := CANVAS_MARGIN
	var veil := Color(0, 0, 0, 0.45)
	_overlay.draw_rect(Rect2(-m, -m, map_size.x + m * 2.0, m), veil)
	_overlay.draw_rect(Rect2(-m, map_size.y, map_size.x + m * 2.0, m), veil)
	_overlay.draw_rect(Rect2(-m, 0.0, m, map_size.y), veil)
	_overlay.draw_rect(Rect2(map_size.x, 0.0, m, map_size.y), veil)
	_overlay.draw_rect(Rect2(Vector2.ZERO, map_size), Color(1, 1, 1, 0.5), false, 2.0)

func _stroke_shape(feature: ForgeFeature, color: Color, width: float) -> void:
	if feature.mode == "light":
		if not feature.anchors.is_empty():
			_overlay.draw_arc(feature.anchors[0], ForgeFeature.LIGHT_PICK, 0.0, TAU, 32, color, width)
		return
	var shape := feature.footprint() if feature.mode == "object" else feature.outline()
	if shape.size() < 2:
		return
	if feature.mode == "area" or feature.mode == "building" or feature.mode == "object":
		shape = shape + PackedVector2Array([shape[0]])
	_overlay.draw_polyline(shape, color, width)

func _refresh_hint() -> void:
	if _hint == null:
		return
	var help := ""
	match _tool:
		"select" when _selected() != null and _selected().mode == "object":
			help = tr("Drag the object: move it · R: turn it · Del: delete")
		"select" when _building(_selected_index) != null:
			help = tr("Drag the building: move it · A corner: resize it · The round handle or R: turn it · Alt: ignore the grid · Del: delete")
		"wall":
			help = tr("Click the points · Enter or right button: finish · Click the first point: close it · A road through it opens a gate · Alt: ignore the grid")
		"build":
			help = tr("Drag from corner to corner to put up a building · Choose the roof in the palette · Alt: ignore the grid")
		"select":
			help = tr("Click: select · Drag a point: move it · Double click on the edge: add a point · Right click on a point: remove it · Del: delete")
		"brush":
			if _mask != null:
				help = tr("Enter: confirm · Esc: cancel · Right button or Shift: erase")
			elif _selected() != null and _selected().mode == "area":
				help = tr("Paint to grow the selected area, right button or Shift to shrink it, then Enter")
			else:
				help = tr("Paint an area, right button or Shift to erase, then Enter · Ctrl + wheel: brush size")
		"polygon":
			help = tr("Click the corners · Enter or click the first corner: close · Esc: cancel")
		"place":
			help = tr("Click to put it down · Choose what in the palette · R: turn it")
		"stroke":
			if _freehand.is_empty():
				help = tr("Draw the stroke in one go, then Enter · Esc: cancel")
			else:
				help = tr("Enter: confirm · Esc: cancel · Draw again to replace it")
	_hint.text = help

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

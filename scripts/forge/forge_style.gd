class_name ForgeStyle
extends RefCounted
## How Map Forge maps LOOK (feature 026), kept apart from what they show.
##
## A ForgeDocument says "a wood here, a lake there"; the style says what a wood
## and a lake look like, where the light comes from and how the whole picture is
## graded. Every map is rendered through the one current style, so maps drawn
## months apart still belong to the same world - and changing the style changes
## all of them the next time they are rendered.
##
## The look is semi-realistic: photographic ground textures seen from above,
## lit by a single sun through their normal maps, so every relief shades the
## same way on every map.
##
## Distances in a look are pixels of the RENDERED map (px_per_cell per cell),
## not of the drawing.

const TERRAIN_DIR := "res://assets/forge/terrain/"

var style_name := ""
## Resolution of the rendered map. The drawing keeps its own (50 px per cell):
## a finer style renders the same drawing sharper, it does not move anything.
var px_per_cell := 100
## Where the sun is: towards the top-left of the map (north-west, the cartographic
## convention), fairly high. x and y in map pixels' orientation (y down), z up.
var light := Vector3(-1.0, -1.0, 1.6)
## The terrain filling the whole map before anything is drawn on it.
var ground := "grass"
## Terrain key -> look:
##   albedo, normal:    the photo texture and its relief (OpenGL normal map)
##   scale:             map pixels covered by one repeat of the texture
##   tint:              multiplied into the texture, to pull a set of photos
##                      shot in different light towards one palette
##   relief:            how strongly the normal map catches the light (0-1)
##   variation:         a second texture blended in by large patches, so a big
##                      field does not look like carpet
##   variation_amount:  how much of it (0-1); variation_patch: patch size in px
##   feather:           width of the soft blend into whatever lies around it
##   ragged:            how irregular that blend is (0 = a soft straight edge)
##   shore:             another terrain laid around this one first, `shore_width`
##                      px wide (wet sand around a lake)
##   props:             whether the terrain's scattered stamps (trees, rocks)
##                      are drawn: off where the stamps do not fit the style yet
var terrains := {}
## Colour grade applied to the finished map: one camera, one film.
var grade := {"contrast": 1.0, "saturation": 1.0, "warmth": 0.0, "brightness": 1.0}

static var _current: ForgeStyle = null

## The style every map is rendered with.
static func current() -> ForgeStyle:
	if _current == null:
		_current = semi_realistic()
	return _current

## The rendered map's size for a drawing.
func render_size(document: ForgeDocument) -> Vector2i:
	return document.size_cells * px_per_cell

func light_direction() -> Vector3:
	return light.normalized()

## The look of a terrain, falling back to the ground for unknown keys.
func look(key: String) -> Dictionary:
	return terrains.get(key, terrains.get(ground, {}))

static func _tex(name: String, kind: String) -> String:
	return TERRAIN_DIR + "%s_%s_2k.jpg" % [name, kind]

static func _photo(name: String, scale: float, extra := {}) -> Dictionary:
	var look := {
		"albedo": _tex(name, "diff"), "normal": _tex(name, "nor_gl"),
		"scale": scale, "tint": Color.WHITE, "relief": 0.8,
		"variation": "", "variation_amount": 0.0, "variation_patch": 900.0,
		"feather": 70.0, "ragged": 0.7,
		"shore": "", "shore_width": 0.0, "props": true,
	}
	look.merge(extra, true)
	return look

static func semi_realistic() -> ForgeStyle:
	var s := ForgeStyle.new()
	s.style_name = "semi-realistic"
	s.px_per_cell = 100
	s.ground = "grass"
	s.terrains = {
		"grass": _photo("grass004", 700.0, {
			"tint": Color(0.92, 0.97, 0.86), "relief": 0.6,
			"variation": _tex("grass_ground", "diff"), "variation_amount": 0.5,
			"variation_patch": 3200.0, "props": false}),
		"forest": _photo("forrest_ground_01", 650.0, {
			"tint": Color(0.72, 0.78, 0.66), "feather": 60.0}),
		"sand": _photo("coast_sand_01", 500.0, {
			"tint": Color(1.08, 1.0, 0.86), "relief": 0.6}),
		"shore": _photo("damp_beach_sand", 500.0, {
			"tint": Color(0.92, 0.9, 0.84), "feather": 80.0, "ragged": 0.9}),
		"water": _photo("damp_beach_sand", 500.0, {
			"tint": Color(0.42, 0.58, 0.60), "relief": 0.15, "feather": 40.0,
			"ragged": 0.4, "shore": "shore", "shore_width": 55.0}),
		"rocks": _photo("aerial_ground_rock", 650.0, {
			"tint": Color(0.95, 0.92, 0.9), "relief": 1.0}),
		"mountain": _photo("aerial_rocks_02", 900.0, {
			"relief": 1.0, "feather": 100.0, "props": false}),
		"river": _photo("damp_beach_sand", 500.0, {
			"tint": Color(0.42, 0.58, 0.60), "relief": 0.15, "ragged": 0.4}),
		"road": _photo("dirt_aerial_02", 450.0, {
			"tint": Color(0.95, 0.9, 0.84), "ragged": 0.7}),
		"trail": _photo("grass_path_2", 400.0, {
			"ragged": 0.8}),
	}
	s.grade = {"contrast": 1.06, "saturation": 0.9, "warmth": 0.03, "brightness": 1.0}
	return s

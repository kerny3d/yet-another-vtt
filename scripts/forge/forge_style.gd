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
## Terrain textures made here rather than photographed (snow, cracked earth),
## by tools/style/bake_terrain.gd.
const BAKED_DIR := "res://assets/forge/terrain/baked/"
## The biomes a map can be drawn in (feature 030): one drawing, several worlds.
## Every biome is the semi-realistic style with some looks swapped - same sun,
## same textures where they fit - so maps of different biomes still belong to
## one world.
const BIOMES := ["temperate", "autumn", "winter", "arid", "swamp"]
## Trees and boulders, baked from the style's light by tools/style/bake_props.gd.
const PROPS_DIR := "res://assets/forge/props/"

var style_name := ""
## Which biome this style dresses the world in (feature 030).
var biome := "temperate"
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
##   saturation:        how much of the photo's own colour is kept (0-1), before
##                      the tint
##   relief:            how strongly the normal map catches the light (0-1)
##   variation:         a second texture blended in by large patches, so a big
##                      field does not look like carpet
##   variation_amount:  how much of it (0-1); variation_patch: patch size in px
##   feather:           width of the soft blend into whatever lies around it
##   ragged:            how irregular that blend is (0 = a soft straight edge)
##   paint:             whether the terrain is painted at all: hills only change
##                      the shape of the ground, not what covers it
##   rise:              how far the terrain lifts the ground (or, below 0, sinks
##                      it), in map pixels: it goes into the map's relief, which
##                      lights the slopes and casts the shadows of the terrain
##   rise_spread:       how wide the slope from the surroundings up to that
##                      height is, in map pixels
##   rugged:            how broken the top is (0 = smooth, 1 = crags)
##   shore:             another terrain laid around this one first, `shore_width`
##                      px wide (wet sand around a lake)
##   water:             painted as water over its texture (the bed), with:
##     shallow, deep:   the water's colour at the shore and at full depth
##     depth:           map pixels from the shore to full depth
##     clarity:         how much of the bed shows through the shallows
##     sky_sheen, glint: the sky's pale reflection, the sun on the ripples
##   props:             the prop pictures scattered over it, in PROPS_DIR (none
##                      for an empty list), picked at random for each spot
##   prop_spacing:      average distance between two props, in DRAWING pixels
##                      (where they are is the drawing's business)
##   prop_scale:        [min, max] size of a prop against its picture
##   prop_fringe:       how far past the border stray props still appear
##   edge_props:        props along the border instead (reeds at a lake's
##                      edge), with edge_spacing (drawing px), edge_scale,
##                      edge_reach [inside, outside] (drawing px), edge_height
##   prop_tint:         multiplied into the props, so stones take the colour
##                      of the ground they lie on
##   prop_height:       how tall a prop stands, in map pixels at scale 1: how far
##                      its shadow reaches
var terrains := {}
## The bridge laid where a road or trail crosses a river: plank colour, plank
## width and how far it reaches onto each bank (map px), how high it stands
## (its shadow on the water).
var bridge := {}
## Roofs (feature 056), by material: the two colours its tiles vary between,
## the depth of a row and the width of a tile (map px), how steep it is.
var roofs := {}
## What the biome does to every roof: snow and moss (0-1), a tint.
var roof_weather := {"snow": 0.0, "moss": 0.12, "tint": Color.WHITE}
## A hedge (feature 057): the bushes it is made of, their size and tint.
var hedge := {}
## Small things strewn over the whole ground before anything is drawn on it,
## so open ground is never bare: props, spacing (drawing px), scale, height.
## Whatever is drawn later covers them.
var clutter := {}
## The relief: how strongly slopes take the light (0 = flat look) and how
## dark the shadow of a mountain is.
var slope_light := 1.5
var relief_shadow := 0.5
## The shadows props cast: how dark, and how soft (a mipmap level).
var shadow_opacity := 0.55
var shadow_blur := 2.5
## A faint shade right round every prop, where it meets the ground.
var contact_opacity := 0.35
## Colour grade applied to the finished map: one camera, one film.
var grade := {"contrast": 1.0, "saturation": 1.0, "warmth": 0.0, "brightness": 1.0}

static var _by_biome := {}

## The style every map is rendered with.
static func current() -> ForgeStyle:
	return for_biome("temperate")

## The style of a biome; an unknown biome is temperate.
static func for_biome(name: String) -> ForgeStyle:
	if not BIOMES.has(name):
		name = "temperate"
	if not _by_biome.has(name):
		var style := semi_realistic()
		match name:
			"autumn": _autumn(style)
			"winter": _winter(style)
			"arid": _arid(style)
			"swamp": _swamp(style)
		style.biome = name
		_by_biome[name] = style
	return _by_biome[name]

## A biome's name, in the interface language.
static func biome_label(name: String) -> String:
	match name:
		"temperate": return TranslationServer.translate("Temperate")
		"autumn": return TranslationServer.translate("Autumn")
		"winter": return TranslationServer.translate("Winter")
		"arid": return TranslationServer.translate("Arid")
		"swamp": return TranslationServer.translate("Swamp")
	return name

## The rendered map's size for a drawing.
func render_size(document: ForgeDocument) -> Vector2i:
	return document.size_cells * px_per_cell

## The relief is a texture of floats; the plain sits at 1.0 so that the bottom
## of a lake is still a positive number.
const RELIEF_UNIT := 200.0

## A height in map pixels as the relief texture stores it, and back.
static func relief_value(height: float) -> float:
	return 1.0 + height / RELIEF_UNIT

static func relief_height(value: float) -> float:
	return (value - 1.0) * RELIEF_UNIT

func light_direction() -> Vector3:
	return light.normalized()

## Where the shadow of something `height` map pixels tall falls, from its foot:
## away from the sun, longer the taller it is.
func shadow_offset(height: float) -> Vector2:
	var sun := light_direction()
	return -Vector2(sun.x, sun.y) / sun.z * height

## The look of a terrain, falling back to the ground for unknown keys.
func look(key: String) -> Dictionary:
	return terrains.get(key, terrains.get(ground, {}))

static func _tex(name: String, kind: String) -> String:
	return TERRAIN_DIR + "%s_%s_2k.jpg" % [name, kind]

static func _photo(name: String, scale: float, extra := {}) -> Dictionary:
	var look := {
		"albedo": _tex(name, "diff"), "normal": _tex(name, "nor_gl"),
		"scale": scale, "tint": Color.WHITE, "saturation": 1.0, "relief": 0.8,
		"variation": "", "variation_amount": 0.0, "variation_patch": 900.0,
		"feather": 70.0, "ragged": 0.7,
		"shore": "", "shore_width": 0.0, "water": false, "paint": true,
		"rise": 0.0, "rise_spread": 200.0, "rugged": 0.0,
		"props": [], "prop_spacing": 60.0, "prop_scale": [1.0, 1.0],
		"prop_fringe": 0.0, "prop_height": 0.0, "prop_tint": Color.WHITE,
		"edge_props": [], "edge_spacing": 16.0, "edge_scale": [1.0, 1.0],
		"edge_reach": [0.0, 0.0], "edge_height": 0.0,
	}
	look.merge(extra, true)
	return look

## name_01.png ... name_NN.png
static func _numbered(name: String, count: int) -> Array:
	var files := []
	for i in count:
		files.append("%s_%02d.png" % [name, i + 1])
	return files

## A look whose textures are baked here (BAKED_DIR): name_diff.png, name_nor_gl.png.
static func _baked(name: String, scale: float, extra := {}) -> Dictionary:
	var look := _photo(name, scale, extra)
	look["albedo"] = BAKED_DIR + "%s_diff.png" % name
	look["normal"] = BAKED_DIR + "%s_nor_gl.png" % name
	return look

## Change some fields of a look, keeping the rest.
static func _tweak(style: ForgeStyle, key: String, fields: Dictionary) -> void:
	var look: Dictionary = style.terrains[key].duplicate(true)
	look.merge(fields, true)
	style.terrains[key] = look

# --- Biomes (feature 030) ------------------------------------------------------

## Autumn: the meadows turn gold, the broadleaves orange, red and yellow; the
## conifers stay green. Warmer light.
static func _autumn(s: ForgeStyle) -> void:
	_tweak(s, "grass", {"tint": Color(1.04, 0.95, 0.68), "saturation": 0.85,
		"props": _numbered("bush_autumn", 4) + ["tree_autumn_03.png", "tree_autumn_08.png"]})
	_tweak(s, "forest", {"tint": Color(0.72, 0.6, 0.44),
		"props": _numbered("tree_autumn", 10) + _numbered("conifer", 4) + _numbered("bush_autumn", 3)})
	_tweak(s, "water", {"edge_props": _numbered("reeds_dry", 4)})
	_tweak(s, "road", {"tint": Color(0.84, 0.76, 0.64)})
	s.hedge = {"props": _numbered("bush_autumn", 4), "scale": [0.38, 0.5], "tint": Color.WHITE}
	s.grade = {"contrast": 1.07, "saturation": 0.92, "warmth": 0.07, "brightness": 1.0}

## Winter: snow over the ground, snowy firs (the broadleaves are bare and do
## not read from above: winter woods are conifers), frozen water, snow on the
## stones. Colder light.
static func _winter(s: ForgeStyle) -> void:
	_tweak(s, "grass", _baked("snow", 600.0, {"relief": 0.7,
		"props": _numbered("bush_snow", 4) + ["conifer_snow_02.png"],
		"prop_spacing": 170.0, "prop_height": 45.0}))
	_tweak(s, "hills", {"albedo": s.terrains["grass"]["albedo"], "normal": s.terrains["grass"]["normal"]})
	_tweak(s, "forest", _baked("snow", 600.0, {"tint": Color(0.86, 0.88, 0.92), "feather": 60.0,
		"props": _numbered("conifer_snow", 6) + _numbered("bush_snow", 2),
		"prop_spacing": 50.0, "prop_scale": [0.7, 1.05], "prop_fringe": 34.0,
		"prop_height": 110.0}))
	_tweak(s, "sand", {"tint": Color(0.98, 0.98, 1.0), "saturation": 0.25})
	# The edge of the ice: trampled, a little greyer snow.
	_tweak(s, "shore", _baked("snow", 600.0, {"tint": Color(0.86, 0.88, 0.92), "feather": 80.0, "ragged": 0.9}))
	# Ice: pale, almost opaque, the bed barely showing, no ripples.
	_tweak(s, "water", {"shallow": Color(0.72, 0.8, 0.84), "deep": Color(0.5, 0.62, 0.7),
		"clarity": 0.25, "glint": 0.0, "sky_sheen": 0.12, "edge_props": _numbered("reeds_dry", 4)})
	_tweak(s, "river", {"shallow": Color(0.72, 0.8, 0.84), "deep": Color(0.55, 0.66, 0.74),
		"clarity": 0.3, "glint": 0.0, "sky_sheen": 0.12})
	# Snow lies in drifts on the stone: the snow texture in large patches.
	var drifts := {"variation": BAKED_DIR + "snow_diff.png", "variation_amount": 0.75,
		"variation_patch": 900.0}
	_tweak(s, "rocks", {"tint": Color(0.9, 0.92, 0.96), "saturation": 0.5,
		"props": _numbered("boulder_snow", 6)})
	_tweak(s, "rocks", drifts)
	_tweak(s, "mountain", {"tint": Color(0.92, 0.94, 0.98), "saturation": 0.4,
		"props": _numbered("boulder_snow", 6), "prop_tint": Color.WHITE})
	_tweak(s, "mountain", drifts)
	_tweak(s, "road", {"tint": Color(0.9, 0.88, 0.86), "saturation": 0.3})
	_tweak(s, "earth", {"tint": Color(0.92, 0.9, 0.88), "saturation": 0.3})
	for key in ["cobbles", "street"]:
		_tweak(s, key, drifts)
		_tweak(s, key, {"variation_amount": 0.6})
	# Nothing ripens under the snow: both fields are bare furrows, half buried.
	for key in ["field", "wheat"]:
		_tweak(s, key, _baked("field", 620.0, {"feather": 30.0, "ragged": 0.6, "relief": 0.9,
			"tint": Color(1.05, 1.05, 1.1), "saturation": 0.35}))
		_tweak(s, key, drifts)
	s.hedge = {"props": _numbered("bush_snow", 4), "scale": [0.38, 0.5], "tint": Color.WHITE}
	_tweak(s, "trail", {"tint": Color(0.92, 0.92, 0.92), "saturation": 0.25})
	s.clutter = {"props": _numbered("boulder_snow", 6), "spacing": 140.0,
		"scale": [0.06, 0.13], "height": 8.0}
	s.bridge["wood"] = Color(0.42, 0.36, 0.3)
	s.roof_weather = {"snow": 0.8, "moss": 0.0, "tint": Color(0.94, 0.96, 1.0)}
	s.grade = {"contrast": 1.04, "saturation": 0.82, "warmth": -0.05, "brightness": 1.02}

## Arid: cracked earth and sand, dead trees and dry scrub where the woods were,
## water a muddy pool. Hot light.
static func _arid(s: ForgeStyle) -> void:
	_tweak(s, "grass", _baked("cracked", 520.0, {"relief": 0.9,
		"variation": _tex("coast_sand_01", "diff"), "variation_amount": 0.55, "variation_patch": 2600.0,
		"props": _numbered("bush_dry", 4), "prop_spacing": 190.0, "prop_height": 35.0,
		"prop_scale": [0.5, 0.9]}))
	_tweak(s, "hills", {"albedo": s.terrains["grass"]["albedo"], "normal": s.terrains["grass"]["normal"]})
	_tweak(s, "forest", {"albedo": s.terrains["grass"]["albedo"], "normal": s.terrains["grass"]["normal"],
		"scale": 520.0, "tint": Color(0.84, 0.74, 0.62), "saturation": 0.9,
		"variation": _tex("dirt_aerial_02", "diff"), "variation_amount": 0.45, "variation_patch": 1800.0,
		"props": _numbered("tree_dead", 6) + _numbered("bush_dry", 4),
		"prop_spacing": 95.0, "prop_scale": [0.6, 1.0], "prop_height": 80.0})
	_tweak(s, "sand", {"tint": Color(1.12, 0.98, 0.8)})
	_tweak(s, "water", {"shallow": Color(0.5, 0.48, 0.34), "deep": Color(0.26, 0.28, 0.2),
		"clarity": 0.35, "edge_props": _numbered("reeds_dry", 4), "edge_spacing": 16.0})
	_tweak(s, "river", {"shallow": Color(0.5, 0.48, 0.34), "deep": Color(0.3, 0.32, 0.22), "clarity": 0.4})
	_tweak(s, "rocks", {"tint": Color(1.02, 0.92, 0.8), "prop_tint": Color(1.0, 0.9, 0.78)})
	_tweak(s, "mountain", {"tint": Color(1.05, 0.9, 0.72), "saturation": 0.35,
		"prop_tint": Color(1.0, 0.88, 0.74)})
	_tweak(s, "road", {"tint": Color(0.98, 0.86, 0.7)})
	_tweak(s, "earth", {"tint": Color(1.02, 0.88, 0.7)})
	for key in ["cobbles", "street"]:
		_tweak(s, key, {"tint": Color(1.0, 0.89, 0.72), "variation": _tex("coast_sand_01", "diff"),
			"variation_amount": 0.4, "variation_patch": 1200.0})
	_tweak(s, "field", {"tint": Color(1.25, 1.1, 0.9)})
	s.hedge = {"props": _numbered("bush_dry", 4), "scale": [0.38, 0.5], "tint": Color.WHITE}
	_tweak(s, "trail", {"tint": Color(0.98, 0.88, 0.72)})
	s.roof_weather = {"snow": 0.0, "moss": 0.0, "tint": Color(1.06, 0.98, 0.86)}
	s.grade = {"contrast": 1.08, "saturation": 0.86, "warmth": 0.08, "brightness": 1.02}

## Swamp: mud and rank grass, dark wet woods, murky green water crowded with
## reeds. Dull light.
static func _swamp(s: ForgeStyle) -> void:
	_tweak(s, "grass", {"tint": Color(0.78, 0.84, 0.62), "saturation": 0.8,
		"variation": _tex("damp_beach_sand", "diff"), "variation_amount": 0.55, "variation_patch": 1800.0,
		"props": _numbered("bush", 6) + _numbered("tree_swamp", 2)})
	_tweak(s, "forest", {"tint": Color(0.5, 0.55, 0.42),
		"props": _numbered("tree_swamp", 6) + _numbered("bush", 4),
		"prop_spacing": 60.0})
	_tweak(s, "shore", {"tint": Color(0.55, 0.52, 0.42), "ragged": 1.0})
	_tweak(s, "water", {"shallow": Color(0.3, 0.36, 0.2), "deep": Color(0.1, 0.14, 0.08),
		"clarity": 0.3, "glint": 0.2, "shore_width": 70.0,
		"edge_spacing": 6.0, "edge_reach": [34.0, 8.0], "edge_scale": [0.6, 1.1]})
	_tweak(s, "river", {"shallow": Color(0.3, 0.36, 0.2), "deep": Color(0.12, 0.16, 0.1), "clarity": 0.35})
	_tweak(s, "road", {"tint": Color(0.7, 0.66, 0.56), "saturation": 0.35})
	_tweak(s, "earth", {"tint": Color(0.68, 0.64, 0.52), "saturation": 0.4})
	for key in ["cobbles", "street"]:
		_tweak(s, key, {"tint": Color(0.68, 0.7, 0.6)})
	_tweak(s, "field", {"tint": Color(0.8, 0.8, 0.7)})
	_tweak(s, "wheat", {"tint": Color(0.82, 0.82, 0.66)})
	s.hedge["tint"] = Color(0.7, 0.74, 0.6)
	_tweak(s, "trail", {"tint": Color(0.66, 0.64, 0.52), "saturation": 0.35})
	s.roof_weather = {"snow": 0.0, "moss": 0.6, "tint": Color(0.84, 0.86, 0.78)}
	s.grade = {"contrast": 1.04, "saturation": 0.84, "warmth": 0.0, "brightness": 0.96}

static func _water(extra := {}) -> Dictionary:
	var look := _photo("damp_beach_sand", 500.0, {
		"water": true, "tint": Color(0.85, 0.8, 0.7), "ragged": 0.35, "feather": 24.0,
		"shallow": Color(0.38, 0.52, 0.46), "deep": Color(0.06, 0.16, 0.21),
		"depth": 260.0, "clarity": 0.65, "sky_sheen": 0.07, "glint": 0.3})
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
			"variation_patch": 3200.0,
			# A meadow: bushes here and there, now and then a lone tree.
			"props": _numbered("bush", 6) + ["tree_03.png", "tree_08.png"],
			"prop_spacing": 150.0, "prop_scale": [0.6, 1.0], "prop_fringe": 20.0,
			"prop_height": 45.0}),
		# Only a shape: the ground stays whatever it is, it just rolls.
		"hills": _photo("grass004", 700.0, {"paint": false,
			"rise": 110.0, "rise_spread": 800.0, "rugged": 0.3}),
		"forest": _photo("forrest_ground_01", 650.0, {
			"tint": Color(0.62, 0.68, 0.56), "feather": 60.0,
			# Bushes among the trees only show where the canopy breaks: at the
			# edge, and in the gaps.
			"props": _numbered("tree", 10) + _numbered("conifer", 4) + _numbered("bush", 3),
			"prop_spacing": 52.0, "prop_scale": [0.7, 1.08], "prop_fringe": 34.0,
			"prop_height": 110.0}),
		"sand": _photo("coast_sand_01", 500.0, {
			"tint": Color(1.08, 1.0, 0.86), "relief": 0.6}),
		"shore": _photo("damp_beach_sand", 500.0, {
			"tint": Color(0.92, 0.9, 0.84), "feather": 80.0, "ragged": 0.9}),
		"water": _water({"feather": 30.0, "shore": "shore", "shore_width": 55.0,
			"rise": -30.0, "rise_spread": 160.0,
			"edge_props": _numbered("reeds", 5), "edge_spacing": 9.0,
			"edge_scale": [0.5, 0.95], "edge_reach": [20.0, 3.0], "edge_height": 28.0}),
		"rocks": _photo("aerial_ground_rock", 650.0, {
			"tint": Color(0.95, 0.92, 0.9), "relief": 1.0,
			"props": _numbered("boulder", 10),
			"prop_spacing": 58.0, "prop_scale": [0.3, 0.95], "prop_fringe": 30.0,
			"prop_height": 40.0}),
		"mountain": _photo("aerial_rocks_02", 900.0, {
			"relief": 1.0, "feather": 140.0, "ragged": 0.5,
			"rise": 220.0, "rise_spread": 380.0, "rugged": 0.18,
			"props": _numbered("boulder", 10), "prop_spacing": 175.0,
			"prop_scale": [0.35, 0.95], "prop_height": 40.0,
			"prop_tint": Color(0.95, 0.9, 0.78)}),
		"river": _water({"rise": -10.0, "depth": 1.0, "clarity": 0.75, "shore": "shore", "shore_width": 22.0}),
		"road": _photo("dirt_aerial_02", 450.0, {
			"tint": Color(0.86, 0.8, 0.7), "saturation": 0.45, "ragged": 0.8}),
		"trail": _photo("dirt_aerial_02", 420.0, {
			"tint": Color(0.8, 0.76, 0.64), "saturation": 0.4, "ragged": 1.0}),
	}
	# What people make (feature 057).
	s.terrains["cobbles"] = _baked("cobbles", 440.0, {"tint": Color(0.9, 0.87, 0.8),
		"feather": 14.0, "ragged": 0.25, "relief": 0.9})
	s.terrains["street"] = _baked("cobbles", 380.0, {"tint": Color(0.84, 0.8, 0.73), "ragged": 0.4, "relief": 0.9})
	s.terrains["earth"] = _photo("dirt_aerial_02", 520.0, {"tint": Color(0.9, 0.82, 0.7),
		"saturation": 0.5, "feather": 60.0, "ragged": 0.9})
	s.terrains["field"] = _baked("field", 620.0, {"feather": 22.0, "ragged": 0.5, "relief": 0.9})
	s.terrains["wheat"] = _baked("wheat", 560.0, {"feather": 16.0, "ragged": 0.5, "relief": 0.9})
	s.hedge = {"props": _numbered("bush", 6), "scale": [0.38, 0.5], "tint": Color(0.86, 0.95, 0.82)}
	s.bridge = {"wood": Color(0.47, 0.38, 0.28), "plank": 16.0, "reach": 34.0,
		"height": 22.0}
	s.roofs = {
		"thatch": {"base": Color(0.72, 0.6, 0.38), "other": Color(0.46, 0.36, 0.2),
			"course": 74.0, "tile": 10.0, "pitch": 0.9},
		"shingles": {"base": Color(0.5, 0.39, 0.28), "other": Color(0.36, 0.28, 0.21),
			"course": 24.0, "tile": 15.0, "pitch": 0.75},
		"tiles": {"base": Color(0.6, 0.35, 0.25), "other": Color(0.47, 0.26, 0.19),
			"course": 25.0, "tile": 13.0, "pitch": 0.65},
		"slate": {"base": Color(0.38, 0.42, 0.47), "other": Color(0.27, 0.3, 0.35),
			"course": 17.0, "tile": 14.0, "pitch": 0.85},
	}
	s.clutter = {"props": _numbered("boulder", 10), "spacing": 115.0,
		"scale": [0.06, 0.14], "height": 8.0}
	s.grade = {"contrast": 1.06, "saturation": 0.9, "warmth": 0.03, "brightness": 1.0}
	return s

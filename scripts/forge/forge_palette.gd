class_name ForgePalette
## The Map Forge asset library (feature 018).
##
## Everything here is PLACEHOLDER art: flat colours with an identifying letter
## (T = tree, P = pine, M = mountain, R = rock, B = bush, and the ground tiles
## carry a faint watermark). It exists to make the generator's behaviour legible
## while the real art does not exist yet - regenerate it with
## tools/gen_forge_assets.py.
##
## A terrain is described by two independent things, and that separation is the
## whole point: a ground TILE that fills the region, and a set of SCATTER stamps
## sprinkled over it. A forest is not a green polygon, it is a floor plus trees,
## which is what lets its border read as a treeline instead of a cut edge.

const DIR := "res://assets/forge/"

## Ground fill for a region, plus optional scatter.
##   tile:     texture tiled across the region
##   stamps:   stamp textures scattered over it (empty = flat fill)
##   spacing:  average distance between stamps, in pixels
##   scale:    [min, max] random size factor per stamp
##   edge:     how far the region border wobbles away from the drawn outline
##   inset:    how far the ground fill retreats inside the scatter, so stamps
##             overhang the fill and soften the boundary
##   fringe:   band outside the region where stray stamps may still appear
##   anchor:   "center" for artwork seen from straight above (the default, and
##             the honest one for a top-down map), "base" for a stamp drawn in
##             elevation, which should stand on its spot rather than sit on it
static func regions() -> Dictionary:
	return {
		"forest": {
			"label": "Bosco", "tile": "tile_forest.png",
			"stamps": ["stamp_tree_01.png"], # , "stamp_tree_02.png", "stamp_tree_03.png"],
			"spacing": 30.0, "scale": [0.55, 0.95],
			"edge": 26.0, "inset": 14.0, "fringe": 46.0,
		},
		"grass": {
			"label": "Erba", "tile": "tile_grass.png",
			"stamps": ["stamp_bush.png"],
			"spacing": 95.0, "scale": [0.4, 0.7],
			"edge": 22.0, "inset": 0.0, "fringe": 20.0,
		},
		"water": {
			"label": "Lago", "tile": "tile_water.png",
			"stamps": [], "spacing": 0.0, "scale": [1.0, 1.0],
			"edge": 16.0, "inset": 0.0, "fringe": 0.0,
		},
		"sand": {
			"label": "Sabbia", "tile": "tile_sand.png",
			"stamps": [], "spacing": 0.0, "scale": [1.0, 1.0],
			"edge": 20.0, "inset": 0.0, "fringe": 0.0,
		},
		"rocks": {
			"label": "Rocce", "tile": "tile_rock.png",
			"stamps": ["stamp_rock.png"],
			"spacing": 58.0, "scale": [0.5, 1.0],
			"edge": 24.0, "inset": 8.0, "fringe": 40.0,
		},
		"mountain": {
			"label": "Montagne", "tile": "tile_highland.png",
			"stamps": ["stamp_mountain.png"], "anchor": "base",
			"spacing": 96.0, "scale": [0.55, 1.0],
			"edge": 30.0, "inset": 18.0, "fringe": 70.0,
		},
	}

## Stroked features drawn along a curve.
##   width:  stroke width in pixels
##   taper:  narrow-to-wide along the stroke (rivers grow downstream)
##   wobble: how far the stroke meanders off the drawn curve
static func paths() -> Dictionary:
	return {
		"river": {
			"label": "Fiume", "tile": "tile_water.png",
			"width": 30.0, "taper": true, "wobble": 9.0,
		},
		"road": {
			"label": "Strada", "tile": "tile_dirt.png",
			"width": 20.0, "taper": false, "wobble": 5.0,
		},
		"trail": {
			"label": "Sentiero", "tile": "tile_sand.png",
			"width": 10.0, "taper": false, "wobble": 7.0,
		},
	}

## Brushes: single objects the master places by hand - one click for one stamp,
## or a drag to spray a line of them. Regions answer "there is a wood here";
## brushes answer "there is THAT tree, right there", which is the part of map
## drawing no amount of scattering can do for you.
##   spacing: minimum gap between stamps while dragging, in pixels
##   scale:   [min, max] random size factor, multiplied by the toolbar size
static func brushes() -> Dictionary:
	return {
		"tree": {
			"label": "Albero",
			"stamps": ["stamp_tree_01.png", "stamp_tree_02.png", "stamp_tree_03.png"],
			"scale": [0.7, 1.1], "spacing": 34.0,
		},
		"pine": {
			"label": "Pino", "stamps": ["stamp_pine.png"],
			"scale": [0.7, 1.1], "spacing": 32.0,
		},
		"bush": {
			"label": "Cespuglio", "stamps": ["stamp_bush.png"],
			"scale": [0.7, 1.2], "spacing": 22.0,
		},
		"rock": {
			"label": "Roccia", "stamps": ["stamp_rock.png"],
			"scale": [0.6, 1.2], "spacing": 30.0,
		},
		"mountain": {
			"label": "Montagna", "stamps": ["stamp_mountain.png"], "anchor": "base",
			"scale": [0.7, 1.2], "spacing": 90.0,
		},
	}

## Stamps that exist on disk, so a palette entry pointing at art that was renamed
## or not yet drawn is skipped instead of crashing the board.
static func existing_stamps(names: Array) -> Array:
	var out: Array = []
	for name in names:
		if ResourceLoader.exists(DIR + str(name)):
			out.append(name)
	return out

static func texture(file_name: String) -> Texture2D:
	return load(DIR + file_name) as Texture2D

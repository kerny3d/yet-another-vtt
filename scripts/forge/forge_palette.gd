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
			"stamps": [{"sheet": "rocks_01.png", "cols": 8, "rows": 8}],
			"spacing": 62.0, "scale": [0.28, 0.55],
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

## Expand a terrain's stamp list into the individual images it can actually draw.
##
## An entry is either a plain file, or a SHEET cut into a grid of cells. Sheets
## are how a pack of variants arrives - one PNG holding 64 rocks - and treating
## every cell as a stamp in its own right is what turns that into variety at no
## authoring cost: the scatter simply picks one at random like any other stamp.
##
## Entries pointing at art that was renamed or not drawn yet are skipped rather
## than crashing the board.
## Returns [{texture: Texture2D, uv: Rect2 (0-1 within the texture), size: Vector2}].
static func stamp_variants(entries: Array) -> Array:
	var out: Array = []
	for entry in entries:
		if entry is Dictionary:
			var sheet := str(entry.get("sheet", ""))
			if not ResourceLoader.exists(DIR + sheet):
				continue
			var atlas := texture(sheet)
			var cols := maxi(1, int(entry.get("cols", 1)))
			var rows := maxi(1, int(entry.get("rows", 1)))
			var cell := atlas.get_size() / Vector2(cols, rows)
			for r in rows:
				for c in cols:
					out.append({
						"texture": atlas,
						"uv": Rect2(float(c) / cols, float(r) / rows, 1.0 / cols, 1.0 / rows),
						"size": cell,
					})
		else:
			var file := str(entry)
			if not ResourceLoader.exists(DIR + file):
				continue
			var single := texture(file)
			out.append({"texture": single, "uv": Rect2(0.0, 0.0, 1.0, 1.0), "size": single.get_size()})
	return out

static func texture(file_name: String) -> Texture2D:
	return load(DIR + file_name) as Texture2D

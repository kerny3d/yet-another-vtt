class_name ForgePalette
## What can be drawn in Map Forge (feature 018): the regions and the strokes,
## their names and how their outline behaves.
##
## What they LOOK like is not here: since feature 026 every map is rendered
## through ForgeStyle, which owns the ground textures, the water, the trees and
## the rocks. A drawing says "a wood here"; the style says what a wood is.

const DIR := "res://assets/forge/"

## The regions that can be drawn:
##   label:    the name in the tool list
##   edge:     how far the region border wobbles away from the drawn outline
static func regions() -> Dictionary:
	return {
		"forest": {"label": "Forest", "edge": 26.0},
		"grass": {"label": "Grass", "edge": 22.0},
		"water": {"label": "Lake", "edge": 16.0},
		"sand": {"label": "Sand", "edge": 20.0},
		"rocks": {"label": "Rocks", "edge": 24.0},
		"mountain": {"label": "Mountains", "edge": 30.0},
		"hills": {"label": "Hills", "edge": 40.0},
	}

## Stroked features drawn along a curve.
##   tile:   any texture: it only gives the stroke UVs for the style's shader
##   width:  stroke width in pixels
##   taper:  narrow-to-wide along the stroke (rivers grow downstream)
##   wobble: how far the stroke meanders off the drawn curve
static func paths() -> Dictionary:
	return {
		"river": {
			"label": "River", "tile": "tile_water.png",
			"width": 44.0, "taper": true, "wobble": 9.0,
		},
		"road": {
			"label": "Road", "tile": "tile_dirt.png",
			"width": 54.0, "taper": false, "wobble": 6.0,
		},
		"trail": {
			"label": "Trail", "tile": "tile_sand.png",
			"width": 26.0, "taper": false, "wobble": 7.0,
		},
	}

static func texture(file_name: String) -> Texture2D:
	return load(DIR + file_name) as Texture2D

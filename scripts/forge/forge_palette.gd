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
		# What people make (feature 057): cleaner edges. A "turns" area has a
		# direction, the way its rows run.
		"cobbles": {"label": "Cobbles", "edge": 5.0},
		"earth": {"label": "Beaten earth", "edge": 18.0},
		"field": {"label": "Ploughed field", "edge": 5.0, "turns": true},
		"wheat": {"label": "Wheat", "edge": 5.0, "turns": true},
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
		"street": {
			"label": "Cobbled street", "tile": "tile_rock.png",
			"width": 76.0, "taper": false, "wobble": 2.0,
		},
	}

## Fires placed with a click (feature 031). The map image holds only the prop
## (stones and logs, the torch on its bracket); flame and light are drawn live
## on top, at the table and in Map Forge.
##   prop:     the baked picture under ForgeStyle.PROPS_DIR, centred on the point
##   radius:   how far the light reaches at night, in cells
##   color:    the light's colour
##   flame:    the flame's size, in cells
##   flame_at: where the flame burns from the point, in cells, for a fire
##             turned to 0 degrees (a torch on a wall to the north)
static func lights() -> Dictionary:
	return {
		"campfire": {
			"label": "Campfire", "prop": "campfire_01.png", "radius": 4.5,
			"color": Color(1.0, 0.58, 0.26), "flame": 0.62, "flame_at": Vector2.ZERO,
		},
		"torch": {
			"label": "Wall torch", "prop": "torch_01.png", "radius": 3.2,
			"color": Color(1.0, 0.64, 0.3), "flame": 0.34, "flame_at": Vector2(0.0, 0.17),
		},
		# Drawn like the objects (feature 058): it stands in the open.
		"lamp": {
			"label": "Lamp post", "prop": "lamp_1.png", "radius": 3.8,
			"color": Color(1.0, 0.72, 0.4), "flame": 0.2, "flame_at": Vector2.ZERO,
			"stands": true, "size": Vector2(0.4, 0.4), "height": 1.5,
		},
	}

## Boundaries (feature 057), in drawing pixels:
##   width, room:  how thick, and what is left free beside a road running through
##   height:       how tall, in map pixels: its shadow
##   tower:        radius of the towers of a town wall
static func walls() -> Dictionary:
	return {
		"fence": {"label": "Fence", "width": 8.0, "room": 4.0, "height": 30.0},
		"hedge": {"label": "Hedge", "width": 26.0, "room": 10.0, "height": 34.0},
		"palisade": {"label": "Palisade", "width": 13.0, "room": 8.0, "height": 75.0},
		"wall": {"label": "Town wall", "width": 44.0, "room": 34.0, "height": 130.0, "tower": 36.0},
	}

## Objects placed on one point (feature 058): how much room they take, in cells,
## how tall they are and how many versions the seed can pick from.
static func objects() -> Dictionary:
	return {
		"well": {"label": "Well", "size": Vector2(1.1, 1.1), "height": 1.3, "variants": 1},
		"fountain": {"label": "Fountain", "size": Vector2(2.9, 2.9), "height": 1.35, "variants": 1},
		"stall": {"label": "Market stall", "size": Vector2(2.0, 1.4), "height": 1.45, "variants": 2},
		"cart": {"label": "Cart", "size": Vector2(2.5, 1.1), "height": 0.95, "variants": 2},
		"barrels": {"label": "Barrels", "size": Vector2(1.0, 0.95), "height": 0.7, "variants": 2},
		"crates": {"label": "Crates", "size": Vector2(1.1, 1.1), "height": 0.9, "variants": 2},
		"haystack": {"label": "Haystack", "size": Vector2(1.45, 1.45), "height": 1.2, "variants": 1},
		"woodpile": {"label": "Woodpile", "size": Vector2(1.4, 0.7), "height": 0.5, "variants": 1},
		"statue": {"label": "Statue", "size": Vector2(0.95, 0.95), "height": 1.5, "variants": 1},
		"signpost": {"label": "Signpost", "size": Vector2(1.25, 0.65), "height": 1.3, "variants": 1},
		"trough": {"label": "Trough", "size": Vector2(1.35, 0.55), "height": 0.45, "variants": 1},
	}

static func object_labels() -> Array[String]:
	return [TranslationServer.translate("Well"),
		TranslationServer.translate("Fountain"),
		TranslationServer.translate("Market stall"),
		TranslationServer.translate("Cart"),
		TranslationServer.translate("Barrels"),
		TranslationServer.translate("Crates"),
		TranslationServer.translate("Haystack"),
		TranslationServer.translate("Woodpile"),
		TranslationServer.translate("Statue"),
		TranslationServer.translate("Signpost"),
		TranslationServer.translate("Trough")]

## Buildings drawn on the grid (feature 056), by what covers their roof.
static func buildings() -> Dictionary:
	return {
		"thatch": {"label": "Thatch"},
		"shingles": {"label": "Shingles"},
		"tiles": {"label": "Tiles"},
		"slate": {"label": "Slate"},
	}

static func texture(file_name: String) -> Texture2D:
	return load(DIR + file_name) as Texture2D

## The fires' names, spelled out so the translation check finds them.
static func light_labels() -> Array[String]:
	return [TranslationServer.translate("Campfire"), TranslationServer.translate("Wall torch"),
		TranslationServer.translate("Lamp post")]

## The boundaries' names, for the same reason.
static func wall_labels() -> Array[String]:
	return [TranslationServer.translate("Fence"), TranslationServer.translate("Hedge"),
		TranslationServer.translate("Palisade"), TranslationServer.translate("Town wall")]

## The roofs' names, for the same reason.
static func building_labels() -> Array[String]:
	return [TranslationServer.translate("Thatch"), TranslationServer.translate("Shingles"),
		TranslationServer.translate("Tiles"), TranslationServer.translate("Slate")]

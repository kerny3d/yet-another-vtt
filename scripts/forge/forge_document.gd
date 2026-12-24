class_name ForgeDocument
extends RefCounted
## A map drawn in Map Forge, as content (feature 025): the editable features
## and the size of the board - never the pixels.
##
## A project keeps this next to the rendered image of the map. The image is
## what the VTT shows; the document is what Map Forge reopens to edit, and what
## will be rendered again whenever the style changes, so every map drawn with
## Map Forge follows one style instead of freezing whichever one it was drawn in.

const FORMAT := 1
## The board as Map Forge has always drawn it: 28 x 20 cells of 50 px.
const DEFAULT_SIZE_CELLS := Vector2i(28, 20)
const DEFAULT_PX_PER_CELL := 50
## How small and how large a map can be, in cells per side (feature 027). The
## upper bound keeps the rendered image (100 px per cell) and its relief within
## what a graphics card handles comfortably.
const MIN_CELLS := 5
const MAX_CELLS := 50

var size_cells := DEFAULT_SIZE_CELLS
var px_per_cell := DEFAULT_PX_PER_CELL
var features: Array[ForgeFeature] = []
## The world it is drawn in (feature 030): a ForgeStyle biome.
var biome := "temperate"

## The board in pixels.
func canvas_size() -> Vector2i:
	return size_cells * px_per_cell

## A copy that shares nothing with this one: Map Forge edits its own, and the
## project's stays as it was until the master saves.
func duplicate_document() -> ForgeDocument:
	return ForgeDocument.from_dict(to_dict())

func to_dict() -> Dictionary:
	var list := []
	for f in features:
		var anchors := []
		for p in f.anchors:
			anchors.append([p.x, p.y])
		var entry := {"mode": f.mode, "key": f.key, "seed": f.seed, "density": f.density,
			"name": f.name, "visible": f.visible, "anchors": anchors}
		if f.mode == "light" or f.mode == "building" or f.mode == "object" or f.angle != 0:
			entry["angle"] = f.angle
		list.append(entry)
	return {
		"format": FORMAT,
		"size_cells": [size_cells.x, size_cells.y],
		"px_per_cell": px_per_cell,
		"biome": biome,
		"features": list,
	}

static func from_dict(data: Dictionary) -> ForgeDocument:
	var doc := ForgeDocument.new()
	var size: Array = data.get("size_cells", [])
	if size.size() == 2:
		doc.size_cells = Vector2i(clampi(int(size[0]), MIN_CELLS, MAX_CELLS),
			clampi(int(size[1]), MIN_CELLS, MAX_CELLS))
	doc.px_per_cell = maxi(1, int(data.get("px_per_cell", DEFAULT_PX_PER_CELL)))
	var biome_name := str(data.get("biome", "temperate"))
	doc.biome = biome_name if ForgeStyle.BIOMES.has(biome_name) else "temperate"
	for entry in data.get("features", []):
		if not entry is Dictionary:
			continue
		var anchors := PackedVector2Array()
		for pair in entry.get("anchors", []):
			if pair is Array and pair.size() == 2:
				anchors.append(Vector2(float(pair[0]), float(pair[1])))
		var f := ForgeFeature.make(str(entry.get("mode", "area")), str(entry.get("key", "")),
			anchors, int(entry.get("seed", 1)))
		f.density = float(entry.get("density", 1.0))
		f.visible = bool(entry.get("visible", true))
		f.angle = posmod(int(entry.get("angle", 0)), 360)
		if f.mode == "building" and anchors.size() != 4:
			continue
		if anchors.size() >= f.min_anchors():
			# Drawings older than names (feature 027) get the default ones.
			f.name = str(entry.get("name", ""))
			if f.name.strip_edges() == "":
				f.name = doc.next_name(f.key)
			doc.features.append(f)
	return doc

## The translated name of a terrain or stroke type: "Forest", "River".
static func type_label(key: String) -> String:
	var entry: Dictionary = ForgePalette.regions().get(key,
		ForgePalette.paths().get(key, ForgePalette.lights().get(key,
			ForgePalette.buildings().get(key, ForgePalette.walls().get(key, ForgePalette.objects().get(key, {}))))))
	return TranslationServer.translate(str(entry.get("label", key)))

## The default name for a new element of type `key`: its label and the first
## number no element of the drawing uses yet.
func next_name(key: String) -> String:
	var label := type_label(key)
	var used := {}
	for f in features:
		used[f.name] = true
	var n := 1
	while used.has("%s %d" % [label, n]):
		n += 1
	return "%s %d" % [label, n]

## The fires of the drawing (feature 031), for whoever draws them live: one
## {key, cell, angle} per visible light, `cell` its point measured in cells
## from the top-left corner of the map.
func lights() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for f in features:
		if f.mode == "light" and f.visible and not f.anchors.is_empty() 				and ForgePalette.lights().has(f.key):
			out.append({"key": f.key, "cell": f.anchors[0] / float(px_per_cell), "angle": f.angle})
	return out

## How a map drawn on this board sits under the global grid: one board cell is
## one grid cell, from the top-left corner. No aligning by hand, ever.
## `image_width` is the rendered image's width when it is not drawn at the
## board's own resolution (the style renders finer, feature 026).
func map_scale(image_width := 0) -> float:
	if image_width > 0:
		return MapData.GRID_CELL_UNIT * size_cells.x / float(image_width)
	return MapData.GRID_CELL_UNIT / px_per_cell

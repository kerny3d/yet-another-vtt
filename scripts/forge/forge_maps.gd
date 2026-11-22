class_name ForgeMaps
## Maps drawn in Map Forge, as maps of the project (feature 025).
##
## A forge map is an ordinary MapData - the VTT shows its image like any other -
## that also carries its ForgeDocument. The image is rendered by Map Forge and
## written under user://, then packed into the .yavtt on save like any map image.
##
## All methods are static.

const IMAGE_DIR := "user://forge_maps"

## A new map for a drawing: aligned to the grid by construction, a combat map.
## `image_width`: the rendered image's width, 0 for the board's own resolution.
static func make_map(document: ForgeDocument, image_path: String, map_name: String,
		image_width := 0) -> MapData:
	var map := MapData.new()
	map.name = map_name
	map.map_type = MapData.MapType.COMBAT
	map.image_path = image_path
	map.forge = document
	map.map_scale = document.map_scale(image_width)
	map.map_offset = Vector2.ZERO
	return map

## Where to write a freshly rendered image of a map. A new name every time: a
## view still showing the previous image never reads a half-written file.
static func new_image_path(map_id: String) -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(IMAGE_DIR))
	return ProjectSettings.globalize_path(IMAGE_DIR.path_join("%s_%d.png" % [map_id.validate_filename(), Time.get_ticks_usec()]))

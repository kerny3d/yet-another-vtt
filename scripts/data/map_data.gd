extends Resource
class_name MapData
## MapData holds everything that defines one map in a VTT session.
##
## It is a Resource so it can be saved/loaded from disk in a later version.
## The fog field is kept separate (FogData) so fog state can be reset
## without recreating the whole map.

## Rendering intent for a map (feature 008).
## COMBAT: grid rendered at true physical scale on the player screen, pan only.
## AMBIENT: fit-to-screen scenic map, grid hidden, free zoom/pan.
enum MapType { COMBAT, AMBIENT }

@export var name: String = "Unnamed Map"

## Map rendering type. Defaults to COMBAT so projects predating this field
## load as combat maps.
@export var map_type: int = MapType.COMBAT

## Display orientation for the player-facing views, one of 0/90/180/270
## (feature 011). Display-only: it never alters cell/grid/fog/token data, and it
## is not applied to the master editing view. Default 0.
@export var rotation_degrees: int = 0

## Path to the map image file (res:// or user://).
@export_file("*.png", "*.jpg", "*.jpeg", "*.webp") var image_path: String = ""

## Width and height of one grid square in pixels on the source image.
## Example: if the map image was drawn at 70px per inch and the grid
## is 1" squares, set this to 70.
@export var grid_cell_px: int = 70

## Explicit column count. 0 = auto-calculated from (image_width - grid_offset_x) / grid_cell_px.
@export var grid_columns: int = 0

## Explicit row count. 0 = auto-calculated from (image_height - grid_offset_y) / grid_cell_px.
@export var grid_rows: int = 0

## Horizontal pixel offset of the grid origin from the image left edge.
@export var grid_offset_x: int = 0

## Vertical pixel offset of the grid origin from the image top edge.
@export var grid_offset_y: int = 0

## Fog state for this specific map. Each map carries its own fog.
## Initialized in _init() rather than inline to avoid script loading order issues:
## if map_data.gd is parsed before fog_data.gd, FogData is not yet registered.
var fog: FogData

## Stable identifier assigned at creation time. Never changes on rename.
var map_id: String = ""

## Enemies placed on this map (feature 010). Initialized in _init() rather than
## inline to avoid script load-order issues (EnemyData may parse after MapData).
var enemies: Array[EnemyData] = []

func _init() -> void:
	map_id = "%d_%d" % [Time.get_ticks_msec(), randi()]
	fog = FogData.new()
	enemies = []

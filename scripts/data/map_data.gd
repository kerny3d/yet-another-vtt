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

## The grid is GLOBAL (feature 017): one square lattice shared by every map, whose
## on-screen cell size comes only from the screen calibration (2.5 cm on combat
## maps). GRID_CELL_UNIT is the internal size of one cell in grid space; cell
## (c, r) always sits at (c, r) * GRID_CELL_UNIT, with no per-map offset.
## What varies per map is how its IMAGE is placed under that grid: map_scale and
## map_offset below.
const GRID_CELL_UNIT := 100.0

## Starting assumption for a freshly added map: its artwork uses this many image
## pixels per grid square (the historical default).
const DEFAULT_IMAGE_PX_PER_CELL := 70.0

## Sane bounds for the per-map image scale.
const MAP_SCALE_MIN := 0.02
const MAP_SCALE_MAX := 50.0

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

## Image alignment under the global grid (feature 017).
## map_scale: grid units per image pixel — how much the image is scaled so its
## own printed squares match the global grid.
@export var map_scale: float = GRID_CELL_UNIT / DEFAULT_IMAGE_PX_PER_CELL

## map_offset: where the image's top-left corner sits in grid space.
@export var map_offset: Vector2 = Vector2.ZERO

## Fog state for this specific map. Each map carries its own fog.
## Initialized in _init() rather than inline to avoid script loading order issues:
## if map_data.gd is parsed before fog_data.gd, FogData is not yet registered.
var fog: FogData

## The drawing, for a map made in Map Forge (feature 025); null for a map made
## from an image. image_path then holds the drawing rendered by Map Forge.
var forge: ForgeDocument = null

## How the master last framed this map in their view (feature 028): the zoom,
## and the point of the map (in grid space) at the centre of the view. A zoom
## of 0 means never framed: the view opens as it always did.
var master_zoom: float = 0.0
## The time of day the map is shown at (feature 031): one of TimeOfDay.NAMES.
var time_of_day: String = "day"
var master_center: Vector2 = Vector2.ZERO
## Stable identifier assigned at creation time. Never changes on rename.
var map_id: String = ""

## Enemies placed on this map (feature 010). Initialized in _init() rather than
## inline to avoid script load-order issues (EnemyData may parse after MapData).
var enemies: Array[EnemyData] = []

func _init() -> void:
	map_id = "%d_%d" % [Time.get_ticks_msec(), randi()]
	fog = FogData.new()
	enemies = []

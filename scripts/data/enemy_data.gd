extends Resource
class_name EnemyData
## EnemyData describes one enemy placed on a specific map (feature 010).
##
## Enemies belong to a single map (the encounter) and do not roam, so the
## position is a single cell rather than a per-map dictionary like PlayerData.
## Enemies are concealed from players by the fog of war; they carry no hit
## points, only an alive/dead flag.

## Stable identifier assigned at creation time.
var id: String = ""

## Master-facing name. Never shown to players; used for the master's own
## identification (with automatic numbering when names collide on a map).
@export var name: String = "Enemy"

## Master-chosen fill color of the square token.
@export var color: Color = Color(0.75, 0.15, 0.15)

## Cell position on the owning map.
@export var cell: Vector2i = Vector2i.ZERO

## Alive/dead state. Dead enemies stay on the map, shown as defeated.
@export var is_dead: bool = false

## Built-in icon id from TokenLibrary, or "" for none (feature 021). Players are
## meant to recognise what they are facing once the fog is off it, so this is
## drawn on every surface, not just the master's.
@export var icon: String = ""

## Square size in grid cells (feature 014): the enemy occupies an N×N block whose
## top-left cell is `cell`. Default 1 (single cell); legacy enemies load as 1.
@export var size: int = 1
## Hidden from the players (feature 028): the master sees it, faded, and can
## move it; the players' screen behaves as if it were not there until the
## master shows it - an ambush prepared in advance.
@export var hidden: bool = false
## Feature 033: "hostile", "neutral" or "ally" (see Attitude). A token that is
## not hostile is a non-player character; files older than this load hostile.
@export var attitude: String = "hostile"

func _init() -> void:
	id = "%d_%d" % [Time.get_ticks_msec(), randi()]

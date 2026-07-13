extends Control
class_name PlayerWindowContent
## PlayerWindowContent is the UI root inside the player Window node.
##
## It shows only:
##   - The map (PLAYER fog mode: opaque gray)
##   - Player tokens
##
## The master controls what is shown by writing to Session.
## This scene has no interactive controls: players look at the projected
## output but cannot interact with the application.
##
## The map is scaled to fill the 16:9 AspectRatioContainer automatically.
## No manual zoom — the map always fits the projected area.

@onready var _map_view: MapView = $AspectContainer/MapContainer/SubViewport/MapView

func _ready() -> void:
	Session.player_map_changed.connect(_on_player_map_changed)
	resized.connect(_on_resized)

func _on_player_map_changed(_index: int, _map: MapData) -> void:
	call_deferred("_fit_map")

func _on_resized() -> void:
	call_deferred("_fit_map")

func _fit_map() -> void:
	_map_view.fit_to_viewport()
	_map_view.apply_player_zoom_factor(Session.player_zoom_factor)

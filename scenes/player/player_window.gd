extends Control
class_name PlayerWindowContent
## PlayerWindowContent is the UI root inside the player Window node.
##
## It shows only:
##   - The map (PLAYER fog mode: opaque gray)
##   - Player tokens, and enemies once the fog is off them
##   - The calibration reference while the master is calibrating
##
## The master controls what is shown by writing to Session.
## This scene has no interactive controls: players look at the projected
## output but cannot interact with the application.
##
## The map fills the whole window (feature 008 removed the old 16:9 box, which
## broke the one-to-one pixel mapping physical scale needs). Combat maps render
## at true physical size, 2.5 cm per cell; ambient maps fit the window and
## follow the zoom the master sets from the preview.

@onready var _map_view: MapView = $MapContainer/SubViewport/MapView
@onready var _calibration_overlay: CalibrationReferenceOverlay = $CalibrationOverlay

func _ready() -> void:
	Session.player_map_changed.connect(_on_player_map_changed)
	Session.player_physical_scale_changed.connect(_on_physical_scale_changed)
	Session.calibration_reference_toggled.connect(_on_calibration_reference_toggled)
	Session.calibration_reference_scale_changed.connect(_on_calibration_reference_scale_changed)
	resized.connect(_on_resized)

func _on_calibration_reference_toggled(visible_: bool) -> void:
	if visible_:
		_calibration_overlay.set_ppcm(Session.player_physical_ppcm)
	_calibration_overlay.visible = visible_

func _on_calibration_reference_scale_changed(ppcm: float) -> void:
	_calibration_overlay.set_ppcm(ppcm)

func _on_player_map_changed(_index: int, _map: MapData) -> void:
	call_deferred("_fit_map")

func _on_resized() -> void:
	call_deferred("_fit_map")

func _on_physical_scale_changed(_ppcm: float, _calibrated: bool) -> void:
	call_deferred("_fit_map")

## Combat maps render at physical scale (2.5 cm cells); ambient maps fit the
## screen and honor the free zoom factor. Feature 008.
func _fit_map() -> void:
	var map := Session.maps[Session.player_map_index] if _has_player_map() else null
	if map != null and int(map.map_type) == MapData.MapType.COMBAT:
		_map_view.apply_combat_physical_scale()
	else:
		_map_view.fit_to_viewport()
		_map_view.apply_player_zoom_factor(Session.player_zoom_factor)

func _has_player_map() -> bool:
	return Session.player_map_index >= 0 and Session.player_map_index < Session.maps.size()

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
	_setup_dice()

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
	_dice_tray.px_per_cm = _dice_px_per_cm()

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

# --- Dice (feature 024) ---
#
# Public rolls land here: the dice roll over the map, bounce off the screen
# edges and the visible miniatures, and stay until the master clears them.

## Used until the screen is calibrated: about a 24" full-HD screen.
const UNCALIBRATED_PX_PER_CM := 37.0

var _dice_tray: DiceTray
var _dice_roll: DiceRoll = null

## The tray the dice roll in; the master shows the same picture in its preview.
func dice_tray() -> DiceTray:
	return _dice_tray

func _setup_dice() -> void:
	_dice_tray = DiceTray.new()
	_dice_tray.name = "DiceTray"
	add_child(_dice_tray)
	# Over the map, under the calibration reference.
	move_child(_dice_tray, _calibration_overlay.get_index())
	_dice_tray.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dice_tray.px_per_cm = _dice_px_per_cm()
	_dice_tray.settled.connect(_on_dice_settled)
	Session.dice_thrown.connect(_on_dice_thrown)
	Session.dice_cleared.connect(func() -> void:
		_dice_roll = null
		_dice_tray.clear())

func _dice_px_per_cm() -> float:
	return Session.player_physical_ppcm if Session.player_physical_ppcm > 0.0 else UNCALIBRATED_PX_PER_CM

func _on_dice_thrown(roll: DiceRoll) -> void:
	_dice_roll = roll
	_dice_tray.set_obstacles(_map_view.miniature_circles())
	_dice_tray.throw(roll.physical_dice())

func _on_dice_settled(faces: PackedInt32Array) -> void:
	if _dice_roll == null:
		return
	_dice_roll.faces = faces
	var roll := _dice_roll
	_dice_roll = null
	Session.report_dice(roll)

extends Node2D
class_name TokenNode
## TokenNode is the visual representation of one player token on the map.
##
## It displays the token's icon and player name label.
## Position is set in pixels by MapView when the map loads or Session
## emits player_moved. TokenNode does not move itself.
##
## To drag a token, MapView handles mouse input and calls
## Session.move_player(); this node just renders.

@onready var _icon: Sprite2D = $Icon
@onready var _label: Label = $Label

var data: PlayerData = null

var _use_fallback: bool = false
var _fallback_color: Color = Color.WHITE
var _radius: float = 0.0

func setup(player_data: PlayerData, cell_size_px: int) -> void:
	data = player_data
	_label.text = player_data.player_name
	_icon.texture = null
	_use_fallback = false

	if player_data.token_path != "":
		var tex := _load_texture(player_data.token_path)
		if tex:
			_icon.texture = tex

	if _icon.texture:
		var icon_size := cell_size_px * 0.85
		_icon.scale = Vector2(
			icon_size / _icon.texture.get_width(),
			icon_size / _icon.texture.get_height()
		)
	else:
		_use_fallback = true
		_fallback_color = player_data.token_color if player_data.token_color.a > 0.0 else Color.GRAY
		_radius = cell_size_px * 0.40
		queue_redraw()

func _draw() -> void:
	if not _use_fallback:
		return
	draw_circle(Vector2.ZERO, _radius, _fallback_color)
	draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 48, Color(0, 0, 0, 0.5), 2.0)

func move_to_cell(cell: Vector2i, cell_size_px: int, grid_offset: Vector2 = Vector2.ZERO) -> void:
	position = grid_offset + Vector2(
		(cell.x + 0.5) * cell_size_px,
		(cell.y + 0.5) * cell_size_px
	)

func _load_texture(path: String) -> Texture2D:
	if path.begins_with("res://"):
		return load(path) as Texture2D
	var image := Image.load_from_file(path)
	if image == null:
		return null
	return ImageTexture.create_from_image(image)

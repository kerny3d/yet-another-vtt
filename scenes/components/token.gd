extends Node2D
class_name TokenNode
## TokenNode is the visual representation of one player token on the map.
##
## It displays the token's icon and player name label.
## Position is set in pixels by MapView when the map loads or Session
## emits token_moved. TokenNode does not move itself.
##
## To drag a token, MapView handles mouse input and calls
## Session.move_token(); this node just renders.

@onready var _icon: Sprite2D = $Icon
@onready var _label: Label = $Label

var data: TokenData = null

func setup(token_data: TokenData, cell_size_px: int) -> void:
	data = token_data
	_label.text = token_data.player_name
	if token_data.icon_path != "":
		var tex := load(token_data.icon_path) as Texture2D
		if tex:
			_icon.texture = tex
	# Scale the icon to fit within the cell (leaving a small margin).
	var icon_size := cell_size_px * 0.85
	_icon.scale = Vector2(
		icon_size / _icon.texture.get_width(),
		icon_size / _icon.texture.get_height()
	) if _icon.texture else Vector2.ONE

func move_to_cell(cell: Vector2i, cell_size_px: int, grid_offset: Vector2 = Vector2.ZERO) -> void:
	position = grid_offset + Vector2(
		(cell.x + 0.5) * cell_size_px,
		(cell.y + 0.5) * cell_size_px
	)

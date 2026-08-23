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

## A token renders either a player (circle) or an enemy (square). Feature 010.
enum Kind { PLAYER, ENEMY }
var _kind: int = Kind.PLAYER

var data: PlayerData = null
## Backing enemy when _kind == ENEMY (feature 010).
var enemy: EnemyData = null

var _use_fallback: bool = false
var _fallback_color: Color = Color.WHITE
var _radius: float = 0.0

# Feature 009: on the Player Display tokens show derived initials inside the
# token; master surfaces keep the full-name Label.
var _show_initials: bool = false
var _initials: String = ""
var _cell_px: int = 0

const MAX_INITIALS := 3
## Initials font height as a fraction of the cell size.
const INITIALS_FONT_FRACTION := 0.45
## Perceived-luminance threshold above which a fill counts as "light".
const LIGHT_LUMINANCE_THRESHOLD := 0.55
const INITIALS_OUTLINE_PX := 4

# Enemy rendering (feature 010).
## Enemy square side as a fraction of the cell size.
const ENEMY_SQUARE_FRACTION := 0.72
const ENEMY_BORDER_PX := 2.0
## How far a dead enemy's color is pushed toward mid-gray (0 = none, 1 = full).
const DEAD_DESATURATION := 0.7
const DEAD_X_THICKNESS := 3.0

func is_enemy() -> bool:
	return _kind == Kind.ENEMY

## Derive display initials from a player name (feature 009).
## Multiple words → first letter of the first three words; single word → its
## first two letters; uppercase; empty when the name has no usable letters.
static func compute_initials(name: String) -> String:
	var words := name.strip_edges().split(" ", false)
	var result := ""
	if words.size() >= 2:
		for word in words:
			if result.length() >= MAX_INITIALS:
				break
			if word.length() > 0:
				result += word[0]
	elif words.size() == 1:
		result = words[0].substr(0, 2)
	result = result.to_upper()
	# Keep only characters that actually change under upper-casing OR are letters;
	# a symbol/digit-only name yields no meaningful initials.
	if result.strip_edges() == "" or not _has_letter(result):
		return ""
	return result.substr(0, MAX_INITIALS)

static func _has_letter(text: String) -> bool:
	return text.to_lower() != text.to_upper()

func setup(player_data: PlayerData, cell_size_px: int, show_initials: bool = false) -> void:
	_kind = Kind.PLAYER
	enemy = null
	data = player_data
	_cell_px = cell_size_px
	_show_initials = show_initials
	_initials = compute_initials(player_data.player_name) if show_initials else ""
	# Master surfaces show the full-name Label; the Player Display draws initials.
	_label.visible = not show_initials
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

## Configure this token to render an enemy (feature 010): a colored square, with
## the name shown only on master surfaces (show_name), and a defeated style when
## the enemy is dead.
func setup_enemy(enemy_data: EnemyData, cell_size_px: int, show_name: bool) -> void:
	_kind = Kind.ENEMY
	enemy = enemy_data
	data = null
	_cell_px = cell_size_px
	_show_initials = false
	_icon.texture = null
	_use_fallback = false
	_label.visible = show_name
	_label.text = enemy_data.name
	queue_redraw()

func _draw() -> void:
	if _kind == Kind.ENEMY:
		_draw_enemy()
		return
	if _use_fallback:
		draw_circle(Vector2.ZERO, _radius, _fallback_color)
		draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 48, Color(0, 0, 0, 0.5), 2.0)
	if _show_initials and _initials != "":
		_draw_initials()

## Draw an enemy as a filled square (circle-distinct), with a defeated overlay
## when dead. Feature 010.
func _draw_enemy() -> void:
	if enemy == null:
		return
	# Feature 014: cover the enemy's N×N block, leaving the same thin margin a 1×1
	# token has (so grid lines stay visible around the block).
	var side := enemy.size * _cell_px - _cell_px * (1.0 - ENEMY_SQUARE_FRACTION)
	var half := side * 0.5
	var rect := Rect2(-half, -half, side, side)
	var fill := enemy.color
	if enemy.is_dead:
		var gray := fill.get_luminance()
		fill = fill.lerp(Color(gray, gray, gray), DEAD_DESATURATION)
	draw_rect(rect, fill)
	draw_rect(rect, Color(0, 0, 0, 0.5), false, ENEMY_BORDER_PX)
	if enemy.is_dead:
		var x_color := Color(0.1, 0.0, 0.0)
		draw_line(Vector2(-half, -half), Vector2(half, half), x_color, DEAD_X_THICKNESS)
		draw_line(Vector2(-half, half), Vector2(half, -half), x_color, DEAD_X_THICKNESS)

## Draw the initials centered on the token origin (feature 009). Disc tokens get
## a luminance-based contrast color; icon tokens get an outlined glyph so the
## text reads over any image.
func _draw_initials() -> void:
	var font := ThemeDB.fallback_font
	var font_size := int(_cell_px * INITIALS_FONT_FRACTION)
	if font_size <= 0:
		return
	var text_size := font.get_string_size(_initials, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
	# Baseline-centered: shift down by roughly half the ascent.
	var pos := Vector2(-text_size.x * 0.5, font.get_ascent(font_size) * 0.5)
	if _use_fallback:
		var text_color := Color.BLACK if _is_light(_fallback_color) else Color.WHITE
		font.draw_string(get_canvas_item(), pos, _initials, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, text_color)
	else:
		# Over an image: outline for contrast regardless of the underlying pixels.
		font.draw_string_outline(get_canvas_item(), pos, _initials, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, INITIALS_OUTLINE_PX, Color.BLACK)
		font.draw_string(get_canvas_item(), pos, _initials, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)

## Perceived-luminance test (Rec. 601 weights) for choosing text contrast.
func _is_light(color: Color) -> bool:
	var luminance := 0.299 * color.r + 0.587 * color.g + 0.114 * color.b
	return luminance > LIGHT_LUMINANCE_THRESHOLD

## Center the token on its cell, or on the N×N block for a multi-cell enemy
## (feature 014). `cell` is the top-left cell; size 1 == single cell (unchanged).
func move_to_cell(cell: Vector2i, cell_size_px: int, grid_offset: Vector2 = Vector2.ZERO, size: int = 1) -> void:
	position = grid_offset + (Vector2(cell) + Vector2(size, size) * 0.5) * cell_size_px

func _load_texture(path: String) -> Texture2D:
	if path.begins_with("res://"):
		return load(path) as Texture2D
	var image := Image.load_from_file(path)
	if image == null:
		return null
	return ImageTexture.create_from_image(image)

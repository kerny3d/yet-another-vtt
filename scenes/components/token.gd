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
## Feature 033: the coloured edge that tells hostile, neutral and ally apart,
## and how round a friendly token's corners are, as a fraction of its side.
const ATTITUDE_EDGE_PX := 3.0
const ROUNDED_CORNER_FRACTION := 0.28
## How far a dead enemy's color is pushed toward mid-gray (0 = none, 1 = full).
## All the way: a defeated enemy should read as drained at a glance, across the
## table, without anyone comparing shades (feature 021).
const DEAD_DESATURATION := 1.0
## Band the dead grey is kept inside, so a corpse never matches the map under it.
const DEAD_GRAY_MIN := 0.30
const DEAD_GRAY_MAX := 0.46
## Library icon size as a fraction of the token it sits on.
const ICON_FRACTION := 0.62
## Gap between the bottom of a token and its name, and the outline that keeps
## that name readable now that it sits on the map rather than on the token.
const LABEL_GAP := 3.0
const LABEL_OUTLINE_PX := 4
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
	_icon.modulate = Color.WHITE
	_use_fallback = false

	# A picture the master supplied replaces the token outright; a library icon
	# instead sits on top of the coloured disc, so colour and shape both read.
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
		_apply_library_icon(player_data.icon, _fallback_color, cell_size_px * ICON_FRACTION, false)

	# Feature 021 over feature 009: initials exist so the players can tell tokens
	# apart on their screen, and a picture does that job better than two letters.
	# Drawing both only stacks them on top of each other - which is also what a
	# custom token image did before there was a library at all.
	if _icon.texture != null:
		_show_initials = false
		_initials = ""
	_place_label(_radius if _use_fallback else cell_size_px * 0.425)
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
	_icon.modulate = Color.WHITE
	_use_fallback = false
	_label.visible = show_name
	_label.text = enemy_data.name
	var side := enemy_data.size * cell_size_px - cell_size_px * (1.0 - ENEMY_SQUARE_FRACTION)
	_apply_library_icon(enemy_data.icon, _enemy_fill(enemy_data), side * ICON_FRACTION, enemy_data.is_dead)
	_place_label(side * 0.5)
	queue_redraw()

## Put the name under the token rather than across it, measured from whatever
## the token actually is - a disc, a supplied picture, or an N x N block.
##
## The old fixed offset only ever looked right while every token was one cell
## wide: on a 2x2 enemy it landed in the middle of the square, and once there
## was an icon under it the two became one smudge. The name also gets an outline
## now, because moving it off the token means it lands on the map instead.
func _place_label(extent: float) -> void:
	var width := maxf(_cell_px * 2.0, extent * 2.5)
	_label.size = Vector2(width, 0.0)
	_label.position = Vector2(-width * 0.5, extent + LABEL_GAP)
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_label.add_theme_constant_override("outline_size", LABEL_OUTLINE_PX)

## Place a library silhouette on top of the token.
##
## The glyph is tinted rather than drawn in its own colours: it takes black or
## white depending on what it is sitting on, which keeps it readable on a yellow
## token and a navy one alike, and keeps the colour coding doing the work it
## already did. A dead enemy fades it along with everything else.
func _apply_library_icon(icon_id: String, fill: Color, target_px: float, dead: bool) -> void:
	var tex := TokenLibrary.texture(icon_id)
	if tex == null or target_px <= 0.0:
		return
	_icon.texture = tex
	_icon.scale = Vector2(target_px / tex.get_width(), target_px / tex.get_height())
	var ink := Color.BLACK if fill.get_luminance() > LIGHT_LUMINANCE_THRESHOLD else Color.WHITE
	_icon.modulate = ink.lerp(Color(0.35, 0.35, 0.35), 0.5) if dead else ink

## The square's fill, drained of colour when the enemy is down. Shared so the
## icon on top is tinted against the colour actually drawn underneath it.
##
## Desaturating alone is not enough: a dark red and a pale yellow collapse onto
## greys at opposite ends, and one of the two then matches whatever the map is
## and vanishes. The grey is clamped into a mid band instead, so every corpse
## lands in the same readable range whatever colour it had in life.
func _enemy_fill(enemy_data: EnemyData) -> Color:
	if not enemy_data.is_dead:
		return enemy_data.color
	var gray := clampf(enemy_data.color.get_luminance(), DEAD_GRAY_MIN, DEAD_GRAY_MAX)
	return enemy_data.color.lerp(Color(gray, gray, gray), DEAD_DESATURATION)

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
	# Feature 033: the edge says hostile, neutral or ally - by colour, and by
	# rounded corners for whoever is not hostile.
	var box := StyleBoxFlat.new()
	box.bg_color = _enemy_fill(enemy)
	box.border_color = Attitude.edge_color(enemy.attitude)
	if enemy.is_dead:
		box.border_color = box.border_color.lerp(Color(0.4, 0.4, 0.4), 0.6)
	box.set_border_width_all(int(ATTITUDE_EDGE_PX))
	if Attitude.rounded(enemy.attitude):
		box.set_corner_radius_all(int(side * ROUNDED_CORNER_FRACTION))
		box.corner_detail = 6
	# A dark halo keeps the coloured edge readable on a map of the same colour.
	box.shadow_color = Color(0, 0, 0, 0.55)
	box.shadow_size = 2
	draw_style_box(box, rect)
	if enemy.hidden:
		# Feature 028: a dashed white edge reads as "not really there".
		var corners := [Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)]
		for i in 4:
			draw_dashed_line(corners[i], corners[(i + 1) % 4], Color(1, 1, 1, 0.95), ENEMY_BORDER_PX + 1.0, 8.0)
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

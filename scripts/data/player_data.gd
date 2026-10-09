extends Resource
class_name PlayerData
## PlayerData describes one player character in a VTT session.
##
## Positions are stored per-map using map_id as key so the player's token
## can be on different cells on different maps simultaneously.

var id: String = ""
@export var player_name: String = "Player"
@export_file("*.png", "*.jpg", "*.jpeg", "*.webp") var token_path: String = ""
@export var always_visible: bool = true
## Built-in icon id from TokenLibrary, or "" for none. An id rather than a path,
## so the choice travels with the project to any machine (feature 021).
@export var icon: String = ""
## map_id (String) → Vector2i cell position on that map.
var positions: Dictionary = {}
## Fallback color used when token_path is empty. Alpha=0 means unassigned.
var token_color: Color = Color(0, 0, 0, 0)

const _PALETTE: Array = [
	Color(0.92, 0.26, 0.21),  # red
	Color(0.13, 0.59, 0.95),  # blue
	Color(0.30, 0.69, 0.31),  # green
	Color(1.00, 0.76, 0.03),  # yellow
	Color(0.61, 0.15, 0.69),  # purple
	Color(1.00, 0.60, 0.00),  # orange
	Color(0.00, 0.74, 0.83),  # cyan
	Color(0.96, 0.26, 0.62),  # pink
]

static func pick_color(used_colors: Array[Color]) -> Color:
	for c in _PALETTE:
		var taken := false
		for u in used_colors:
			if u.is_equal_approx(c):
				taken = true
				break
		if not taken:
			return c
	return _PALETTE[used_colors.size() % _PALETTE.size()]

static func create(name: String, token: String) -> PlayerData:
	var p := PlayerData.new()
	p.id = "%d_%d" % [Time.get_ticks_msec(), randi()]
	p.player_name = name
	p.token_path = token
	return p

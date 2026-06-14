# Data Model: Godot VTT
# This file documents the data model as GDScript class signatures.
# Actual implementations are in scripts/data/*.gd

# ─── Session (Autoload: res://scripts/autoload/session.gd) ───────────────────
# Global state. One instance per running application.
#
# Properties:
#   maps: Array[MapData]          - ordered list of loaded maps (one per tab)
#   tokens: Array[TokenData]      - all tokens in the current session
#   current_map_index: int        - index of the active map tab
#
# Signals:
#   map_added(map: MapData)
#   map_switched(index: int, map: MapData)
#   fog_changed(map_index: int, cell: Vector2i, is_hidden: bool)
#   token_moved(token: TokenData)
#   token_added(token: TokenData)

# ─── MapData (Resource: res://scripts/data/map_data.gd) ──────────────────────
# Describes one map. Lives in Session.maps[].
#
# Properties:
#   name: String                  - display name shown in the tab
#   image_path: String            - res:// or user:// path to the map image
#   grid_cell_px: int             - pixels per grid cell (source image scale)
#   fog: FogData                  - fog state for this map (owned by this map)
#   player_zoom: float            - last zoom applied on the player window
#   player_offset: Vector2        - last pan offset on the player window

# ─── FogData (Resource: res://scripts/data/fog_data.gd) ──────────────────────
# Sparse fog state for one map. Owned by MapData.
#
# Internal storage:
#   _hidden_cells: Dictionary     - keys are Vector2i; value is always true
#                                   absent key = revealed cell
#
# Methods:
#   set_cell(cell: Vector2i, hidden: bool) -> void
#   is_hidden(cell: Vector2i) -> bool
#   all_hidden_cells() -> Array[Vector2i]
#   hide_rect(top_left: Vector2i, bottom_right: Vector2i) -> void
#   reveal_all() -> void
#   hide_all(cols: int, rows: int) -> void

# ─── TokenData (Resource: res://scripts/data/token_data.gd) ──────────────────
# Describes one player character token. Lives in Session.tokens[].
#
# Properties:
#   id: int                       - unique ID within the session
#   player_name: String           - character name shown as label
#   icon_path: String             - res:// or user:// path to the token image
#   map_position: Vector2i        - current cell (col, row) on the map
#   always_visible: bool          - if true, token renders above fog on player window

# ─── AudioTrackData (Resource: res://scripts/data/audio_track_data.gd) ───────
# Describes one ambient sound category. Lives in MasterWindow's _audio_tracks[].
#
# Properties:
#   label: String                 - display name ("Rain", "Forest", etc.)
#   category: AudioTrackData.Category  - enum: RAIN, STREET_CROWD, FOREST, COMBAT, MUSIC
#   audio_path: String            - res:// path to the OGG/WAV file
#   volume: float                 - 0.0 to 1.0 linear volume
#   is_playing: bool              - current play state

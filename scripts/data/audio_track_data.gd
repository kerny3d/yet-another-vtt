extends Resource
class_name AudioTrackData
## AudioTrackData describes one ambient audio track in the VTT mixer.
##
## Each track maps to a category of ambient sound. The master can
## independently play, stop, and adjust volume for each category.

enum Category {
	RAIN,
	STREET_CROWD,
	FOREST,
	COMBAT,
	MUSIC,
}

## Human-readable label shown in the audio mixer panel.
@export var label: String = ""

## Which sound category this track represents.
@export var category: Category = Category.RAIN

## Path to the audio file (res:// or user://). Must be OGG or WAV.
@export_file("*.ogg", "*.wav") var audio_path: String = ""

## Current volume in the range 0.0 (silent) to 1.0 (full volume).
var volume: float = 0.8

## Whether this track is currently playing.
var is_playing: bool = false

const SUPPORTED_AUDIO_EXTS := ["ogg", "wav"]

## Returns one AudioTrackData per audio file found in dir_path.
## Files with unsupported extensions are silently ignored.
## Returns an empty array if the directory cannot be opened.
static func make_from_directory(dir_path: String) -> Array[AudioTrackData]:
	var tracks: Array[AudioTrackData] = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return tracks
	dir.list_dir_begin()
	var file := dir.get_next()
	while file != "":
		if not dir.current_is_dir() and file.get_extension().to_lower() in SUPPORTED_AUDIO_EXTS:
			var t := AudioTrackData.new()
			t.label = file.get_basename()
			t.category = Category.MUSIC
			t.audio_path = dir_path.path_join(file)
			tracks.append(t)
		file = dir.get_next()
	return tracks

static func make_defaults() -> Array[AudioTrackData]:
	var tracks: Array[AudioTrackData] = []
	var defs := [
		["Rain", Category.RAIN],
		["Street Crowd", Category.STREET_CROWD],
		["Forest", Category.FOREST],
		["Combat", Category.COMBAT],
		["Music", Category.MUSIC],
	]
	for def in defs:
		var t := AudioTrackData.new()
		t.label = def[0]
		t.category = def[1]
		tracks.append(t)
	return tracks

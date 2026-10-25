extends Control
class_name AudioPanel
## AudioPanel is the audio mixer UI for the master window.
##
## It shows one row per audio track with a play/stop toggle, label, volume
## slider, and a remove button. Multiple tracks can play simultaneously.
##
## AudioPanel does not hold audio state; it reads from and writes to
## the track list passed via setup().

signal track_toggled(track: AudioTrackData)
signal volume_changed(track: AudioTrackData, value: float)
signal track_removed(track: AudioTrackData)

var _tracks: Array[AudioTrackData] = []

func setup(tracks: Array[AudioTrackData]) -> void:
	_tracks = tracks
	_rebuild_ui()

func _rebuild_ui() -> void:
	for child in get_children():
		child.queue_free()

	var vbox := VBoxContainer.new()
	add_child(vbox)

	for track in _tracks:
		var row := _make_track_row(track)
		vbox.add_child(row)

func _make_track_row(track: AudioTrackData) -> HBoxContainer:
	var row := HBoxContainer.new()

	var toggle := Button.new()
	toggle.toggle_mode = true
	# Start from the track's real state: a rebuild used to draw every button as
	# stopped, even over a track that was still playing.
	toggle.set_pressed_no_signal(track.is_playing)
	toggle.text = "■" if track.is_playing else "▶"
	toggle.toggled.connect(func(on: bool) -> void:
		track.is_playing = on
		toggle.text = "■" if on else "▶"
		track_toggled.emit(track)
	)

	var label := Label.new()
	label.text = track.label
	label.custom_minimum_size.x = 80
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.01
	slider.value = track.volume
	slider.custom_minimum_size.x = 80
	slider.value_changed.connect(func(val: float) -> void:
		track.volume = val
		volume_changed.emit(track, val)
	)

	var remove_btn := Button.new()
	remove_btn.text = "✕"
	remove_btn.custom_minimum_size = Vector2(24, 0)
	remove_btn.pressed.connect(func() -> void: track_removed.emit(track))

	row.add_child(toggle)
	row.add_child(label)
	row.add_child(slider)
	row.add_child(remove_btn)
	return row

class_name TownPopup
extends PopupPanel
## The choices of the village and city generator (feature 059). It stays open
## after generating: rolling again until one likes the result is the point.

signal requested(options: Dictionary)

const _DICE := preload("res://assets/ui/tabler/dice-5.svg")

var _options := {"kind": "village", "density": 0.7, "walls": false, "seed": randi_range(1, 99999)}

## Built when it opens, so its texts are always in the current language.
func open_under(control: Control) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.145, 0.149, 0.165)
	back.border_color = Color(1.0, 1.0, 1.0, 0.14)
	back.set_border_width_all(1)
	back.set_corner_radius_all(6)
	back.set_content_margin_all(12)
	add_theme_stylebox_override("panel", back)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	var grid := GridContainer.new()
	grid.columns = 2
	box.add_child(grid)

	var kind := OptionButton.new()
	for key in ForgeTown.KINDS:
		kind.add_item(ForgeTown.kind_label(key))
	kind.select(ForgeTown.KINDS.find(_options["kind"]))
	kind.item_selected.connect(func(i: int) -> void: _options["kind"] = ForgeTown.KINDS[i])
	_row(grid, tr("Kind"), kind)

	var crowd := HSlider.new()
	crowd.min_value = 0.1
	crowd.max_value = 1.0
	crowd.step = 0.05
	crowd.value = _options["density"]
	crowd.custom_minimum_size.x = 150
	crowd.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	crowd.tooltip_text = tr("From a few scattered houses to a crowded town")
	crowd.value_changed.connect(func(v: float) -> void: _options["density"] = v)
	_row(grid, tr("Houses"), crowd)

	var walls := CheckButton.new()
	walls.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	walls.button_pressed = _options["walls"]
	walls.tooltip_text = tr("A palisade round a village, a town wall round a city")
	walls.toggled.connect(func(on: bool) -> void: _options["walls"] = on)
	_row(grid, tr("Walled"), walls)

	var seed_spin := SpinBox.new()
	seed_spin.min_value = 1
	seed_spin.max_value = 99999
	seed_spin.value = _options["seed"]
	seed_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seed_spin.value_changed.connect(func(v: float) -> void: _options["seed"] = int(v))
	_row(grid, tr("Seed"), seed_spin)

	var buttons := HBoxContainer.new()
	box.add_child(buttons)
	var go := Button.new()
	go.text = tr("Generate")
	go.theme_type_variation = &"PrimaryButton"
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.pressed.connect(func() -> void: requested.emit(_options.duplicate()))
	buttons.add_child(go)
	var again := Button.new()
	again.icon = _DICE
	again.tooltip_text = tr("Try another: a new seed in place of the last one")
	again.pressed.connect(func() -> void:
		seed_spin.value = randi_range(1, 99999)
		requested.emit(_options.duplicate()))
	buttons.add_child(again)

	var note := Label.new()
	note.text = tr("Houses follow the roads you drew. With no roads, it draws them too.")
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = 230
	note.modulate.a = 0.7
	box.add_child(note)
	reset_size()
	popup(Rect2i(Vector2i(control.get_screen_position() + Vector2(0.0, control.size.y + 4.0)), Vector2i.ZERO))

func _row(grid: GridContainer, text: String, control: Control) -> void:
	var label := Label.new()
	label.text = text
	grid.add_child(label)
	grid.add_child(control)

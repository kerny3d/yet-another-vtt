class_name DicePanel
extends VBoxContainer
## The master's dice (feature 024): pick the dice, roll them in public - on the
## players' screen - or in secret, in a small tray only the master sees, and
## keep a history of what came up.
##
## Public rolls go through Session (throw_public_dice), the players' screen
## throws them and reports back with dice_settled. Secret rolls never leave
## this panel.

const HISTORY_SIZE := 50
## How much table the secret tray shows across, in cm.
const SECRET_TABLE_CM := 22.0
const ERROR_COLOR := Color("ef8b8b")
const SECRET_COLOR := Color("e2a33c")

var _expression: LineEdit
var _clear_btn: Button
var _secret_check: CheckButton
var _roll_btn: Button
var _hide_btn: Button
var _error: Label
var _secret_title: Label
var _tray: DiceTray
var _history_title: Label
var _history: VBoxContainer
var _die_buttons := {}
var _secret_roll: DiceRoll = null

func _ready() -> void:
	add_theme_constant_override("separation", 6)

	var dice_row := HFlowContainer.new()
	for kind in DiceRoll.KINDS:
		var btn := Button.new()
		btn.text = kind
		btn.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		btn.custom_minimum_size = Vector2(46, 0)
		btn.add_theme_color_override("font_color", Die.COLORS[kind].lightened(0.25))
		btn.pressed.connect(func() -> void:
			_expression.text = DiceRoll.with_die(_expression.text, kind)
			_show_error(""))
		dice_row.add_child(btn)
		_die_buttons[kind] = btn
	add_child(dice_row)

	var expression_row := HBoxContainer.new()
	_expression = LineEdit.new()
	_expression.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_expression.text_submitted.connect(func(_text: String) -> void: _roll())
	_expression.text_changed.connect(func(_text: String) -> void: _show_error(""))
	expression_row.add_child(_expression)
	_clear_btn = Button.new()
	_clear_btn.text = "✕"
	_clear_btn.pressed.connect(func() -> void:
		_expression.text = ""
		_show_error(""))
	expression_row.add_child(_clear_btn)
	add_child(expression_row)

	var roll_row := HBoxContainer.new()
	_secret_check = CheckButton.new()
	_secret_check.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	roll_row.add_child(_secret_check)
	_roll_btn = Button.new()
	_roll_btn.theme_type_variation = &"PrimaryButton"
	_roll_btn.custom_minimum_size = Vector2(90, 0)
	_roll_btn.pressed.connect(_roll)
	roll_row.add_child(_roll_btn)
	add_child(roll_row)

	_error = Label.new()
	_error.add_theme_color_override("font_color", ERROR_COLOR)
	_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_error.visible = false
	add_child(_error)

	_hide_btn = Button.new()
	_hide_btn.pressed.connect(Session.clear_public_dice)
	add_child(_hide_btn)

	_secret_title = Label.new()
	_secret_title.theme_type_variation = &"DimLabel"
	add_child(_secret_title)
	var tray_frame := PanelContainer.new()
	tray_frame.custom_minimum_size = Vector2(0, 150)
	_tray = DiceTray.new()
	_tray.resized.connect(func() -> void: _tray.px_per_cm = _tray.size.x / SECRET_TABLE_CM)
	_tray.settled.connect(_on_secret_settled)
	tray_frame.add_child(_tray)
	add_child(tray_frame)

	_history_title = Label.new()
	_history_title.theme_type_variation = &"DimLabel"
	add_child(_history_title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# The history is the point of the panel once the dice have stopped: it
	# keeps some room however short the tab is.
	scroll.custom_minimum_size = Vector2(0, 110)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_history = VBoxContainer.new()
	_history.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_history)
	add_child(scroll)

	Session.dice_settled.connect(_add_to_history)
	_retranslate()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _roll_btn != null:
		_retranslate()

func _retranslate() -> void:
	for kind in _die_buttons:
		(_die_buttons[kind] as Button).tooltip_text = tr("Add a %s") % kind
	_expression.placeholder_text = tr("e.g. 2d6+3")
	_clear_btn.tooltip_text = tr("Clear")
	_secret_check.text = tr("Secret roll")
	_secret_check.tooltip_text = tr("Only you see the dice and the result")
	_roll_btn.text = tr("Roll")
	_hide_btn.text = tr("Hide the dice")
	_hide_btn.tooltip_text = tr("Take the dice off the players' screen")
	_secret_title.text = tr("Secret rolls")
	_history_title.text = tr("History")

## Roll what the expression says, publicly or in secret.
func _roll() -> void:
	var parsed := DiceRoll.parse(_expression.text)
	if parsed["roll"] == null:
		var reason := str(parsed["error"])
		_show_error(reason)
		return
	_show_error("")
	var roll: DiceRoll = parsed["roll"]
	roll.secret = _secret_check.button_pressed
	_expression.text = roll.expression()
	if roll.secret:
		_secret_roll = roll
		_tray.throw(roll.physical_dice())
	else:
		Session.throw_public_dice(roll)

func _on_secret_settled(faces: PackedInt32Array) -> void:
	if _secret_roll == null:
		return
	_secret_roll.faces = faces
	var roll := _secret_roll
	_secret_roll = null
	_add_to_history(roll)

func _add_to_history(roll: DiceRoll) -> void:
	var entry := Label.new()
	entry.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	entry.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	entry.text = "%s  %s" % [tr("Secret") if roll.secret else tr("Public"), roll.summary()]
	if roll.secret:
		entry.add_theme_color_override("font_color", SECRET_COLOR)
	_history.add_child(entry)
	_history.move_child(entry, 0)
	while _history.get_child_count() > HISTORY_SIZE:
		var oldest := _history.get_child(_history.get_child_count() - 1)
		_history.remove_child(oldest)
		oldest.queue_free()

func _show_error(message: String) -> void:
	_error.text = message
	_error.visible = message != ""

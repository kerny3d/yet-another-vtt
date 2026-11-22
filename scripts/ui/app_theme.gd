class_name AppTheme
extends RefCounted
## The app's dark, compact look (features 016 and 022), in one place so every
## window wears it: the master window, and since feature 027 Map Forge's.

const BG := Color("1e1f22")
const PANEL := Color("2a2c30")
const PANEL_HI := Color("34363b")
const BORDER := Color("3f4147")
const TEXT := Color("d7d9dd")
const TEXT_DIM := Color("9a9da3")
const ACCENT := Color("4a90d9")
const BASE_FONT_SIZE := 13
const COMPACT_SEP := 4

static func flat(bg: Color, border_col := BORDER, border := 1, radius := 3) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border_col
	sb.set_border_width_all(border)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	return sb

## The theme itself. Variations: ToolButton (quiet until armed), Segment (a
## sunken strip grouping tools), PrimaryButton / PrimaryMenuButton (the one
## filled action of a window), DimLabel.
static func build() -> Theme:
	var t := Theme.new()
	t.default_font_size = BASE_FONT_SIZE

	# Buttons (and button-like controls) share one dark look with an accent when active.
	for cls in ["Button", "OptionButton", "MenuButton", "CheckButton"]:
		t.set_stylebox("normal", cls, flat(PANEL))
		t.set_stylebox("hover", cls, flat(PANEL_HI))
		t.set_stylebox("pressed", cls, flat(ACCENT, ACCENT))
		t.set_stylebox("focus", cls, flat(PANEL, ACCENT))
		t.set_color("font_color", cls, TEXT)
		t.set_color("font_hover_color", cls, Color.WHITE)
		t.set_color("font_pressed_color", cls, Color.WHITE)

	# Text inputs.
	for cls in ["LineEdit", "SpinBox"]:
		t.set_color("font_color", cls, TEXT)
	t.set_stylebox("normal", "LineEdit", flat(BG))
	t.set_stylebox("focus", "LineEdit", flat(BG, ACCENT))

	# Panels / containers.
	t.set_stylebox("panel", "PanelContainer", flat(PANEL, BORDER, 1, 4))
	t.set_stylebox("panel", "Panel", flat(PANEL, BORDER, 0, 0))

	# Tabs: dark bar, accent on the selected tab.
	t.set_stylebox("panel", "TabContainer", flat(PANEL, BORDER, 1, 4))
	t.set_stylebox("tab_selected", "TabContainer", flat(ACCENT, ACCENT))
	t.set_stylebox("tab_unselected", "TabContainer", flat(PANEL_HI))
	t.set_stylebox("tab_hovered", "TabContainer", flat(PANEL_HI, ACCENT))
	t.set_color("font_selected_color", "TabContainer", Color.WHITE)
	t.set_color("font_unselected_color", "TabContainer", TEXT_DIM)

	# Lists.
	t.set_stylebox("panel", "ItemList", flat(BG))
	t.set_stylebox("selected", "ItemList", flat(ACCENT, ACCENT))
	t.set_stylebox("selected_focus", "ItemList", flat(ACCENT, ACCENT))
	t.set_color("font_color", "ItemList", TEXT)
	t.set_color("font_selected_color", "ItemList", Color.WHITE)

	# Popups / dialogs.
	t.set_stylebox("panel", "PopupMenu", flat(PANEL, BORDER, 1, 4))
	t.set_color("font_color", "PopupMenu", TEXT)
	t.set_stylebox("panel", "AcceptDialog", flat(PANEL, BORDER, 1, 4))

	# Labels.
	t.set_color("font_color", "Label", TEXT)
	t.set_type_variation("DimLabel", "Label")
	t.set_color("font_color", "DimLabel", TEXT_DIM)

	# Toolbar (feature 022). Tools are quiet until armed: transparent at rest, a
	# hover wash, the accent when active - which is what tells a mode you are IN
	# apart from an action you DO. Segments group them on a sunken strip. The one
	# primary action of the window is the only thing that is filled at rest.
	t.set_type_variation("ToolButton", "Button")
	var quiet := flat(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 5)
	t.set_stylebox("normal", "ToolButton", quiet)
	t.set_stylebox("hover", "ToolButton", flat(PANEL_HI, PANEL_HI, 0, 5))
	t.set_stylebox("pressed", "ToolButton", flat(ACCENT, ACCENT, 0, 5))
	t.set_stylebox("hover_pressed", "ToolButton", flat(ACCENT.lightened(0.1), ACCENT, 0, 5))
	t.set_stylebox("focus", "ToolButton", StyleBoxEmpty.new())
	t.set_color("font_color", "ToolButton", TEXT_DIM)
	t.set_color("icon_normal_color", "ToolButton", TEXT_DIM)
	t.set_color("icon_hover_color", "ToolButton", Color.WHITE)
	t.set_color("icon_pressed_color", "ToolButton", Color.WHITE)
	t.set_color("icon_hover_pressed_color", "ToolButton", Color.WHITE)
	t.set_constant("icon_max_width", "ToolButton", 20)
	t.set_type_variation("Segment", "PanelContainer")
	var segment := flat(BG, BORDER, 1, 7)
	segment.set_content_margin_all(2)
	t.set_stylebox("panel", "Segment", segment)
	t.set_type_variation("PrimaryButton", "Button")
	t.set_stylebox("normal", "PrimaryButton", flat(ACCENT, ACCENT, 1, 5))
	t.set_stylebox("hover", "PrimaryButton", flat(ACCENT.lightened(0.12), ACCENT, 1, 5))
	t.set_stylebox("pressed", "PrimaryButton", flat(ACCENT.darkened(0.12), ACCENT, 1, 5))
	t.set_color("font_color", "PrimaryButton", Color.WHITE)
	t.set_color("icon_normal_color", "PrimaryButton", Color.WHITE)
	t.set_constant("icon_max_width", "PrimaryButton", 16)
	# A MenuButton does not inherit a Button variation's styles, so the drop-down
	# half of a split button gets the same look under its own name.
	t.set_type_variation("PrimaryMenuButton", "MenuButton")
	for state in ["normal", "hover", "pressed", "disabled"]:
		t.set_stylebox(state, "PrimaryMenuButton", t.get_stylebox(state if state != "disabled" else "normal", "PrimaryButton"))
	t.set_color("icon_normal_color", "PrimaryMenuButton", Color.WHITE)
	t.set_color("icon_hover_color", "PrimaryMenuButton", Color.WHITE)
	t.set_color("icon_pressed_color", "PrimaryMenuButton", Color.WHITE)
	t.set_constant("icon_max_width", "PrimaryMenuButton", 16)

	# Compact spacing.
	t.set_constant("separation", "BoxContainer", COMPACT_SEP)
	t.set_constant("separation", "HBoxContainer", COMPACT_SEP)
	t.set_constant("separation", "VBoxContainer", COMPACT_SEP)

	return t

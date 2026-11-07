class_name FogToolModel
## Fog editing as a TOOL and a MODE (feature 022).
##
## The old toolbar had four buttons - Paint, Erase, Area Paint, Area Erase -
## that were really two tools (a brush, a rectangle) times two modes (cover,
## reveal). Splitting them is what lets the toolbar show two choices instead of
## four buttons, and what lets Alt flip the mode for one stroke, the way drawing
## programs do. MapView still speaks in its four FogTool actions; this is the
## translation, kept apart so it can be tested without a window.

enum Tool { NONE, BRUSH, AREA }
enum Mode { COVER, REVEAL }

## The single-key shortcuts of the old toolbar, each now a tool plus a mode, so
## muscle memory carries over: P and E paint and erase with the brush, A and R
## with the rectangle.
const SHORTCUTS := {
	KEY_P: [Tool.BRUSH, Mode.COVER],
	KEY_E: [Tool.BRUSH, Mode.REVEAL],
	KEY_A: [Tool.AREA, Mode.COVER],
	KEY_R: [Tool.AREA, Mode.REVEAL],
}

## The MapView action for a tool in a mode; `invert` flips the mode (Alt held).
static func resolve(tool: Tool, mode: Mode, invert := false) -> MapView.FogTool:
	if tool == Tool.NONE:
		return MapView.FogTool.NONE
	var cover := (mode == Mode.COVER) != invert
	if tool == Tool.BRUSH:
		return MapView.FogTool.PAINT_SINGLE if cover else MapView.FogTool.ERASE_SINGLE
	return MapView.FogTool.PAINT_AREA if cover else MapView.FogTool.ERASE_AREA

## The same action with cover and reveal swapped.
static func inverted(action: MapView.FogTool) -> MapView.FogTool:
	match action:
		MapView.FogTool.PAINT_SINGLE: return MapView.FogTool.ERASE_SINGLE
		MapView.FogTool.ERASE_SINGLE: return MapView.FogTool.PAINT_SINGLE
		MapView.FogTool.PAINT_AREA: return MapView.FogTool.ERASE_AREA
		MapView.FogTool.ERASE_AREA: return MapView.FogTool.PAINT_AREA
	return MapView.FogTool.NONE

## [tool, mode] for a shortcut key, or [] when the key is not one.
static func shortcut(keycode: Key) -> Array:
	return SHORTCUTS.get(keycode, [])

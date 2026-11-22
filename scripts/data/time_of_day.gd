class_name TimeOfDay
## The time of day of a map (feature 031): how dark the picture is, what colour
## the light has, and how much the fires on it matter.
##
## The sun never moves - shadows drawn into a map stay where they are. The time
## of day only tints the picture, as the light of the hour would, and decides
## how strongly fires light their surroundings.
##
## All methods are static.

const NAMES := ["day", "dawn", "dusk", "night"]

## How much of the darkness the master's own editing view shows: enough to
## see that it is night, not so much that the master cannot work.
const MASTER_STRENGTH := 0.55

## Multiplied into the picture: white leaves it as it is.
const _AMBIENT := {
	"day": Color(1.0, 1.0, 1.0),
	"dawn": Color(0.9, 0.78, 0.8),
	"dusk": Color(0.96, 0.7, 0.5),
	"night": Color(0.2, 0.25, 0.42),
}

## How strongly a fire lights its surroundings.
const _FIRE_GAIN := {
	"day": 0.12,
	"dawn": 0.55,
	"dusk": 0.65,
	"night": 1.0,
}

static func is_valid(name: String) -> bool:
	return NAMES.has(name)

## The translated name: "Night".
static func label(name: String) -> String:
	match name:
		"dawn": return TranslationServer.translate("Dawn")
		"dusk": return TranslationServer.translate("Dusk")
		"night": return TranslationServer.translate("Night")
	return TranslationServer.translate("Day")

## The colour the picture is multiplied by at this hour; `strength` 0..1 fades
## it towards plain daylight.
static func ambient(name: String, strength := 1.0) -> Color:
	var full: Color = _AMBIENT.get(name, Color.WHITE)
	return Color.WHITE.lerp(full, clampf(strength, 0.0, 1.0))

static func fire_gain(name: String) -> float:
	return float(_FIRE_GAIN.get(name, _FIRE_GAIN["day"]))

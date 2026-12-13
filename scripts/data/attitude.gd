class_name Attitude
## How a token on a map stands towards the party (feature 033). A non-player
## character is simply a token that is not hostile: the merchant who betrays
## them or the guard who surrenders changes attitude with a click and keeps
## everything else - place, icon, size.

const NAMES := ["hostile", "neutral", "ally"]

static func is_valid(attitude: String) -> bool:
	return NAMES.has(attitude)

## The attitude after this one, for a button that cycles through them.
static func next(attitude: String) -> String:
	var i := NAMES.find(attitude)
	return NAMES[(i + 1) % NAMES.size()]

static func label(attitude: String) -> String:
	match attitude:
		"neutral":
			return TranslationServer.translate("Neutral")
		"ally":
			return TranslationServer.translate("Ally")
	return TranslationServer.translate("Hostile")

## The token's edge: red, gold or blue, readable on any map.
static func edge_color(attitude: String) -> Color:
	match attitude:
		"neutral":
			return Color(0.96, 0.78, 0.22)
		"ally":
			return Color(0.3, 0.68, 1.0)
	return Color(0.9, 0.16, 0.12)

## Only hostile tokens keep sharp corners, so the difference survives for
## whoever cannot tell the edge colours apart.
static func rounded(attitude: String) -> bool:
	return attitude != "hostile"

## The players are told the name of whoever is not an enemy.
static func name_known(attitude: String) -> bool:
	return attitude != "hostile"

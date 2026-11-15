class_name DiceRoll
extends RefCounted
## One roll of the dice (feature 024): what was asked for - "2d6 + 1d8 + 3" -
## and, once the dice lie still, what they showed.
##
## A d100 is thrown as two physical dice, a tens die (00-90) and a d10, and
## reads as their sum, 00 and 0 making 100. A d10 on its own reads its 0 as 10.

## Kinds the master can ask for, in the order the expression lists them.
const KINDS: Array[String] = ["d4", "d6", "d8", "d10", "d12", "d20", "d100"]
## More dice than this would bury the table, and stop being readable.
const MAX_DICE := 30

## kind -> how many of it.
var counts := {}
var modifier := 0
var secret := false
## What each physical die showed, in physical_dice() order: the face values
## DiceShapes reads (d10 faces 0-9). Empty until the dice settle.
var faces := PackedInt32Array()

## {"roll": DiceRoll or null, "error": String}. Accepts "2d6+3", "d20",
## "1d100 + 1d4 - 1", "d%"; case and spaces do not matter.
static func parse(text: String) -> Dictionary:
	var clean := text.to_lower().replace(" ", "").replace("d%", "d100")
	if clean.is_empty():
		return _failure(TranslationServer.translate("Write which dice to roll, e.g. 2d6+3."))
	if not clean.begins_with("+") and not clean.begins_with("-"):
		clean = "+" + clean
	var term := RegEx.create_from_string("([+-])(\\d*)(?:d(\\d+))?")
	var roll := DiceRoll.new()
	var pos := 0
	var total_dice := 0
	while pos < clean.length():
		var m := term.search(clean, pos)
		if m == null or m.get_start() != pos or m.get_end() == pos + 1:
			return _failure(TranslationServer.translate("Could not read '%s'.") % text.strip_edges())
		var sign := 1 if m.get_string(1) == "+" else -1
		if m.get_string(3) != "":
			var kind := "d" + m.get_string(3)
			if not KINDS.has(kind):
				return _failure(TranslationServer.translate("There is no %s: the dice are %s.") % [kind, ", ".join(KINDS)])
			if sign < 0:
				return _failure(TranslationServer.translate("Dice can only be added, not subtracted."))
			var count := int(m.get_string(2)) if m.get_string(2) != "" else 1
			roll.counts[kind] = int(roll.counts.get(kind, 0)) + count
			total_dice += count
		else:
			roll.modifier += sign * int(m.get_string(2))
		pos = m.get_end()
	if total_dice == 0:
		return _failure(TranslationServer.translate("Write which dice to roll, e.g. 2d6+3."))
	if total_dice > MAX_DICE:
		return _failure(TranslationServer.translate("At most %d dice at a time.") % MAX_DICE)
	return {"roll": roll, "error": ""}

static func _failure(message: String) -> Dictionary:
	return {"roll": null, "error": message}

## `text` with one more die of `kind`, written the canonical way. Text that does
## not parse is replaced: the button means "this die", not "fix my typing".
static func with_die(text: String, kind: String) -> String:
	var parsed := parse(text)
	var roll: DiceRoll = parsed["roll"] if parsed["roll"] != null else DiceRoll.new()
	roll.counts[kind] = int(roll.counts.get(kind, 0)) + 1
	return roll.expression()

## "2d6 + 1d8 + 3".
func expression() -> String:
	var parts := PackedStringArray()
	for kind in KINDS:
		if int(counts.get(kind, 0)) > 0:
			parts.append("%d%s" % [counts[kind], kind])
	var text := " + ".join(parts)
	if modifier > 0:
		text += " + %d" % modifier
	elif modifier < 0:
		text += " - %d" % -modifier
	return text

## The dice to throw, by DiceShapes kind: a d100 is a tens die and a d10.
func physical_dice() -> PackedStringArray:
	var out := PackedStringArray()
	for kind in KINDS:
		for i in int(counts.get(kind, 0)):
			if kind == "d100":
				out.append("d100")
				out.append("d10")
			else:
				out.append(kind)
	return out

## Each asked-for die's result, in expression order. Empty before the dice settle.
func results() -> PackedInt32Array:
	var out := PackedInt32Array()
	if faces.size() != physical_dice().size():
		return out
	var i := 0
	for kind in KINDS:
		for n in int(counts.get(kind, 0)):
			match kind:
				"d100":
					var value := faces[i] * 10 + faces[i + 1]
					out.append(100 if value == 0 else value)
					i += 2
				"d10":
					out.append(10 if faces[i] == 0 else faces[i])
					i += 1
				_:
					out.append(faces[i])
					i += 1
	return out

func is_done() -> bool:
	return not results().is_empty()

func total() -> int:
	var sum := modifier
	for value in results():
		sum += value
	return sum

## "2d6 + 3 = 11  (4, 4)".
func summary() -> String:
	var values := PackedStringArray()
	for value in results():
		values.append(str(value))
	return "%s = %d  (%s)" % [expression(), total(), ", ".join(values)]

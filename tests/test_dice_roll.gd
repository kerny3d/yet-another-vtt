extends VttTestCase
## Reading what the master asks to roll, and adding up what the dice showed
## (feature 024).

func _roll(text: String) -> DiceRoll:
	return DiceRoll.parse(text)["roll"]

func test_expressions_are_read() -> void:
	var roll := _roll("2d6 + 1D8+3")
	check(roll != null, "2d6 + 1D8+3 si legge")
	if roll == null:
		return
	check_eq(roll.counts, {"d6": 2, "d8": 1}, "i dadi")
	check_eq(roll.modifier, 3, "il modificatore")
	check_eq(roll.expression(), "2d6 + 1d8 + 3", "riscritta in forma canonica")
	check_eq(_roll("d20").expression(), "1d20", "d20 vale 1d20")
	check_eq(_roll("d%").expression(), "1d100", "d% e' il d100")
	check_eq(_roll("1d4-1").modifier, -1, "modificatore negativo")
	check_eq(_roll("d6+d6").counts, {"d6": 2}, "dadi uguali si sommano")

func test_bad_expressions_are_refused_with_a_reason() -> void:
	for text in ["", "abc", "2d7", "-1d6", "3", "40d6", "2d6+"]:
		var parsed := DiceRoll.parse(text)
		check(parsed["roll"] == null, "'%s' non e' un tiro" % text)
		check(str(parsed["error"]) != "", "'%s' dice perche'" % text)

func test_a_die_button_adds_to_the_expression() -> void:
	check_eq(DiceRoll.with_die("", "d6"), "1d6", "dal vuoto")
	check_eq(DiceRoll.with_die("1d6 + 2", "d6"), "2d6 + 2", "aggiunge e tiene il modificatore")
	check_eq(DiceRoll.with_die("2d6", "d20"), "2d6 + 1d20", "un altro tipo")
	check_eq(DiceRoll.with_die("boh", "d8"), "1d8", "testo illeggibile: si riparte")

func test_a_d100_is_thrown_as_tens_and_units() -> void:
	var roll := _roll("1d100 + 1d10 + 1d6")
	check_eq(roll.physical_dice(), PackedStringArray(["d6", "d10", "d100", "d10"]), "d100 = decine + unita'")
	roll.faces = PackedInt32Array([4, 0, 7, 3])
	check_eq(roll.results(), PackedInt32Array([4, 10, 73]), "lo 0 del d10 vale 10; 70 + 3")
	roll.faces = PackedInt32Array([4, 5, 0, 0])
	check_eq(roll.results()[2], 100, "00 e 0 fanno 100")

func test_totals_and_summary() -> void:
	var roll := _roll("2d6+3")
	check_eq(roll.is_done(), false, "prima che i dadi si fermino")
	roll.faces = PackedInt32Array([4, 6])
	check_eq(roll.total(), 13, "4 + 6 + 3")
	check_eq(roll.summary(), "2d6 + 3 = 13  (4, 6)", "per lo storico")
	roll.faces = PackedInt32Array([1])
	check_eq(roll.is_done(), false, "risultati incompleti non contano")

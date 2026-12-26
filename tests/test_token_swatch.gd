extends VttTestCase
## The miniature of a PC or an NPC in the lists (feature 039).

## What is drawn must stay loaded: with no token on the map to hold the same
## icon, it was freed after drawing and showed as a plain square.
func test_the_icon_stays_loaded_while_it_is_shown() -> void:
	var swatch := TokenSwatch.new()
	swatch.icon_id = "sage"
	host.add_child(swatch)
	await frame()
	await frame()
	check(ResourceLoader.has_cached(TokenLibrary.DIR + "sage.png"), "l'icona resta in memoria")
	swatch.icon_id = "jester"
	await frame()
	check(ResourceLoader.has_cached(TokenLibrary.DIR + "jester.png"), "anche dopo averla cambiata")
	swatch.free()
	check(not ResourceLoader.has_cached(TokenLibrary.DIR + "jester.png"), "e nessun altro la teneva")

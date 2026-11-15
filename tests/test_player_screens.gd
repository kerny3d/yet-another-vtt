extends VttTestCase
## Choosing the screen the player window goes full screen on (feature 022).

func test_start_up_uses_a_screen_the_master_is_not_on() -> void:
	check_eq(PlayerScreens.default_screen(2, 0), 1, "master sul primo: giocatori sul secondo")
	check_eq(PlayerScreens.default_screen(2, 1), 0, "master sul secondo: giocatori sul primo")
	check_eq(PlayerScreens.default_screen(3, 0), 1, "il primo schermo libero")
	check_eq(PlayerScreens.default_screen(1, 0), -1, "uno schermo solo: resta in finestra")

func test_screens_are_labelled_as_windows_numbers_them() -> void:
	# In the source language: the runner sets it (see test_translations.gd).
	check_eq(PlayerScreens.label(0, Vector2i(1920, 1080), true), "Screen 1  (1920×1080)  - master", "schermo del master")
	check_eq(PlayerScreens.label(1, Vector2i(1280, 800), false), "Screen 2  (1280×800)", "proiettore")

func test_screen_labels_follow_the_interface_language() -> void:
	var before := TranslationServer.get_locale()
	TranslationServer.set_locale("it")
	check_eq(PlayerScreens.label(1, Vector2i(1280, 800), false), "Schermo 2  (1280×800)", "in italiano")
	TranslationServer.set_locale(before)

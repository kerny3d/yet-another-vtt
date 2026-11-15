class_name PlayerScreens
## Which screen the player window goes full screen on (feature 022).
##
## The window used to go full screen on screen 1 at start-up and nowhere else:
## a projector that Windows numbered 0, or that was plugged in later, could not
## be reached, and closing the window left it windowed for good. The master now
## picks the screen from the "Giocatori" menu; this is the part of that choice
## that does not need real monitors.

## The screen to use at start-up: the first one the master's window is not on,
## or -1 when there is only one screen and the window should stay windowed.
static func default_screen(screen_count: int, master_screen: int) -> int:
	for i in screen_count:
		if i != master_screen:
			return i
	return -1

## A menu label for a screen, numbered from 1 as Windows numbers them.
static func label(index: int, size: Vector2i, is_master: bool) -> String:
	var text := TranslationServer.translate("Screen %d  (%d×%d)") % [index + 1, size.x, size.y]
	return text + "  - master" if is_master else text

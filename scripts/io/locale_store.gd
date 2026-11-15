class_name LocaleStore
## The interface language (feature 023).
##
## Texts are written in English in scenes and code and translated in
## res://locale/<locale>.po, which project.godot loads. English is therefore
## always available - it is the text itself - and every other language exists
## once its .po file is listed in project.godot and named in LANGUAGES below.
##
## The choice is per machine, like the calibration and the window layout: it
## belongs to whoever sits at this computer, not to a project.
##
## All methods are static.

const CONFIG_PATH := "user://preferences.cfg"
const SECTION := "interface"
const KEY := "locale"

## The language the app starts in until someone picks another.
const DEFAULT_LOCALE := "it"
## The language the texts are written in.
const SOURCE_LOCALE := "en"

## Every language the app can speak, by locale, named in that language: whoever
## picked the wrong one still has to find their own in the list.
const LANGUAGES := {
	"it": "Italiano",
	"en": "English",
}

## Locales that can be chosen: the source language, and every language in
## LANGUAGES whose translation is loaded.
static func available() -> PackedStringArray:
	var out := PackedStringArray()
	for locale in LANGUAGES:
		if supported(locale):
			out.append(locale)
	return out

static func supported(locale: String) -> bool:
	if not LANGUAGES.has(locale):
		return false
	return locale == SOURCE_LOCALE or TranslationServer.get_loaded_locales().has(locale)

static func language_name(locale: String) -> String:
	return str(LANGUAGES.get(locale, locale))

## The saved choice, or the default when there is none or it is not available.
static func saved() -> String:
	var config := ConfigFile.new()
	if config.load(CONFIG_PATH) == OK:
		var locale := str(config.get_value(SECTION, KEY, DEFAULT_LOCALE))
		if supported(locale):
			return locale
	return DEFAULT_LOCALE

static func save(locale: String) -> void:
	var config := ConfigFile.new()
	var err := config.load(CONFIG_PATH)
	if err != OK and err != ERR_FILE_NOT_FOUND:
		push_warning("LocaleStore: could not read '%s' before save: %s" % [CONFIG_PATH, error_string(err)])
	config.set_value(SECTION, KEY, locale)
	var save_err := config.save(CONFIG_PATH)
	if save_err != OK:
		push_error("LocaleStore: could not write '%s': %s" % [CONFIG_PATH, error_string(save_err)])

## Switch the interface to `locale` and remember it. Texts set in scenes follow
## at once; texts built in code are rebuilt by whoever listens for
## NOTIFICATION_TRANSLATION_CHANGED.
static func choose(locale: String) -> void:
	if not supported(locale):
		return
	save(locale)
	TranslationServer.set_locale(locale)

static func apply_saved() -> void:
	TranslationServer.set_locale(saved())

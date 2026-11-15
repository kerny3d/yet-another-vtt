extends VttTestCase
## Every text the interface shows is translated (feature 023).
##
## The texts are written in English in scenes and code - the source language,
## and the fallback when a translation lacks a line - and translated in
## locale/<language>.po. Italian is the language the app starts in. Adding a
## language is a new .po file plus one entry in LocaleStore.LANGUAGES.
##
## These tests catch the two ways the interface drifts back into a mix of
## languages: a text that never reaches tr(), and a text that reaches it with no
## Italian line to find.

const ITALIAN_PO := "res://locale/it.po"
const SOURCE_DIRS: Array[String] = ["res://scenes", "res://scripts"]

## Properties a scene uses for text a person reads.
const SCENE_TEXT := "^(text|title|tooltip_text|placeholder_text|dialog_text|ok_button_text|cancel_button_text|item_\\d+/text) = \"((?:[^\"\\\\]|\\\\.)*)\"$"
## A literal handed to tr() or to TranslationServer.translate().
const CODE_TEXT := "(?:\\btr|TranslationServer\\.translate)\\(\\s*\"((?:[^\"\\\\]|\\\\.)*)\""
## Lines where code hands a text to the interface.
const UI_SINK := "\\.(text|tooltip_text|title|dialog_text|placeholder_text|ok_button_text)\\s*=|add_(icon_|radio_check_|check_)?item\\(|set_(menu|tab)_title\\(|_show_(message|error)\\(|_icon_(slot_)?button\\(|_failure\\("
const LITERAL := "\"((?:[^\"\\\\]|\\\\.)*)\""

func _files(dir: String, ext: String, out: Array[String]) -> Array[String]:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(ext):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_files(dir.path_join(d), ext, out)
	return out

func _source_files(ext: String) -> Array[String]:
	var out: Array[String] = []
	for dir in SOURCE_DIRS:
		_files(dir, ext, out)
	return out

static func _has_words(text: String) -> bool:
	return RegEx.create_from_string("[A-Za-z]{2,}").search(text) != null

## Every text the interface can show, mapped to where it was found.
func _shown_texts() -> Dictionary:
	var texts := {}
	var scene_re := RegEx.create_from_string(SCENE_TEXT)
	for path in _source_files(".tscn"):
		for line in FileAccess.get_file_as_string(path).split("\n"):
			var m := scene_re.search(line)
			if m != null and _has_words(m.get_string(2)):
				texts[m.get_string(2).c_unescape()] = path.get_file()
	var code_re := RegEx.create_from_string(CODE_TEXT)
	for path in _source_files(".gd"):
		for m in code_re.search_all(FileAccess.get_file_as_string(path)):
			texts[m.get_string(1).c_unescape()] = path.get_file()
	# Names kept in tables rather than in tr() calls.
	for id in TokenLibrary.entries():
		texts[str(TokenLibrary.entries()[id]["label"])] = "token_library.gd"
	for table in [ForgePalette.regions(), ForgePalette.paths()]:
		for key in table:
			texts[str(table[key]["label"])] = "forge_palette.gd"
	return texts

func _italian() -> Translation:
	return load(ITALIAN_PO) as Translation

func test_every_shown_text_has_an_italian_translation() -> void:
	var italian := _italian()
	check(italian != null, "manca %s" % ITALIAN_PO)
	if italian == null:
		return
	var texts := _shown_texts()
	check(texts.size() > 100, "trovati solo %d testi: l'estrazione non funziona" % texts.size())
	for text in texts:
		check(str(italian.get_message(text)) != "", "senza traduzione (%s): %s" % [texts[text], text.c_escape()])

func test_texts_set_in_code_go_through_tr() -> void:
	var sink := RegEx.create_from_string(UI_SINK)
	var literal := RegEx.create_from_string(LITERAL)
	for path in _source_files(".gd"):
		var lines := FileAccess.get_file_as_string(path).split("\n")
		for n in lines.size():
			var line := lines[n]
			if line.strip_edges().begins_with("#") or sink.search(line) == null:
				continue
			for m in literal.search_all(line):
				if not _has_words(m.get_string(1)):
					continue
				var before := line.substr(0, m.get_start()).strip_edges(false, true)
				check(before.ends_with("tr(") or before.ends_with("translate("),
					"%s:%d testo senza tr(): %s" % [path.get_file(), n + 1, m.get_string()])

func test_no_translation_is_left_over() -> void:
	var italian := _italian()
	if italian == null:
		return
	var texts := _shown_texts()
	for id in italian.get_message_list():
		check(texts.has(id), "traduzione di un testo che non esiste piu': %s" % str(id).c_escape())

func test_translations_keep_their_placeholders() -> void:
	var italian := _italian()
	if italian == null:
		return
	var placeholder := RegEx.create_from_string("%[-+ 0-9.]*[sdfxXc%]")
	for id in italian.get_message_list():
		var source := (placeholder.search_all(id) as Array).map(func(m: RegExMatch) -> String: return m.get_string())
		var target := (placeholder.search_all(str(italian.get_message(id))) as Array).map(func(m: RegExMatch) -> String: return m.get_string())
		check_eq(target, source, "segnaposto diversi in: %s" % str(id).c_escape())

func test_italian_is_the_default_language() -> void:
	check_eq(LocaleStore.DEFAULT_LOCALE, "it", "si parte in italiano")
	check(LocaleStore.available().has("it"), "l'italiano e' tra le lingue")
	check(LocaleStore.available().has("en"), "l'inglese, la lingua dei testi originali, e' sempre disponibile")
	check_eq(LocaleStore.supported("xx"), false, "una lingua senza traduzione non si sceglie")

func test_switching_language_translates_the_interface() -> void:
	var before := TranslationServer.get_locale()
	TranslationServer.set_locale("it")
	check_eq(str(TranslationServer.translate("Maps")), "Mappe", "in italiano")
	check_eq(TokenLibrary.label("wizard"), "Mago", "anche i nomi delle icone")
	TranslationServer.set_locale("en")
	check_eq(str(TranslationServer.translate("Maps")), "Maps", "in inglese il testo originale")
	TranslationServer.set_locale(before)

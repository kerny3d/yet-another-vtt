class_name TokenLibrary
## The built-in token icon set for players and enemies (feature 021).
##
## Icons are referenced by ID, never by path. A project records "goblin", not a
## file sitting somewhere on this machine: it opens the same on any other
## computer, costs nothing in the archive, and swapping the artwork later means
## dropping different files into assets/tokens/. A picture the master supplies
## themselves stays a path that gets packed into the project, which is the other
## half of the rule - from the library it is an id, brought by you it is a file.
##
## The art is game-icons.net, CC BY 3.0. They are white silhouettes on
## transparent, which is the reason they work here: a silhouette takes the
## colour already assigned to that player or enemy instead of fighting it, and
## greys out cleanly when its owner is dead. credits() feeds the attribution
## dialog, which the licence obliges us to show.

const DIR := "res://assets/tokens/"

## id -> {label: String, kind: "player"|"enemy"|"npc", author: String}
static func entries() -> Dictionary:
	return {
		"fighter": {"label": "Fighter", "kind": "player", "author": "Cathelineau"},
		"wizard": {"label": "Wizard", "kind": "player", "author": "Lorc"},
		"archer": {"label": "Archer", "kind": "player", "author": "Delapouite"},
		"rogue": {"label": "Rogue", "kind": "player", "author": "Lorc"},
		"cleric": {"label": "Cleric", "kind": "player", "author": "Delapouite"},
		"barbarian": {"label": "Barbarian", "kind": "player", "author": "Delapouite"},
		"bard": {"label": "Bard", "kind": "player", "author": "Lorc"},
		"druid": {"label": "Druid", "kind": "player", "author": "Delapouite"},
		"paladin": {"label": "Paladin", "kind": "player", "author": "Delapouite"},
		"adventurer": {"label": "Adventurer", "kind": "player", "author": "Delapouite"},
		"goblin": {"label": "Goblin", "kind": "enemy", "author": "Delapouite"},
		"orc": {"label": "Orc", "kind": "enemy", "author": "Delapouite"},
		"ogre": {"label": "Ogre", "kind": "enemy", "author": "Delapouite"},
		"troll": {"label": "Troll", "kind": "enemy", "author": "Skoll"},
		"skeleton": {"label": "Skeleton", "kind": "enemy", "author": "Lorc"},
		"zombie": {"label": "Zombie", "kind": "enemy", "author": "Delapouite"},
		"mummy": {"label": "Mummy", "kind": "enemy", "author": "Delapouite"},
		"ghost": {"label": "Ghost", "kind": "enemy", "author": "Lorc"},
		"demon": {"label": "Demon", "kind": "enemy", "author": "Lorc"},
		"dragon": {"label": "Dragon", "kind": "enemy", "author": "Delapouite"},
		"spider": {"label": "Spider", "kind": "enemy", "author": "Carl Olsen"},
		"wolf": {"label": "Wolf", "kind": "enemy", "author": "Lorc"},
		"werewolf": {"label": "Werewolf", "kind": "enemy", "author": "Lorc"},
		"bat": {"label": "Bat", "kind": "enemy", "author": "Delapouite"},
		"snake": {"label": "Snake", "kind": "enemy", "author": "Delapouite"},
		"slime": {"label": "Slime", "kind": "enemy", "author": "Delapouite"},
		"golem": {"label": "Golem", "kind": "enemy", "author": "Delapouite"},
		"minotaur": {"label": "Minotaur", "kind": "enemy", "author": "Lorc"},
		"lizardman": {"label": "Lizardman", "kind": "enemy", "author": "Lorc"},
		"giant": {"label": "Giant", "kind": "enemy", "author": "Delapouite"},
		"bandit": {"label": "Bandit", "kind": "enemy", "author": "Delapouite"},
		"cultist": {"label": "Cultist", "kind": "enemy", "author": "Lorc"},
		"harpy": {"label": "Harpy", "kind": "enemy", "author": "Lorc"},
		"centaur": {"label": "Centaur", "kind": "enemy", "author": "Delapouite"},
		"merchant": {"label": "Merchant", "kind": "npc", "author": "Delapouite"},
		"guard": {"label": "Guard", "kind": "npc", "author": "Delapouite"},
		"knight": {"label": "Knight", "kind": "npc", "author": "Lorc"},
		"noble": {"label": "Noble", "kind": "npc", "author": "Lorc"},
		"farmer": {"label": "Farmer", "kind": "npc", "author": "Delapouite"},
		"priest": {"label": "Priest", "kind": "npc", "author": "Lorc"},
		"innkeeper": {"label": "Innkeeper", "kind": "npc", "author": "Lorc"},
		"blacksmith": {"label": "Blacksmith", "kind": "npc", "author": "Delapouite"},
		"cook": {"label": "Cook", "kind": "npc", "author": "Delapouite"},
		"scribe": {"label": "Scribe", "kind": "npc", "author": "Lorc"},
		"monk": {"label": "Monk", "kind": "npc", "author": "Delapouite"},
		"elf": {"label": "Elf", "kind": "npc", "author": "Delapouite"},
		"dwarf": {"label": "Dwarf", "kind": "npc", "author": "Delapouite"},
		"sailor": {"label": "Sailor", "kind": "npc", "author": "Delapouite"},
		"jester": {"label": "Jester", "kind": "npc", "author": "Delapouite"},
		"prisoner": {"label": "Prisoner", "kind": "npc", "author": "Delapouite"},
		"sage": {"label": "Sage", "kind": "npc", "author": "Delapouite"},
		"woman": {"label": "Woman", "kind": "npc", "author": "Delapouite"},
		"hooded": {"label": "Hooded figure", "kind": "npc", "author": "Lorc"},
		"traveler": {"label": "Traveller", "kind": "npc", "author": "Lorc"},
	}

static func has(id: String) -> bool:
	return id != "" and entries().has(id)

static func label(id: String) -> String:
	var entry: Dictionary = entries().get(id, {})
	return TranslationServer.translate(str(entry.get("label", id)))

## The icon, or null when the id is unknown or its file is missing - a project
## naming an icon this build does not ship still opens, just without it.
static func texture(id: String) -> Texture2D:
	if not has(id):
		return null
	var path := DIR + id + ".png"
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D

## Ids in display order, optionally only those meant for one kind of token.
## The split is a suggestion, not a rule: nothing stops a player being a dragon.
static func ids(kind := "") -> PackedStringArray:
	var out := PackedStringArray()
	for id in entries():
		if kind == "" or str(entries()[id]["kind"]) == kind:
			out.append(id)
	return out

## The attribution the licence asks for, built from entries() so an icon added
## there is credited without anyone remembering to.
static func credits() -> String:
	var by_author := {}
	for id in entries():
		var author := str(entries()[id]["author"])
		if not by_author.has(author):
			by_author[author] = PackedStringArray()
		by_author[author].append(label(id))
	var authors := by_author.keys()
	authors.sort()
	var lines := PackedStringArray([
		TranslationServer.translate("The token icons come from game-icons.net and are distributed under the Creative Commons BY 3.0 licence."),
		""])
	for author in authors:
		var names: PackedStringArray = by_author[author]
		names.sort()
		lines.append("%s - %s" % [author, ", ".join(names)])
	lines.append("")
	lines.append(TranslationServer.translate("Full licence: %s") % "https://creativecommons.org/licenses/by/3.0/")
	lines.append(TranslationServer.translate("Collection: %s") % "https://game-icons.net")
	return "\n".join(lines)

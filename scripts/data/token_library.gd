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

## id -> {label: String, kind: "player"|"enemy", author: String}
static func entries() -> Dictionary:
	return {
		"fighter": {"label": "Guerriero", "kind": "player", "author": "Cathelineau"},
		"wizard": {"label": "Mago", "kind": "player", "author": "Lorc"},
		"archer": {"label": "Arciere", "kind": "player", "author": "Delapouite"},
		"rogue": {"label": "Ladro", "kind": "player", "author": "Lorc"},
		"cleric": {"label": "Chierico", "kind": "player", "author": "Delapouite"},
		"barbarian": {"label": "Barbaro", "kind": "player", "author": "Delapouite"},
		"bard": {"label": "Bardo", "kind": "player", "author": "Lorc"},
		"druid": {"label": "Druido", "kind": "player", "author": "Delapouite"},
		"paladin": {"label": "Paladino", "kind": "player", "author": "Delapouite"},
		"adventurer": {"label": "Avventuriero", "kind": "player", "author": "Delapouite"},
		"goblin": {"label": "Goblin", "kind": "enemy", "author": "Delapouite"},
		"orc": {"label": "Orco", "kind": "enemy", "author": "Delapouite"},
		"ogre": {"label": "Ogre", "kind": "enemy", "author": "Delapouite"},
		"troll": {"label": "Troll", "kind": "enemy", "author": "Skoll"},
		"skeleton": {"label": "Scheletro", "kind": "enemy", "author": "Lorc"},
		"zombie": {"label": "Zombie", "kind": "enemy", "author": "Delapouite"},
		"mummy": {"label": "Mummia", "kind": "enemy", "author": "Delapouite"},
		"ghost": {"label": "Fantasma", "kind": "enemy", "author": "Lorc"},
		"demon": {"label": "Demone", "kind": "enemy", "author": "Lorc"},
		"dragon": {"label": "Drago", "kind": "enemy", "author": "Delapouite"},
		"spider": {"label": "Ragno", "kind": "enemy", "author": "Carl Olsen"},
		"wolf": {"label": "Lupo", "kind": "enemy", "author": "Lorc"},
		"werewolf": {"label": "Licantropo", "kind": "enemy", "author": "Lorc"},
		"bat": {"label": "Pipistrello", "kind": "enemy", "author": "Delapouite"},
		"snake": {"label": "Serpente", "kind": "enemy", "author": "Delapouite"},
		"slime": {"label": "Melma", "kind": "enemy", "author": "Delapouite"},
		"golem": {"label": "Golem", "kind": "enemy", "author": "Delapouite"},
		"minotaur": {"label": "Minotauro", "kind": "enemy", "author": "Lorc"},
		"lizardman": {"label": "Uomo lucertola", "kind": "enemy", "author": "Lorc"},
		"giant": {"label": "Gigante", "kind": "enemy", "author": "Delapouite"},
		"bandit": {"label": "Bandito", "kind": "enemy", "author": "Delapouite"},
		"cultist": {"label": "Cultista", "kind": "enemy", "author": "Lorc"},
		"harpy": {"label": "Arpia", "kind": "enemy", "author": "Lorc"},
		"centaur": {"label": "Centauro", "kind": "enemy", "author": "Delapouite"},
	}

static func has(id: String) -> bool:
	return id != "" and entries().has(id)

static func label(id: String) -> String:
	var entry: Dictionary = entries().get(id, {})
	return str(entry.get("label", id))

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

static func credits() -> String:
	return """Le icone dei token provengono da game-icons.net e sono
distribuite con licenza Creative Commons BY 3.0.

Carl Olsen - Ragno
Cathelineau - Guerriero
Delapouite - Arciere, Avventuriero, Bandito, Barbaro, Centauro, Chierico, Drago, Druido, Gigante, Goblin, Golem, Melma, Mummia, Ogre, Orco, Paladino, Pipistrello, Serpente, Zombie
Lorc - Arpia, Bardo, Cultista, Demone, Fantasma, Ladro, Licantropo, Lupo, Mago, Minotauro, Scheletro, Uomo lucertola
Skoll - Troll

Licenza completa: https://creativecommons.org/licenses/by/3.0/
Raccolta: https://game-icons.net"""

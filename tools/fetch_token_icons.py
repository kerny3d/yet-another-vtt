# Fetch the built-in token icon set from game-icons.net's upstream repository.
#
# The icons ship as white silhouettes on a BLACK SQUARE: the first <path> in
# each file is that background. It is stripped here, because a silhouette on
# transparent is what lets a token take the colour of the player or enemy it
# belongs to instead of sitting in a black box.
#
# Rasterising to PNG is left to Godot (Image.load_svg_from_string), so this
# script only downloads and cleans; see the companion step in the feature notes.
#
# Licence: CC BY 3.0 - attribution lives in assets/tokens/CREDITS.md and in the
# app's own credits dialog. Adding an icon means adding a line to ICONS below
# and a matching entry to scripts/data/token_library.gd.
import os
import urllib.request

RAW = "https://raw.githubusercontent.com/game-icons/icons/master/"
OUT = "assets/tokens/_svg"
BACKGROUND = '<path d="M0 0h512v512H0z"/>'

# id, upstream path, label, kind
ICONS = [
    ("fighter", "cathelineau/swordman.svg", "Guerriero", "player"),
    ("wizard", "lorc/wizard-staff.svg", "Mago", "player"),
    ("archer", "delapouite/archer.svg", "Arciere", "player"),
    ("rogue", "lorc/cowled.svg", "Ladro", "player"),
    ("cleric", "delapouite/healing.svg", "Chierico", "player"),
    ("barbarian", "delapouite/barbarian.svg", "Barbaro", "player"),
    ("bard", "lorc/lyre.svg", "Bardo", "player"),
    ("druid", "delapouite/oak-leaf.svg", "Druido", "player"),
    ("paladin", "delapouite/black-knight-helm.svg", "Paladino", "player"),
    ("adventurer", "delapouite/person.svg", "Avventuriero", "player"),
    ("goblin", "delapouite/goblin-head.svg", "Goblin", "enemy"),
    ("orc", "delapouite/orc-head.svg", "Orco", "enemy"),
    ("ogre", "delapouite/ogre.svg", "Ogre", "enemy"),
    ("troll", "skoll/troll.svg", "Troll", "enemy"),
    ("skeleton", "lorc/skull-crossed-bones.svg", "Scheletro", "enemy"),
    ("zombie", "delapouite/shambling-zombie.svg", "Zombie", "enemy"),
    ("mummy", "delapouite/mummy-head.svg", "Mummia", "enemy"),
    ("ghost", "lorc/ghost.svg", "Fantasma", "enemy"),
    ("demon", "lorc/daemon-skull.svg", "Demone", "enemy"),
    ("dragon", "delapouite/spiked-dragon-head.svg", "Drago", "enemy"),
    ("spider", "carl-olsen/spider-alt.svg", "Ragno", "enemy"),
    ("wolf", "lorc/wolf-head.svg", "Lupo", "enemy"),
    ("werewolf", "lorc/werewolf.svg", "Licantropo", "enemy"),
    ("bat", "delapouite/bat.svg", "Pipistrello", "enemy"),
    ("snake", "delapouite/sand-snake.svg", "Serpente", "enemy"),
    ("slime", "delapouite/slime.svg", "Melma", "enemy"),
    ("golem", "delapouite/rock-golem.svg", "Golem", "enemy"),
    ("minotaur", "lorc/minotaur.svg", "Minotauro", "enemy"),
    ("lizardman", "lorc/lizardman.svg", "Uomo lucertola", "enemy"),
    ("giant", "delapouite/giant.svg", "Gigante", "enemy"),
    ("bandit", "delapouite/bandit.svg", "Bandito", "enemy"),
    ("cultist", "lorc/cultist.svg", "Cultista", "enemy"),
    ("harpy", "lorc/harpy.svg", "Arpia", "enemy"),
    ("centaur", "delapouite/centaur.svg", "Centauro", "enemy"),
    ("merchant", "delapouite/coins.svg", "Mercante", "npc"),
    ("guard", "delapouite/guards.svg", "Guardia", "npc"),
    ("knight", "lorc/visored-helm.svg", "Cavaliere", "npc"),
    ("noble", "lorc/crown.svg", "Nobile", "npc"),
    ("farmer", "delapouite/farmer.svg", "Contadino", "npc"),
    ("priest", "lorc/prayer.svg", "Sacerdote", "npc"),
    ("innkeeper", "lorc/beer-stein.svg", "Oste", "npc"),
    ("blacksmith", "delapouite/blacksmith.svg", "Fabbro", "npc"),
    ("cook", "delapouite/cook.svg", "Cuoco", "npc"),
    ("scribe", "lorc/quill-ink.svg", "Scriba", "npc"),
    ("monk", "delapouite/monk-face.svg", "Monaco", "npc"),
    ("elf", "delapouite/woman-elf-face.svg", "Elfa", "npc"),
    ("dwarf", "delapouite/dwarf-face.svg", "Nano", "npc"),
    ("sailor", "delapouite/pirate-captain.svg", "Marinaio", "npc"),
    ("jester", "delapouite/jester-hat.svg", "Giullare", "npc"),
    ("prisoner", "delapouite/prisoner.svg", "Prigioniero", "npc"),
    ("sage", "delapouite/wizard-face.svg", "Saggio", "npc"),
    ("woman", "delapouite/female.svg", "Donna", "npc"),
    ("hooded", "lorc/hood.svg", "Incappucciato", "npc"),
    ("traveler", "lorc/knapsack.svg", "Viandante", "npc"),
]


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    for icon_id, path, label, _kind in ICONS:
        with urllib.request.urlopen(RAW + path, timeout=30) as response:
            svg = response.read().decode("utf-8")
        if BACKGROUND not in svg:
            print("   !! %s: background square not found, check upstream" % icon_id)
        svg = svg.replace(BACKGROUND, "", 1).replace('fill="#fff"', 'fill="#ffffff"')
        with open(os.path.join(OUT, icon_id + ".svg"), "w", encoding="utf-8") as out:
            out.write(svg)
        print("   %-12s %s (%s)" % (icon_id, label, path))
    print("%d icone in %s - rasterizzale con Godot in assets/tokens/*.png" % (len(ICONS), OUT))


if __name__ == "__main__":
    main()

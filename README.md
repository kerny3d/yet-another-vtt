# Godot VTT

A virtual tabletop for a game master playing at a real table: one window for
the master (preparation and control) and one for the players, shown on a TV or
a screen laid flat under the miniatures. Made with Godot 4, in GDScript.

![The master's window: the map with fog, tokens, an attack area and a ruler; the NPC list and the players' preview on the right](docs/screenshots/master-window.jpg)

![The players' screen at night: the same area and ruler, hidden NPCs left out](docs/screenshots/players-screen.jpg)

## Offline, on purpose

Dungeons & Dragons is a game of good company. It lives on the faces around the
table, the dice that roll off the edge, the silence before a door is opened and
the laughter after it - and very little of that survives a video call.

So this is not a tool for playing remotely, and it is not missing that feature:
there are no accounts, no servers and no online sessions, by choice. It puts the
map, the light and the fog on the table, and leaves the game to the people
sitting round it.

## What it does

- **Maps** from images or Universal VTT files (.uvtt, .dd2vtt, .df2vtt), on a
  grid calibrated to real size (2.5 cm per cell) so miniatures fit the squares.
- **Fog of war** painted by the master, with brush and area tools.
- **Tokens** for player characters and non-player characters - hostile,
  neutral or ally - with icons, sizes and hidden ones that appear only when the
  master decides.
- **The players' screen** follows the master: which map, framing, zoom,
  rotation; a double click on the map pings a spot for the players.
- **Range and area previews** from 3 to 18 m, on a token or a cell, and a
  **ruler** arrow with the circle of its length, counting diagonals
  alternately 1.5 and 3 m - both seen by the players, both moved by a handle.
- **3D dice**, public on the players' screen or secret on the master's.
- **Ambient audio** mixer.
- **Time of day** on every map: dawn, day, dusk, night.
- **Map Forge** (work in progress, behind a feature flag): draw top-down maps -
  forests, lakes, hills, roads, rivers, buildings, walls, market stalls -
  rendered with relief, shadows and biomes, or generate a whole village or city.
- Projects are saved as a single `.yavtt` file. Interface in Italian and
  English.

## A closer look

**Hidden enemies.** The same spot at the same moment. The master sees who is
lying in wait, faded and with a dashed border, and lets each one out with a click;
the players see only what they are meant to.

| The master | The players |
| --- | --- |
| ![The master's map: a wolf and a goblin in the open; an orc, a bandit and a second goblin faded, with a dashed border](docs/screenshots/hidden-master.jpg) | ![The players' screen: the same spot with only the wolf and the goblin](docs/screenshots/hidden-players.jpg) |

**3D dice.** They roll across the players' screen, bounce off the miniatures and
are read where they stop.

![Seven dice of different kinds lying on the village map among the tokens](docs/screenshots/dice-players.jpg)

The master can also roll in secret, in a small tray nobody else sees, and keeps
the history of both.

![The master's window with the Dice tab: the secret tray, the history and the players' preview](docs/screenshots/dice-master.jpg)

**Map Forge** (work in progress). A walled city generated in one click: every
house, wall and stall can then be moved, changed or deleted.

![The Map Forge editor with a small walled city, its list of elements and its tools](docs/screenshots/map-forge.jpg)

![A larger walled city, as Map Forge renders it](docs/screenshots/map-forge-city.jpg)

## Running it

Each release has a download for Windows x64 and one for Linux x64: unpack it
and start the program.

From the source, open the folder with [Godot](https://godotengine.org) 4.8 or later and press
Play. To try Map Forge, set `vtt/features/map_forge` to true (see
`CLAUDE.md` for how feature flags work).

Tests:

	godot --headless --path . res://tests/run_tests.tscn

## How it is built

`docs/architecture.md` describes the design and where it is going; short
specifications of single features are in `specs/`.

## Licence

The code is released under the MIT licence (see `LICENSE`). Third-party assets
keep their own licences:

- token icons from [game-icons.net](https://game-icons.net), CC BY 3.0 -
  authors in `assets/tokens/CREDITS.md`;
- interface icons from [Tabler Icons](https://tabler.io/icons), MIT -
  `assets/ui/tabler/LICENSE`;
- terrain photos from Poly Haven and ambientCG, CC0 -
  `assets/forge/terrain/SOURCES.md`.

Everything else (trees, rocks, fires, snow and cracked-earth textures, the
remaining icons) is generated or drawn for this project and covered by the
MIT licence.

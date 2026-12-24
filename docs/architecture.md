# Architecture and direction

The one living design document of the project: how the app is built today, where
it is going, and why. Updated at every step; a feature's short spec (specs/NNN-*)
says what one feature must do, this says how it fits.

## The app today

A virtual tabletop for a game master at a physical table: a **master window**
(preparation and control) and a **player window** (a TV or table screen,
physical miniatures on it). Godot 4.6, GDScript.

- **Session** (scripts/autoload/session.gd) is the single source of truth: maps,
  players, enemies, fog. Views only listen to its signals.
- **MapView** (scenes/components/map_view.gd) draws a map for the master, the
  players or the master's preview. The grid is global and physically calibrated
  (2.5 cm per cell); a map is aligned under it (map_scale, offset).
- **Project file** `.yavtt` (scripts/io/project_file.gd): a ZIP with the session
  and its images - including how each map was framed in the master's view and
  what the players' screen showed (028). Framing is never "unsaved changes": on
  closing with nothing else to save it is written quietly.
  An auto-save writes on a thread (054): `ProjectFile.snapshot()` copies the
  session on the main thread, `ProjectFile.write()` touches only files. Saving
  by hand, opening, a new project and closing wait for it. An image file in use
  is never rewritten in place: a new image is a new file.
  A project with a file saves itself every minute when changed (029, File >
  Auto-save, per computer), and the app starts on the project last opened or
  saved (SessionPrefs).
  A file is not trusted (051): project.json is checked against
  `ProjectFile.SHAPE` before the open project is closed, assets are extracted
  under names of ours, and a new archive is read back before it replaces the
  old one. If images or sounds are missing the master is told, and nothing
  saves by itself until they save by hand.
- **Undo and redo** (scripts/data/edit_history.gd, 052): `Session.history`
  holds the master's last 100 steps - fog, tokens moved, added or removed,
  NPCs dead or hidden, maps removed - as pairs of callables recorded by Session where it makes the
  change. `history.begin()`/`end()` make several changes one step (a brush
  stroke, an NPC added and placed). A new undoable change records itself the
  same way; changes hold maps and tokens as objects, never by index.
- **Tokens**: player characters, PG (circles, shared by every map), and
  non-player characters, PNG (N x N squares, one map each). Automatic placement
  aims at the centre of the master's view (TokenPlacement.nearest_free_cell).
  PNG can be hidden: faded on the master's view, absent for the players.
  In code a PNG is still an EnemyData with an `attitude` (033, Attitude):
  hostile (square, red edge, name secret), neutral (rounded, gold) or ally
  (rounded, blue) - the players read the names of the last two. "Players" in
  the code and the texts means the people at the table and their screen.
  PG and PNG rows share the same columns at the same widths (039): eye,
  miniature, name, size, dead, place, clone (a PC's own picture), bin; a PC
  leaves eye, size and dead as empty slots so the two lists line up, and the
  NPC add row follows them. The miniature (TokenSwatch) is drawn like the token
  on the map and opens one editor for colour, icon and attitude. The pin places a token by click - MapView
  begin_placement() waits for the next left click, puts an N x N block
  centred on it inside the map, and lets the right button or Esc give up; a
  note on the map says so. Side panel order: PG, PNG, Dice, Audio, Grid,
  Calibration (the active tab is remembered by name).
- **Ping** (013, 035): with no fog tool chosen, a left double click on the
  master's map (released within a few pixels of where it was pressed) pings it
  for the players, on a token too; a single click does nothing (it was the
  ping in 032, too easy to set off by mistake). There is no Ping button any
  more (036): with a fog tool chosen, clicks paint fog.
- **Area and ruler** (040-044), one of each at a time, both seen by master and
  players, neither saved:
  - **Area**: Session.area - a token's range (enemy or player, following it)
    or origin cells (an attack's area, or a range dragged off its token). A
    range covers its token's cells too: no hole.
    AreaOfEffect computes the cells by the project's diagonal rule
    (Session.diagonal_rule: always alternating 1.5/3 m - 049; the other rules
    and a per-project choice only behind the hidden flag
    vtt/features/diagonal_rule_choice). MapView
    draws them on an AreaLayer under the tokens; its Grip node - the handle
    on the top cell and the distance - sits above the ruler.
  - **Ruler**: a top-bar tool (key M) exclusive with the fog brushes. A drag
    sets Session.ruler (map, from, to, origin: the cell or the token's
    footprint; Session.ruler_metres from the nearest origin cell). Drawn as
    an arrow on a RulerLayer above the tokens, with a handle on its tip, and
    the cells within its length on a second AreaLayer under the area's (047),
    drawn as a dashed light blue outline with no fill (048).
  - **Handles** are the master's only: MapView hit-tests the area's first,
    then the ruler's tip; a right click on a handle or on the arrow removes
    it, elsewhere it pans. A hidden NPC's range or ruler stays the master's.
- **Interface**: code-built dark compact theme, Tabler icons, English source
  texts translated through tr() (locale/it.po, Italian by default).
- **Feature flags** (scripts/feature_flags.gd): work in progress ships off.

- **Time of day and fires** (031): every map has a time of day (day, dawn,
  dusk, night - TimeOfDay), chosen in the master's top bar and saved with the
  map. A LightLayer right over the picture tints it (multiplied darkness, lighter
  in the master's own view), adds a warm glow round each fire and draws its
  flame live; tokens, grid and fog stay untouched. The sun never moves.

## Map Forge: drawing maps

Behind the `map_forge` flag. A separate window where the master draws a map; it
becomes a map of the project (the drawing is kept with it and can be reopened).

### Three layers, kept apart

1. **The document** (ForgeDocument → ForgeFeature): WHAT is where. A list of
   elements in drawing order - areas (forest, lake, hills…) and strokes (road,
   river, trail) - each a few editable anchor points, a seed, a density. Vector,
   small, editable forever. No grid of cells.
2. **The style** (ForgeStyle): what things LOOK like - photo textures, water,
   props, light, colour grade. Every map is rendered through the current style,
   so changing the style changes every map at its next render.
3. **The render** (scenes/forge/map_forge.gd): rebuilds the whole board from 1+2
   at every edit (~45 ms) in a SubViewport at 100 px per cell; the same code path
   produces what is seen and what is saved.

### The editor (027)

Works like the rest of the app (AppTheme, icon tool bar, resizable remembered
panels). Elements are listed on the left, topmost first (rename, hide, delete,
drag to reorder: the list IS the drawing order); the selection's properties on
the right. Areas are painted with a brush into a ForgeMask (a grid of cells:
strokes add, right button / Shift erases) and Enter turns it into one area per
blob; strokes are drawn freehand and reduced to a few anchors; the polygon tool
clicks corners. Areas have no holes: a clearing is another area drawn on top.
A grid (one square per cell, as on the table) can be shown over the board as
an editing aid; the map's size in cells (5-50 per side) is a property of the
drawing, shown when nothing is selected - elements stay anchored to the
top-left corner when it changes.
Every change goes through a small public API (set_tool, paint, confirm,
move_element...) used by both the widgets and the tests, and is undoable
(snapshots of the document).

### Rendering, in order

- Ground and strewn stones; areas and strokes in drawing order, each a fill plus
  a feathered, noise-ragged border, textures laid in map space.
- **Relief**: a float height map computed from the document (rise / rise_spread /
  rugged per terrain): contour steps + blur. Terrain shaders light their slopes
  from it; a shadow pass walks towards the sun and darkens what a rise hides.
- **Props** (trees, bushes, boulders, reeds, bridges) in a layer over every
  terrain, each with its shadow away from the sun. Props are baked offline from
  the style's light (tools/style/bake_props.gd, ForgeProps), never rotated.
  Areas drawn later clear the props under them; props keep off strokes.
- **Buildings** (056): "building" elements, four corners of a rectangle on the
  grid plus an angle (ForgeBuilding: all the geometry of moving, resizing and
  turning). ForgeRoofs draws them over the props: one shader paints the roof in
  its own frame, with the sun turned into it, and the shadow is the hull of
  footprint, eaves and ridge. Gable or hipped, chimney and wear come from the
  seed; colours and weather (snow, moss) from the style. Props keep off them
  whatever the list order. Roofs only: interiors belong to the dungeons.
- **Objects** (058): "object" elements, one point plus an angle (and the lamp
  post, a light that stands). ForgeObjects carves them from primitives, baked by
  tools/style/bake_objects.gd as colour plus relief (slope and height), NOT with
  the light painted in as for trees: forge_object.gdshader lights them and
  forge_object_shadow.gdshader casts their shadow with the sun turned into the
  object's frame, so they can face any way. The seed picks version and cloth.
- **Boundaries** (057): "wall" elements, a chain of straight stretches
  (ForgeWall). Where a road, street or trail crosses one, ForgeWall.pieces()
  leaves an opening, as bridges appear over rivers; town walls get a tower at
  each point and beside each gate. Drawn before the buildings, in the same
  layer, and all standing things share one shadow group.
- **Towns** (059): ForgeTown.generate() is a pure function from a drawing and a
  few choices (village or city, density, walls, seed) to ordinary elements,
  lined along the roads already drawn or along those it lays. MapForge adds them
  in one undo step; a town just made and untouched is replaced by the next one.
- Grounds people make (057: cobbles, beaten earth, fields, streets) are ordinary
  terrains; a field also has an angle, the way its rows run. The palette shows
  only what the current tool draws.
- Colour grade.
- **Fires** (031): campfires and wall torches are "light" elements, one point
  each (a torch also has a direction). The image holds only their baked prop;
  ForgeDocument.lights() hands their points to the LightLayer, which draws the
  flames live in Map Forge and at the table.

Reference maps (tools/style/*.json, rendered by tools/style/render_reference.gd)
are the fixed point for judging every visual change.

### Decisions

- No downloads beyond the CC0 terrain photos: props are generated.
- One sun (north-west) for everything, so the picture is coherent.
- Height is one map, not per-feature tricks: every effect reads the same relief.
- Not a 3D scene: from straight above only light and shadow show depth, and 3D
  would need models. A 2.5D height map gives the same at a fraction of the cost.

## Direction

In order; each step builds on the previous one.

1. ~~**Map Forge editor** (027)~~ - done.
2. ~~**Biomes** (030)~~ - done: temperate, autumn, winter, arid, swamp, chosen
   per map (ForgeDocument.biome, ForgeStyle.for_biome). Each is the
   semi-realistic style with looks swapped; same sun. Snow and cracked earth are
   baked textures (ForgeTextures, tools/style/bake_terrain.gd); seasonal props
   come from the same generators (autumn leaves, snow settling on what faces
   up, dead trees, dry scrub).
3. **Villages and cities**: ~~buildings~~ (056, done); ~~grounds and
   boundaries~~ (057, done); ~~objects~~ (058, done);
   ~~a generator that lines houses along the roads
   drawn, as ordinary editable elements~~ (059, done). A map is at most 50 x 50 cells (75 m):
   a village's heart or a city quarter.
4. **Dungeons**: tools for rooms, corridors, walls, doors; walls as high relief
   (their shadows come for free); a dungeon style.
5. **World → environments → dungeons**: a large-scale world map (height,
   climate, biomes, rivers, places); an environment is a window on the world
   generated as an ordinary ForgeDocument (still editable); a dungeon is entered
   from a point of an environment. Everything deterministic from seeds, so only
   what the master edits needs saving.

## How we work

- A short spec for features with interface or behaviour to agree on; no plan or
  task documents. This file holds the big picture.
- A failing test first (tests/test_*.gd); reference renders for visual work.
- Gitflow (055): one branch per feature, fast-forwarded to `develop`, then
  deleted; `master` only receives releases, tagged `vX.Y.Z`. GitHub runs the
  tests on every push to `develop` and builds Windows and Linux x64 from the
  tag (.github/, specs/055-release-pipeline).

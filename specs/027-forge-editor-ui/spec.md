# Feature Specification: Map Forge Editor Redesign

**Feature Branch**: `027-forge-editor-ui`
**Created**: 2026-11-22
**Status**: Draft
**Input**: User description: "Ho dei dubbi sul concetto delle aree. Probabilmente ha più senso disegnare con il pennello e alla fine, premendo invio o altro, si termina l'area. Secondo me a sinistra o a destra bisogna fare una lista delle entità disegnate nella mappa in modo da poterle selezionare e modificare in futuro. Inoltre l'UI di map forge non è coerente con il resto dell'app." Refined in discussion: brush painting confirmed with Enter, right button / Shift removes, freehand strokes, repaint to edit, polygon tool kept as secondary; entity list on the left (rename, hide, delete, drag to reorder = drawing order); properties panel on the right (terrain, density, seed re-roll); same dark look as the rest of the app, icon tool bar, terrain swatches, resizable remembered panels; Map Forge stays a separate window, behind its feature flag.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Paint an area and confirm it (Priority: P1)

The master picks a terrain (say, Forest) and paints it onto the map with a brush,
in as many passes as they like. Painting with the right mouse button, or holding
Shift, takes paint away. While painting, the outline of the future area is shown
live. Pressing Enter turns the painted shape into one forest; pressing Esc throws
the painting away.

**Why this priority**: Drawing is the core of the tool, and painting is how a master
thinks about terrain ("forest over here"), unlike clicking corners one by one.

**Independent Test**: Open Map Forge, choose Forest, paint two overlapping blobs and
erase a bite out of them, press Enter: one forest appears with that shape; repeat
and press Esc instead: nothing is added.

**Acceptance Scenarios**:

1. **Given** the brush tool and a terrain are chosen, **When** the master paints
   several strokes and presses Enter, **Then** one area of that terrain is added,
   covering everything painted.
2. **Given** painted strokes not yet confirmed, **When** the master paints with the
   right button or with Shift held, **Then** the painted shape loses that part.
3. **Given** painted strokes not yet confirmed, **When** the master presses Esc,
   **Then** the painting disappears and the map is unchanged.
4. **Given** painted strokes that form two separate blobs, **When** the master
   presses Enter, **Then** each blob becomes an area of its own.
5. **Given** a painting in progress, **When** the master switches tool or terrain,
   **Then** the painting is confirmed first rather than lost.

---

### User Story 2 - See, select and manage everything drawn (Priority: P1)

A panel on the left lists every element on the map, one row each, with an icon of
its type and a name ("Forest 1", "River 1"). Clicking a row selects that element
on the map; clicking an element on the map selects its row. A row can be renamed,
hidden with an eye, and deleted with a bin. The list order is the drawing order:
the row at the top is drawn on top. Dragging a row up or down changes it.

**Why this priority**: Without a list the master cannot find, pick or reorder what
they drew - a clearing under a forest, a lake hidden by a beach - and drawing order
decides what the map looks like.

**Independent Test**: Draw a forest and then a clearing over it; the list shows both
with the clearing on top. Drag the forest above the clearing: the clearing
disappears under the trees. Hide the forest with the eye: it vanishes from the map;
show it again. Rename it "Old Wood": the name sticks after saving and reopening.

**Acceptance Scenarios**:

1. **Given** a map with elements, **When** Map Forge opens it, **Then** the list shows
   one row per element, topmost-drawn first.
2. **Given** the list, **When** the master clicks a row, **Then** that element is
   selected on the map, with its handles shown; and clicking an element on the map
   highlights its row.
3. **Given** a row, **When** the master renames it, **Then** the new name is kept
   with the drawing (saved and reopened, it is still there).
4. **Given** a row, **When** the master clicks its eye, **Then** the element is not
   drawn, nor exported, until shown again; the row shows it is hidden.
5. **Given** a row, **When** the master drags it to another place in the list,
   **Then** the map redraws in the new order.
6. **Given** a row, **When** the master clicks its bin, **Then** the element is
   removed (and Undo brings it back).

---

### User Story 3 - Edit the selected element (Priority: P2)

With an element selected, a panel on the right shows its properties: terrain type
(which can be changed - a forest becomes a pine wood or a lake), density, and seed
with a button that rolls a new one. With an area selected, painting with the brush
adds to it or (right button / Shift) takes from it, confirmed with Enter. The
outline points can still be dragged, added and removed as today.

**Why this priority**: Maps are revised during preparation; changing what something
is or growing it should not mean deleting and redrawing it.

**Independent Test**: Select a forest, change it to Lake in the properties panel: it
becomes a lake with the same shape. Roll a new seed: the trees rearrange. Paint an
extension onto the selected area and press Enter: the area grows.

**Acceptance Scenarios**:

1. **Given** a selected element, **When** the master changes its terrain type,
   **Then** it keeps its shape and is redrawn as the new terrain.
2. **Given** a selected element, **When** the master presses the re-roll button,
   **Then** it gets a new random seed and its details change.
3. **Given** a selected area and the brush tool, **When** the master paints and
   presses Enter, **Then** the painted part is added to that area (or removed, for
   right button / Shift strokes), and no new element is created.
4. **Given** nothing selected, **Then** the properties panel says so and offers no
   fields.

---

### User Story 4 - Draw roads, rivers and trails freehand (Priority: P2)

With a stroke type chosen (road, river, trail), the master draws it in one freehand
gesture and presses Enter to confirm, or Esc to cancel. The drawn line is simplified
into a few editable points, so it can be adjusted afterwards like any other path.

**Why this priority**: Freehand matches the brush for areas and is how a river is
naturally drawn; clicking points stays available through editing.

**Independent Test**: Choose River, drag a winding line across the map, press Enter:
a river follows it, with a handful of draggable points.

**Acceptance Scenarios**:

1. **Given** a stroke type, **When** the master drags a line and presses Enter,
   **Then** a path of that type follows the line.
2. **Given** a freehand line, **When** it is confirmed, **Then** it is stored as a
   small number of points (not one per mouse movement) that can be dragged.
3. **Given** a line being drawn, **When** the master presses Esc, **Then** nothing is
   added.

---

### User Story 5 - Straight edges with the polygon tool (Priority: P3)

For fields, ruins and other straight-edged shapes, a secondary polygon tool keeps
today's behaviour: click the corners, Enter (or clicking the first corner) closes
the shape.

**Why this priority**: Rarely needed outdoors, but a brush cannot make a sharp
corner; it will matter more for dungeons.

**Independent Test**: Choose the polygon tool and Sand, click four corners, press
Enter: a four-cornered sand area appears.

**Acceptance Scenarios**:

1. **Given** the polygon tool, **When** the master clicks at least three corners and
   presses Enter, **Then** an area with those corners is added.
2. **Given** fewer than three corners, **When** Enter is pressed, **Then** nothing is
   added and the hint explains why.

---

### User Story 6 - Map Forge looks like the rest of the app (Priority: P2)

Map Forge opens in its own window, as now, but looks and behaves like the master
window: the same dark theme, a top bar of grouped icon buttons for the tools
(select, brush, polygon, stroke), terrains shown as a grid of small swatches that
preview what each terrain looks like, and side panels that can be resized by
dragging, remembered the next time Map Forge opens.

**Why this priority**: The tool is used next to the master window; a different look
makes it feel unfinished and makes its controls harder to find.

**Independent Test**: Open Map Forge next to the master window: colours, buttons and
fonts match; resize the left panel, close and reopen Map Forge: the panel keeps its
size.

**Acceptance Scenarios**:

1. **Given** the master window, **When** Map Forge opens, **Then** it uses the same
   theme (colours, fonts, button style) as the master window.
2. **Given** Map Forge, **Then** the tools are icon buttons in a top bar, each with a
   tooltip, and the active tool is highlighted.
3. **Given** Map Forge, **Then** terrains and stroke types are picked from a grid of
   swatches previewing their look, each with its name as tooltip.
4. **Given** the master resizes a side panel, **When** Map Forge is closed and
   reopened, **Then** the panel has the size it was given.

---

### Edge Cases

- Painting that is entirely erased before Enter: Enter adds nothing.
- A painted blob smaller than the minimum meaningful size (a stray click): ignored.
- Erasing a painted area so it splits in two: each part becomes its own element
  (when editing an existing area, the part containing the largest share keeps the
  element; the others become new elements of the same terrain, named after it).
- Erasing a hole in the middle of a painting: an area has no holes, so the hole is
  not kept; the hint says to draw a clearing (another area) over it instead, which
  the drawing order already supports.
- Erasing all of a selected area while editing it: on Enter the element is deleted
  (undoable).
- Painting outside the map edge: allowed, as today (shapes may extend past the edge
  to fill to the last pixel), within the working margin.
- Hidden elements: not drawn, not exported, not clickable on the map, still in the
  list and still saved.
- Reordering the selected element keeps it selected.
- Names: an empty name falls back to the default ("Forest 3"); names need not be
  unique.
- Drawings saved before this feature open with default names and all elements
  visible.
- Undo covers painting confirmations, deletes, renames, hide/show, reordering and
  property changes.
- Keyboard: Enter/Esc act on the painting or the polygon in progress; when typing a
  name in the list they act on the name field instead.

## Requirements *(mandatory)*

### Functional Requirements

**Painting**

- **FR-001**: The master MUST be able to paint a terrain with a brush in any number
  of strokes before confirming.
- **FR-002**: Strokes made with the right mouse button, or with Shift held, MUST
  remove from the painting instead of adding.
- **FR-003**: The outline of the painting MUST be shown while painting.
- **FR-004**: Enter MUST confirm the painting into areas (one per separate blob);
  Esc MUST discard it.
- **FR-005**: The brush size MUST be adjustable, from the toolbar and with the mouse
  wheel while a modifier is held.
- **FR-006**: With an area selected, painting MUST add to or remove from that area on
  confirmation instead of creating a new one.
- **FR-007**: Switching tool or terrain with a painting in progress MUST confirm it.

**Strokes and polygon**

- **FR-008**: Roads, rivers and trails MUST be drawable in one freehand gesture,
  confirmed with Enter and cancelled with Esc, and stored as a small set of editable
  points.
- **FR-009**: A secondary polygon tool MUST let the master place corners by clicking
  and close the area with Enter or by clicking the first corner.
- **FR-010**: Outline points of a selected element MUST remain draggable, insertable
  and removable as today.

**Entity list**

- **FR-011**: A left panel MUST list every element, one row each, topmost-drawn
  first, with a type icon and a name.
- **FR-012**: Each element MUST have a name, defaulting to its type followed by a
  number unique for that type in the drawing ("Forest 1", "Forest 2").
- **FR-013**: The master MUST be able to rename an element from its row; names MUST
  be saved with the drawing.
- **FR-014**: Each row MUST have a visibility toggle; hidden elements MUST NOT be
  drawn, exported or selectable on the map, and their hidden state MUST be saved.
- **FR-015**: Each row MUST have a delete control.
- **FR-016**: Dragging a row MUST change the element's place in the drawing order.
- **FR-017**: Selection MUST be shared between the list and the map, both ways.

**Properties**

- **FR-018**: A right panel MUST show the selected element's terrain or stroke type
  (changeable among types of the same kind: areas among areas, strokes among
  strokes), its density and its seed, with a control that rolls a new seed.
- **FR-019**: With nothing selected the properties panel MUST show an empty state.

**Look and behaviour**

- **FR-020**: Map Forge MUST stay a separate window and MUST use the same theme as
  the master window.
- **FR-021**: Tools MUST be icon buttons in a top bar, grouped, with tooltips and a
  highlighted active tool, using the app's existing icon set.
- **FR-022**: Terrains and stroke types MUST be chosen from swatches previewing their
  look, with their names as tooltips.
- **FR-023**: Side panels MUST be resizable and their sizes MUST be remembered on
  this computer between openings.
- **FR-024**: Every new interface text MUST be translated (Italian), like the rest of
  the app.
- **FR-025**: Undo MUST cover every change listed in the edge cases.
- **FR-026**: Map Forge MUST remain available only when its feature flag is on.
- **FR-027**: Drawings saved before this feature MUST open unchanged, with default
  names and every element visible; drawings saved after it MUST carry names and
  visibility.

### Key Entities

- **Element** (an object drawn on the map): kind (area or stroke), type (forest,
  lake, river…), outline points, seed, density - as today - plus a **name** and a
  **visible** flag. Its position in the drawing's list is its drawing order.
- **Painting** (temporary, never saved): the strokes added and removed since the last
  confirmation, the terrain they are for, and the element being edited, if any.
- **Editor layout** (per computer, not part of any drawing): the sizes of Map Forge's
  side panels.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A master can paint a forest of any shape, including bites taken out of
  its edge, and confirm it in under 15 seconds, without clicking any corner.
- **SC-002**: Every element on a map can be found and selected from the list in one
  click, including elements entirely covered by others.
- **SC-003**: Changing an element's terrain, seed, name, visibility or drawing order
  takes one action and never requires redrawing it.
- **SC-004**: Placed side by side, Map Forge and the master window show no
  difference in colours, fonts and button style.
- **SC-005**: Panel sizes set by the master are the same after closing and reopening
  Map Forge, 100% of the time.
- **SC-006**: Every drawing made before this feature reopens identical in look.

## Assumptions

- The brush replaces the separate "Area: X" and "Brush: X" choices of today's tool
  list; the polygon tool covers the click-the-corners case (decided with Marco).
- Map Forge stays a separate window (decided with Marco), restyled, not a mode of the
  master window.
- Brush size range and default follow today's brush setting; the modifier for
  resizing with the wheel is Ctrl, since the plain wheel scrolls the canvas.
- Freehand strokes are simplified to their essential points with a tolerance of a
  few pixels; the exact tolerance is an implementation choice.
- When an edited area splits in two on erase, the biggest part keeps the element.
- Areas have no holes; a hole is made by drawing another area over it (a clearing),
  as drawing order already allows. Decided during implementation.
- The swatch preview of a terrain is a small render of the terrain's real texture
  in the current style; for strokes, of the stroke's texture.
- Seed and density editing exist today in a selection bar; they move to the
  properties panel.
- The global "new seeds" setting of today's toolbar is dropped: every new element
  gets a random seed, re-rollable from the properties panel.
- Panel sizes are stored like the master window's layout, per computer.
- Undo already exists for drawing; it is extended to the new actions.
- Out of scope: layers/groups of elements, locking, multiple selection, copy/paste,
  dungeon tools, biomes, the world concept.

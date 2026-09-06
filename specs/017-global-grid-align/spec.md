# Feature Specification: Global Fixed Grid with Per-Map Image Alignment

**Feature Branch**: `017-global-grid-align`
**Created**: 2026-09-06
**Status**: Draft
**Input**: User description: "La griglia deve essere globale e fissa una volta calibrata; quello che cambia è come la mappa viene allineata e dimensionata sotto la griglia. Griglia e mappa si muovono insieme (griglia ancorata al mondo, non allo schermo)."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - The grid never changes size (Priority: P1)

As a player at the table, the grid squares are always the same physical size on every
map, so miniatures always fit the same way once the screen has been calibrated.

**Why this priority**: This is the invariant the party asked for — the grid must be a
fixed, trusted reference, not something that varies per map.

**Independent Test**: Calibrate the screen once, then display several different maps
in sequence and measure a grid cell each time — it is always the same size.

**Acceptance Scenarios**:

1. **Given** a calibrated screen, **When** any combat map is displayed, **Then** its
   grid cells measure the calibrated physical size (2.5 cm), identical on every map.
2. **Given** the master switches between maps, **When** each is shown, **Then** the
   grid does not change size or spacing — only the map underneath differs.
3. **Given** the master changes a map's alignment or scale, **When** the map is
   shown, **Then** the grid size is unaffected; only the image moves/scales.

---

### User Story 2 - Master aligns and scales the map under the grid (Priority: P1)

As the master, I position and scale each map image under the fixed grid so the map's
own printed squares line up with the grid, adjusting it visually instead of typing
numbers.

**Why this priority**: With a fixed grid, aligning the image is the only way to make
a map usable — it replaces the old per-map grid setup.

**Independent Test**: Add a map, enter align mode, drag the image and scale it until
its printed squares match the overlaid grid; leave align mode and confirm the map
stays aligned.

**Acceptance Scenarios**:

1. **Given** align mode is active on the master editing view, **When** the master
   drags the map, **Then** the image moves under the grid while the grid stays put.
2. **Given** align mode is active, **When** the master scales the map (mouse wheel),
   **Then** the image grows/shrinks under the grid, keeping the point under the
   cursor stable.
3. **Given** the master fine-tunes the numeric alignment fields, **When** a value
   changes, **Then** the image alignment updates accordingly.
4. **Given** align mode is inactive, **When** the master clicks the map, **Then**
   normal behavior (token drag / fog / ping) applies and the map is not moved.
5. **Given** a map has been aligned, **When** it is saved and reopened, **Then** its
   alignment and scale are restored.

---

### User Story 3 - Grid and map move together (Priority: P1)

As the master, once a map is aligned, panning or zooming the players' view moves the
map and grid together as one, so the alignment never drifts.

**Why this priority**: The grid is anchored to the world, not the screen; without
this the alignment would appear to break whenever the view moves.

**Independent Test**: Align a map, then pan/rotate the player-facing view and confirm
the grid stays locked to the same map features.

**Acceptance Scenarios**:

1. **Given** an aligned map, **When** the players' view is panned, **Then** the grid
   moves with the map and stays aligned to the same map features.
2. **Given** an aligned map, **When** the view is rotated, **Then** grid and map
   rotate together and remain aligned.
3. **Given** a combat map at physical scale, **When** the view moves, **Then** the
   grid cells keep their calibrated physical size.

---

### User Story 4 - Existing projects keep working (Priority: P2)

As the master, my existing projects open with their maps already aligned as before,
with fog and tokens still on the same squares.

**Why this priority**: Existing encounters must not be destroyed by the model change;
the app is already in use.

**Independent Test**: Open a project saved before this change and confirm each map
looks as it did, with fog and tokens on the same cells as before.

**Acceptance Scenarios**:

1. **Given** a project saved with the old per-map grid settings, **When** it is
   opened, **Then** each map is automatically aligned to reproduce its previous
   appearance.
2. **Given** such a project, **When** it is opened, **Then** fog cells and player /
   enemy positions still refer to the same squares of the map as before.

---

### Edge Cases

- **Map not yet aligned (newly added)**: it appears with a sensible default scale so
  the master can start aligning immediately; the grid is already correct.
- **Re-aligning after painting fog / placing tokens**: fog and tokens stay on their
  grid squares while the image moves under them (alignment is a setup step).
- **Extreme scale**: the map's scale is limited to a sane range so it cannot become
  unusably tiny or huge.
- **Ambient maps**: the grid is hidden, so alignment is irrelevant; they still fit
  the screen as before.
- **Map extent**: the playable area (where tokens may be placed) follows the image's
  extent on the grid instead of the old explicit column/row counts.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The grid MUST be global and identical on every map: one fixed cell size
  determined by the screen calibration (2.5 cm physical on combat maps).
- **FR-002**: The grid's size MUST NOT depend on any per-map setting; changing a map
  or its alignment MUST NOT change the grid.
- **FR-003**: Each map MUST carry its own alignment: a scale and an offset describing
  how its image sits under the global grid.
- **FR-004**: The master MUST be able to align a map by direct manipulation on the
  editing view: dragging to move the image and scaling it, with the grid overlaid.
- **FR-005**: Scaling during alignment MUST keep the point under the cursor stable.
- **FR-006**: The master MUST also be able to fine-tune the alignment numerically.
- **FR-007**: Align mode MUST be an explicit, opt-in mode; when inactive, clicks MUST
  behave as before (token drag, fog tools, ping) and MUST NOT move the map.
- **FR-008**: The grid MUST be anchored to the world: panning, zooming or rotating a
  view MUST move grid and map together, preserving alignment.
- **FR-009**: Fog cells and player/enemy positions MUST be expressed on the global
  grid, so they stay on their squares when a map's alignment changes.
- **FR-010**: A map's alignment MUST be saved in the project and restored on load.
- **FR-011**: Projects saved before this change MUST open with each map automatically
  aligned to reproduce its previous appearance, preserving fog cells and token
  positions on the same squares.
- **FR-012**: The map scale MUST be constrained to a sane range.
- **FR-013**: Newly added maps MUST get a sensible default alignment.
- **FR-014**: The area where tokens may be placed MUST follow the map image's extent
  on the grid (replacing the previous explicit column/row counts).
- **FR-015**: The change MUST NOT alter the player-facing behavior of existing
  features (fog, tokens, enemies, calibration, rotation, ping, preview).

### Key Entities *(include if feature involves data)*

- **Map alignment (new, per map)**: how a map's image is placed under the global
  grid — a uniform scale and a positional offset. Replaces the previous per-map grid
  definition (cell size, origin offset, explicit column/row counts).
- **Global grid (new, implicit)**: a single square lattice shared by all maps, whose
  on-screen cell size comes from the screen calibration. Not stored per map.
- **Cell coordinates (existing, re-anchored)**: fog cells and token/enemy positions
  are now expressed on the global grid rather than relative to each map's own grid.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Measured on the calibrated player screen, a grid cell is the same size
  on every combat map, before and after any map alignment change.
- **SC-002**: The master can align a map so its printed squares match the grid using
  only dragging and scaling, without entering any measurement.
- **SC-003**: After aligning, panning and rotating the view never breaks the
  alignment between grid and map features.
- **SC-004**: A project saved before this change opens with every map looking as it
  did, with fog and tokens on the same squares.
- **SC-005**: Alignment persists across saving and reopening a project.
- **SC-006**: With align mode off, no click or drag ever moves the map image.

## Assumptions

- The grid is anchored to the world: grid and map pan/rotate together; only the cell's
  physical size is fixed (option (a) agreed with the user).
- Alignment is a setup step: re-aligning later leaves fog and tokens on their grid
  squares while the image moves beneath them.
- Align mode is a toolbar toggle (like the fog and ping tools): drag to move the
  image, mouse wheel to scale it.
- Numeric fine-tuning stays in the Grid tab, expressed in familiar terms (image
  pixels per cell, and offset in image pixels); explicit column/row counts are
  removed in favor of the image's extent.
- Only square grids are supported, as before; the physical cell size (2.5 cm) and the
  per-screen calibration are unchanged (features 008).
- Ambient maps are unaffected in practice (grid hidden, fit-to-screen).

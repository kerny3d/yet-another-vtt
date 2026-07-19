# Feature Specification: 90° Map Rotation for Player-Facing Views

**Feature Branch**: `011-map-rotation`
**Created**: 2026-07-13
**Status**: Draft
**Input**: User description: "Il master può ruotare una mappa a passi di 90° per orientarla verso il tavolo/schermo dei giocatori. La rotazione è una trasformazione di visualizzazione (mappa+griglia+fog+token ruotano insieme, le coordinate di cella non cambiano) applicata alla finestra del giocatore e all'anteprima, non alla vista di editing del master."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Master orients the map for the table (Priority: P1)

As the master, I can rotate a map in 90° steps so the players' display shows it in the orientation that matches how they sit around the table/screen, without disturbing my own editing view.

**Why this priority**: A horizontal table screen frequently needs the map turned to face the players; this is the whole point of the feature.

**Independent Test**: Set a map's rotation to 90°, and confirm the Player Display and the master preview show the map (with its grid, fog, and tokens) rotated a quarter turn, while the master's central editing map stays upright.

**Acceptance Scenarios**:

1. **Given** a map shown on the Player Display, **When** the master sets its rotation to 90°, **Then** the Player Display and the master preview rotate the whole map (image, grid, fog, player and enemy tokens) a quarter turn together, and tokens remain on their same cells.
2. **Given** a rotation is applied to the player-facing views, **When** the master looks at the central editing map, **Then** it remains at 0° (unrotated) so editing stays comfortable.
3. **Given** a map at 90°, **When** the master cycles through 180°, 270°, and back to 0°, **Then** the player-facing views update to each orientation.
4. **Given** a rotated map, **When** the master reveals or hides fog and moves tokens on the editing view, **Then** the changes appear correctly aligned in the rotated player-facing views (cell coordinates are unchanged).

---

### User Story 2 - Rotation persists per map (Priority: P2)

As the master, each map remembers its own rotation, so reopening the project restores the orientation I set.

**Why this priority**: Convenience and consistency across sessions; the core rotation (US1) works within a session without it.

**Independent Test**: Set different rotations on two maps, save, reopen the project, and confirm each map restores its rotation.

**Acceptance Scenarios**:

1. **Given** a newly added map, **When** its rotation is not set, **Then** it defaults to 0°.
2. **Given** two maps with different rotations, **When** the project is saved and reopened, **Then** each map restores its own rotation.
3. **Given** a map selected in the master panel, **When** the master views the rotation control, **Then** it reflects that map's current rotation.

---

### Edge Cases

- **Combat map at physical scale**: rotation keeps the physical cell size (2.5 cm); only the orientation changes. At 90°/270° the visible portion swaps width and height, but cells stay square and correctly sized.
- **Pan after rotation**: panning still works and moves the visible region consistently with the new orientation.
- **Ambient map**: rotation applies the same way (whole view turns); fit-to-screen still shows the whole image, now rotated.
- **Token labels/initials and enemy names/squares**: they rotate with the view (expected for a table oriented toward one side).
- **Rotation while calibration reference is shown**: rotation does not change the physical scale; the reference remains valid.
- **Projects predating this feature**: maps load at 0°.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The master MUST be able to set a map's rotation to one of 0°, 90°, 180°, or 270°.
- **FR-002**: Rotation MUST be a display transform that rotates the entire rendered map together — background image, grid, fog of war, and all player and enemy tokens — as one block.
- **FR-003**: Rotation MUST NOT change any underlying data: cell coordinates, grid configuration, fog cells, and token/enemy positions remain the same; tokens stay on their cells and fog stays aligned after rotation.
- **FR-004**: Rotation MUST apply to the player-facing views — the Player Display and the master preview — which MUST show the same orientation.
- **FR-005**: The master's central editing map MUST remain unrotated (0°) regardless of a map's rotation setting.
- **FR-006**: Rotation MUST be a per-map property, settable by the master and defaulting to 0°.
- **FR-007**: On a combat (physical-scale) map, rotation MUST preserve the physical cell size; only orientation changes. At 90°/270° the visible region's width and height are effectively swapped.
- **FR-008**: Panning MUST continue to work after rotation, consistent with the new orientation.
- **FR-009**: The rotation control MUST be available in the master's existing side panel (the map's "Grid" tab), alongside the map-type selector.
- **FR-010**: Rotation MUST persist per map in the project and be restored on load; maps without a stored rotation MUST default to 0°.
- **FR-011**: Only 90° increments MUST be supported; arbitrary-angle rotation is out of scope.
- **FR-012**: Rotation MUST apply on all maps regardless of map type (combat or ambient).

### Key Entities *(include if feature involves data)*

- **Map rotation (per map)**: a single orientation value constrained to 0°, 90°, 180°, or 270°, stored with the map in the project. It affects only the player-facing rendering; it is not applied to the master editing view and does not alter cell/grid/fog/position data.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: The master can set any of the four orientations and see the player-facing views update to match.
- **SC-002**: After rotation, every token and fog cell remains visually aligned to the same map cell it occupied before rotation (no drift or misalignment).
- **SC-003**: On a calibrated combat map, grid cells still measure 2.5 cm after rotation (physical scale unchanged).
- **SC-004**: The master's editing view is never rotated by this setting.
- **SC-005**: Each map's rotation persists across saving and reopening the project; new/legacy maps are at 0°.

## Assumptions

- Player-facing rotation does not alter the master editing view.
- Rotation is stored per map in the project file, defaulting to 0°.
- Rotation is a whole-view transform, so token labels/initials and enemy names rotate with the map; this is acceptable (and expected) for a table oriented toward one side.
- The rotation control reuses the existing "Grid" side-panel tab of the selected map, consistent with the map-type selector.
- Only 90° steps are offered (e.g., a 0/90/180/270 selector or a "rotate" action cycling through them).

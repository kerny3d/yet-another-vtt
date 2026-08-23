# Feature Specification: Multi-Cell Enemy Sizes (N×N)

**Feature Branch**: `014-enemy-sizes`
**Created**: 2026-08-23
**Status**: Draft
**Input**: User description: "I nemici devono poter avere varie dimensioni quadrate (1×1, 2×2, 3×3, 4×4…). Il master imposta la taglia N×N; il token copre il blocco N×N di celle. Default 1×1."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Master sets an enemy's size (Priority: P1)

As the master, I can give an enemy a square size measured in grid cells (1×1, 2×2,
3×3, …), so large creatures occupy the correct number of cells on the map.

**Why this priority**: This is the whole feature — representing creatures bigger
than one cell (the standard size model of tabletop RPGs).

**Independent Test**: Add an enemy, set its size to 3, and confirm its token covers
a 3×3 block of cells on the master and player views; change it to 1 and confirm it
returns to a single cell.

**Acceptance Scenarios**:

1. **Given** the master adds or selects an enemy, **When** the size is set to N,
   **Then** the enemy token covers exactly the N×N block of cells, grid-aligned.
2. **Given** an enemy with a size, **When** its size is changed later from the
   management panel, **Then** the token resizes accordingly on all views.
3. **Given** a newly added enemy or one from a project predating this feature,
   **When** it is shown, **Then** its size defaults to 1×1.

---

### User Story 2 - Size scales physically and follows the view (Priority: P1)

As the players, a larger enemy appears proportionally larger on our display —
covering N cells per side — correctly under physical scale, pan, and rotation.

**Why this priority**: The size must be consistent with the existing physical-scale
and view transforms or it would misrepresent the creature on the table.

**Independent Test**: On a calibrated combat map, a 2×2 enemy measures two cells
(≈5 cm) per side; pan and rotate the player view and confirm the block stays
aligned to the same cells.

**Acceptance Scenarios**:

1. **Given** a combat map at physical scale, **When** an N×N enemy is shown,
   **Then** it spans N cells per side (N × 2.5 cm) on the player screen.
2. **Given** the player view is panned or rotated, **When** the enemy is shown,
   **Then** its N×N block stays anchored to the same map cells.
3. **Given** the fog covers part of an N×N enemy's block, **When** the players look,
   **Then** only the revealed portion of the enemy is visible (per-cell fog, as
   today); the enemy never reveals its own cells.

---

### User Story 3 - Placement and movement respect the footprint (Priority: P2)

As the master, when I place or drag a large enemy, it occupies its full N×N
footprint and cannot be dropped partially off the map.

**Why this priority**: Correct placement matters for play but the core sizing
(US1/US2) is usable first; this refines interaction.

**Independent Test**: Drag a 3×3 enemy toward a map edge; confirm it can only be
dropped where the whole 3×3 block fits within the map bounds.

**Acceptance Scenarios**:

1. **Given** an N×N enemy, **When** the master drags it, **Then** it moves as a
   whole block anchored to grid cells.
2. **Given** a drop position where the N×N footprint would extend past the map
   edge, **When** the master releases, **Then** the drop is rejected (the enemy
   returns to its previous position).
3. **Given** enemies and players, **When** an N×N enemy overlaps other tokens'
   cells, **Then** overlap is allowed (as today).

---

### Edge Cases

- **Size larger than the map**: a size that cannot fit anywhere is prevented from
  being placed/dropped (kept at the last valid position); setting such a size is
  either clamped to what fits or left un-placeable without crashing.
- **Dead state on a large enemy**: the defeated style (desaturated + "X") covers the
  whole N×N block.
- **Name label**: on master surfaces the enemy name stays readable, centered on the
  block.
- **Legacy projects**: enemies without a stored size load as 1×1.
- **Rotation**: an N×N block rotates with the view like any other map content; it
  stays square and aligned to the same cells.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Each enemy MUST have a square size expressed as a side length in grid
  cells (integer ≥ 1), defaulting to 1.
- **FR-002**: The enemy token MUST cover exactly the N×N block of cells, aligned to
  the grid, on the master editing view, the preview, and the player display.
- **FR-003**: The master MUST be able to set an enemy's size when creating it and
  change it afterward from the enemy management panel.
- **FR-004**: The enemy's position MUST be anchored at the top-left cell of its
  block; the block extends N cells right and down from there.
- **FR-005**: On a combat (physical-scale) map, an N×N enemy MUST span N cells per
  side (N × 2.5 cm) on the player screen.
- **FR-006**: The N×N block MUST stay anchored to the same map cells under pan,
  physical scale, and rotation of the player view.
- **FR-007**: Fog of war MUST continue to apply per cell to the enemy's block: fog
  over part of the block hides that part; the enemy never reveals its own cells.
- **FR-008**: When placing or dragging, an N×N enemy MUST move as a whole block, and
  a drop MUST be valid only if the entire N×N footprint is within the map bounds.
- **FR-009**: Overlap of an N×N enemy with other enemies or player tokens MUST
  remain allowed (as today).
- **FR-010**: The enemy's visual style (color, border, defeated desaturation + "X",
  and the master-side name) MUST scale to and remain centered on the N×N block.
- **FR-011**: Enemy size MUST be saved in the project and restored on load; enemies
  without a stored size MUST load as 1×1.
- **FR-012**: Only square sizes (width = height) are supported in this version.
- **FR-013**: The feature MUST apply on all maps (combat and ambient).

### Key Entities *(include if feature involves data)*

- **Enemy (existing, extended)**: gains a **size** attribute — a square side length
  in cells (integer ≥ 1, default 1). Position remains the top-left cell of the N×N
  block. All other enemy attributes (name, color, alive/dead) are unchanged.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: An enemy set to size N visibly covers an N×N block of cells on every
  surface, grid-aligned.
- **SC-002**: On a calibrated combat map, a 2×2 enemy measures two cells (≈5 cm) per
  side within the calibration tolerance.
- **SC-003**: Changing an enemy's size updates its footprint on all views without
  reopening the map.
- **SC-004**: A large enemy cannot be dropped where its footprint would extend past
  the map edge.
- **SC-005**: Enemy sizes persist across saving and reopening; legacy enemies load
  as 1×1.
- **SC-006**: Under pan and rotation, an N×N enemy stays aligned to the same cells.

## Assumptions

- Size is an integer from 1 to 20 (adjustable via a spinbox), default 1.
- Position is anchored at the top-left cell of the N×N block.
- Only squares (width = height); non-square rectangles are out of scope.
- The token's existing look is reused, simply scaled to cover the block; no new
  artwork.
- Builds on the existing enemy model (feature 010) and the player-facing rendering
  (physical scale, pan, rotation from features 008/011).

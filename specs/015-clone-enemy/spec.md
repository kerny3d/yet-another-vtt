# Feature Specification: Clone Enemy with Unique Numbered Name

**Feature Branch**: `015-clone-enemy`
**Created**: 2026-08-23
**Status**: Draft
**Input**: User description: "Il master può clonare un nemico esistente, creando una copia identica (colore + taglia, viva) con un nome numerato univoco, per popolare rapidamente un incontro senza doppioni."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Master clones an enemy (Priority: P1)

As the master, I can clone an existing enemy with a single action so I can quickly
add more creatures of the same type to an encounter, each with a distinct name and
no duplicates.

**Why this priority**: It is the entire feature — fast population of same-type foes.

**Independent Test**: Add "Goblin", click Clone → a second enemy "Goblin 2" appears
with the same color and size, alive, placed on the map; the original is unchanged.

**Acceptance Scenarios**:

1. **Given** an enemy on a map, **When** the master clones it, **Then** a new enemy
   is created on the same map copying the original's color and size, and it is alive.
2. **Given** the clone is created, **When** it is placed, **Then** it appears on the
   first free cell where its N×N footprint fits within the map bounds, or on the
   original's cell if none is free.
3. **Given** the clone exists, **When** the master edits, moves, marks dead, or
   removes it, **Then** it behaves as any independent enemy, with no link to the
   original.

---

### User Story 2 - Unique numbered names, no duplicates (Priority: P1)

As the master, each clone gets a unique numbered name derived from the original, so
my enemy list never contains duplicate names.

**Why this priority**: Avoiding duplicate names is the core promise of the feature.

**Independent Test**: Clone "Goblin" repeatedly and confirm names "Goblin 2",
"Goblin 3", …; clone "Goblin 2" and confirm "Goblin 3" (not "Goblin 2 2").

**Acceptance Scenarios**:

1. **Given** an enemy named "Goblin", **When** cloned, **Then** the clone is named
   "Goblin 2"; cloning again yields "Goblin 3".
2. **Given** an enemy named "Goblin 2", **When** cloned, **Then** the clone is named
   "Goblin 3" (the trailing number is not duplicated).
3. **Given** several same-base enemies on a map, **When** a clone is created, **Then**
   its name is unique on that map (no duplicate exists).

---

### Edge Cases

- **Name with no trailing number** ("Ancient Red Dragon"): base is the whole name;
  clone → "Ancient Red Dragon 2".
- **Name that is only a number** or empty: the base is treated as empty/whole; the
  clone still gets a unique, non-duplicate name on the map.
- **Size larger than any free area**: the clone is placed on the original's cell
  (overlap allowed); no error.
- **Dead original**: the clone is created alive (dead state is not copied).
- **Cloning on any map type**: works on combat and ambient maps.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The master MUST be able to clone an existing enemy with a single
  action from the enemy management panel.
- **FR-002**: The clone MUST copy the original's color and size and MUST be created
  alive (the original's dead state is not copied).
- **FR-003**: The clone MUST be created on the same map as the original.
- **FR-004**: The clone MUST receive a unique name on that map, derived from the
  original's base name (the original name with any trailing numeric suffix removed)
  plus the smallest integer suffix not already used on that map for that base.
- **FR-005**: Cloning "Goblin" MUST yield "Goblin 2", then "Goblin 3"; cloning
  "Goblin 2" MUST yield "Goblin 3" (never "Goblin 2 2").
- **FR-006**: The resulting name MUST be unique on the map (no duplicate names),
  consistent with the automatic numbering already applied when creating same-named
  enemies.
- **FR-007**: The clone MUST be placed on the first free cell where its N×N
  footprint fits within the map bounds; if none exists, on the original's cell
  (enemy overlap is already allowed).
- **FR-008**: The clone MUST be a fully independent enemy afterward (editable,
  movable, markable dead, removable), with no link to the original.
- **FR-009**: The clone and its attributes MUST be saved in the project like any
  other enemy.
- **FR-010**: Cloning MUST be available on all maps (combat and ambient).

### Key Entities *(include if feature involves data)*

- **Enemy (existing)**: cloning produces a new independent `Enemy` on the same map,
  copying color and size, alive, with a newly derived unique name. No new entity or
  stored relationship to the source.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A single clone action produces one new enemy copying color and size,
  alive, on the same map.
- **SC-002**: After any sequence of clones, no two enemies on a map share a name.
- **SC-003**: Clone names follow the base + next-free-integer rule (e.g. "Goblin 2",
  "Goblin 3"), and cloning an already-numbered enemy does not stack numbers.
- **SC-004**: The clone is placed within map bounds (footprint fits) or on the
  original's cell when no free spot exists.
- **SC-005**: Clones persist across saving and reopening the project.

## Assumptions

- The clone copies color and size and is always alive at creation.
- The name base is the original name minus a trailing numeric suffix; the clone's
  suffix is the smallest integer (starting at 2) not yet used on that map for that
  base.
- Placement: first free cell that fits the N×N footprint, else the original's cell.
- The clone action is a "Clone" button on the enemy's row in the Enemies tab.
- Builds on the existing enemy model, sizing (feature 014), and the map's enemy
  management/persistence (feature 010).

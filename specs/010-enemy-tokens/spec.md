# Feature Specification: Enemy Tokens Hidden by Fog of War

**Feature Branch**: `010-enemy-tokens`
**Created**: 2026-07-13
**Status**: Draft
**Input**: User description: "Il master può aggiungere nemici a una mappa: token quadrati colorati con nome, nascosti ai giocatori dalla fog finché il master non rivela la cella, con stato vivo/morto. Nessun HP."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Master adds and places enemies hidden by fog (Priority: P1)

As the master, I can add enemies to a map — choosing a name and a color — and place them on cells, and the players do not see an enemy until I reveal the fog over its cell.

**Why this priority**: This is the core value: staging an encounter whose enemies stay concealed until the master chooses to reveal them. Without it there is no feature.

**Independent Test**: Add an enemy, place it on a fog-covered cell, and confirm it is invisible on the Player Display but visible to the master; erase the fog over that cell and confirm it becomes visible to the players.

**Acceptance Scenarios**:

1. **Given** the master adds an enemy with a name and color, **When** it is placed on a cell that is covered by fog, **Then** the Player Display does not show the enemy and the master's view shows it.
2. **Given** an enemy on a fog-covered cell, **When** the master erases the fog over that cell, **Then** the enemy becomes visible on the Player Display.
3. **Given** a visible enemy on a revealed cell, **When** the master re-covers the cell with fog, **Then** the enemy disappears again from the Player Display.
4. **Given** an enemy anywhere on the map, **When** the master looks at their editing view or preview, **Then** the enemy is always visible to the master regardless of fog.

---

### User Story 2 - Enemies are visually distinct and unnamed to players (Priority: P1)

As a player, when an enemy becomes visible I see a square colored token with no name, so I can tell enemies apart from my party (circles) without learning the enemy's identity.

**Why this priority**: The at-a-glance distinction (square vs circle) and the concealment of the enemy's name are essential to the intended table experience and are part of the same core delivery as US1.

**Independent Test**: Reveal an enemy and a player token near each other on the Player Display; confirm the enemy is a square with its chosen color and no name, and the player is a circle.

**Acceptance Scenarios**:

1. **Given** a revealed enemy on the Player Display, **When** it renders, **Then** it appears as a square in the master-chosen color with no name shown.
2. **Given** the same enemy on the master's views, **When** it renders, **Then** it shows the enemy's name so the master can identify it.
3. **Given** a player token and an enemy token adjacent on any view, **When** they render, **Then** players are circles and enemies are squares.

---

### User Story 3 - Master marks enemies alive or dead (Priority: P2)

As the master, I can mark an enemy as dead and back to alive; a dead enemy stays on the map shown as a defeated token, and players see the defeated state when the fog over it is open.

**Why this priority**: Tracking who is down is important during combat but the encounter can already be run (US1+US2) without it; it is a valuable increment on top.

**Independent Test**: Mark a placed enemy dead and confirm it shows as defeated (desaturated with an "X") on the master's view and, when its cell is revealed, on the Player Display; mark it alive again and confirm it returns to normal.

**Acceptance Scenarios**:

1. **Given** an alive enemy, **When** the master marks it dead, **Then** it is shown desaturated with an "X" mark and remains on its cell.
2. **Given** a dead enemy on a revealed cell, **When** the Player Display renders, **Then** the players see the defeated (desaturated + "X") token.
3. **Given** a dead enemy, **When** the master marks it alive again, **Then** it returns to its normal colored appearance.
4. **Given** a dead enemy, **When** the master removes it, **Then** it is deleted from the map entirely (distinct from the dead state).

---

### Edge Cases

- **Dead enemy under fog**: hidden from players exactly like an alive enemy; only the master sees it (as defeated).
- **Two enemies with the same name**: the master's views distinguish them (e.g., automatic numbering); players never see names anyway.
- **Enemy on a cell that also holds a player token**: both render; the enemy still follows fog rules (it does not reveal its own cell), the player token follows its own visibility rules.
- **Removing the map**: the map's enemies are removed with it.
- **Switching the player-facing map**: enemies belong to their own map and only appear on that map.
- **Empty enemy name**: the master must provide a name to add an enemy (name is required for the master's own identification); color defaults if not chosen.
- **Enemies never punch holes in the fog**: unlike always-visible player tokens, an enemy never makes its own cell visible through fog.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The master MUST be able to add an enemy to a map, providing a name and a color.
- **FR-002**: The master MUST be able to place an enemy on a specific cell of the map, move it to another cell, and remove it entirely.
- **FR-003**: Enemies MUST belong to a specific map (the encounter) and appear only on that map.
- **FR-004**: Each added enemy MUST be an independent instance; adding multiple enemies (including with the same name) creates multiple independent tokens.
- **FR-005**: On the Player Display, an enemy MUST be hidden while the fog covers its cell and MUST become visible when the master reveals (erases) the fog over that cell.
- **FR-006**: An enemy MUST never make its own cell visible through the fog (unlike always-visible player tokens); it stays concealed until the master manually reveals the fog.
- **FR-007**: On the master's editing view and preview, enemies MUST always be visible regardless of fog.
- **FR-008**: Enemies MUST be rendered as square tokens in the master-chosen color, visually distinct from players (circles).
- **FR-009**: On the Player Display, an enemy MUST NOT show its name; on the master's views, an enemy MUST show its name.
- **FR-010**: The master MUST be able to mark an enemy as dead and back to alive; this state MUST NOT delete the enemy.
- **FR-011**: A dead enemy MUST remain on its cell and be shown in a distinct defeated style (desaturated with an "X" mark).
- **FR-012**: The defeated state MUST be visible to players when the fog over the enemy's cell is open, following the same fog rules as an alive enemy.
- **FR-013**: "Mark dead" and "remove" MUST be distinct actions; removing deletes the enemy, marking dead only changes its state.
- **FR-014**: Enemies and their state (name, color, cell, alive/dead) MUST be saved with the project, per map, and restored on load.
- **FR-015**: Enemy management (add, place, move, mark dead/alive, remove) MUST be available only to the master; the player-facing display is non-interactive.
- **FR-016**: Enemies MUST be supported on all maps; the behavior does not depend on the map type (combat or ambient).

### Key Entities *(include if feature involves data)*

- **Enemy**: a hostile token belonging to one map. Attributes: name (for the master's identification), color (master-chosen), cell position on that map, and alive/dead state. No hit points or other statistics. Rendered as a square; shown to players without a name and only where fog is revealed; shown to the master always, with name.
- **Map (existing) association**: each map owns its own list of enemies (part of the project data), independent of the roaming player tokens.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: 100% of enemies placed on fog-covered cells are invisible on the Player Display until the master reveals those cells.
- **SC-002**: When the master reveals or re-covers an enemy's cell, the Player Display reflects the change without further manual steps.
- **SC-003**: On any view, players and enemies are distinguishable by shape (circle vs square) at the smallest supported cell size.
- **SC-004**: No enemy name is ever shown on the Player Display; every enemy name is shown on the master's views.
- **SC-005**: A dead enemy is shown as defeated on the master's view and, when its cell is revealed, on the Player Display; marking it alive restores its normal appearance.
- **SC-006**: Enemies and their alive/dead state persist across saving and reopening the project, on the correct map.

## Assumptions

- If multiple enemies share a name, the system distinguishes them for the master (e.g., automatic sequential numbering); players never see names regardless.
- Enemy management controls reuse the master's existing side panel (e.g., a dedicated enemies section/tab), consistent with player management.
- Enemies have no custom image in this version — they are colored squares; an image icon is out of scope.
- No hit points, initiative, or other statistics are tracked; life tracking stays on the master's external notes. Only an alive/dead flag exists.
- A name is required when adding an enemy (for the master's identification); a color is chosen by the master, with a sensible default if none is picked.
- Enemies reuse the existing fog-of-war visibility model (a cell is concealed while its fog is present), so no new visibility system is introduced.

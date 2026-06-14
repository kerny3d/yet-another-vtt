# Feature Specification: Player View Controlled Only by Combobox

**Feature Branch**: `005-player-view-combobox-only`
**Created**: 2026-05-15
**Status**: Draft
**Input**: User description: "Map visualized in players window and Player Preview must be changed only by the combobox and nothing else."

## User Scenarios & Testing *(mandatory)*

### User Story 1 — Combobox Is the Sole Control for the Player-Facing Map (Priority: P1) 🎯 MVP

The master is running a session. The player window (on a second display) and the Player Preview (bottom-right panel) show whatever map the master selects from the "Players see:" combobox in the toolbar. No other action — switching map tabs, adding a map, removing a map, loading a project, or dragging a token — changes what the players see.

**Why this priority**: If any incidental action can silently change the player-facing map, players may see content they should not (e.g., the next encounter map is briefly revealed when the master clicks a tab). The combobox must be the only intentional gate.

**Independent Test**: Open a project with two maps. Select map A in the "Players see:" combobox. Click on map B's tab in the central editing area. Confirm that the player window and Player Preview still show map A. Then add a third map: confirm the player view remains on map A.

**Acceptance Scenarios**:

1. **Given** the player-facing map is set to map A via the combobox, **When** the master clicks a different map tab in the central editing area, **Then** the player window and Player Preview continue showing map A unchanged
2. **Given** the player-facing map is set to map A via the combobox, **When** a new map is added to the project, **Then** the player window and Player Preview continue showing map A unchanged
3. **Given** the player-facing map is set to map A via the combobox, **When** the master drags or places a player token on the master map, **Then** the player window and Player Preview continue showing the same map (map A)
4. **Given** the player-facing map is set to map A and a project is saved, **When** the project is reopened, **Then** the "Players see:" combobox restores to map A and the player window shows map A without the master needing to re-select it

---

### User Story 2 — Graceful Handling When the Player Map Is Removed (Priority: P2)

The master removes a map from the project that is currently selected in the "Players see:" combobox. The app handles this edge case gracefully — the player view does not crash or show a stale frame.

**Why this priority**: Removing the currently displayed map is the one scenario where the combobox selection must change involuntarily. The behaviour must be explicit and predictable.

**Independent Test**: Select map A in the combobox. Remove map A from the project. Observe that the "Players see:" combobox resets to "None" (or the first available map) and that the player window and Player Preview update accordingly without error.

**Acceptance Scenarios**:

1. **Given** the player-facing map is set to map A, **When** map A is removed from the project, **Then** the "Players see:" combobox resets to an explicit "None" (no map displayed) or to the first remaining map if one exists, and the player window reflects that change
2. **Given** only one map exists and is the player-facing map, **When** that map is removed, **Then** the player window shows a blank/empty state; no error is thrown
3. **Given** the player-facing map is set to map B and map A (not map B) is removed, **When** the removal is confirmed, **Then** the player window and combobox remain on map B unchanged

---

### Edge Cases

- What if the combobox has no maps? → It shows a placeholder "None" entry; the player window displays a blank state; no crash occurs.
- What if a project is loaded that has no `player_map_index` stored (e.g., an older file format)? → The combobox defaults to "None" and the player window shows a blank state.
- What if the master opens a new project (File → New) while the player window is active? → The player window resets to blank; the combobox resets to "None"; the player window does not retain the previous map.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The map shown in the player window MUST change ONLY when the master explicitly changes the "Players see:" combobox selection; no other in-app action may change the player-facing map
- **FR-002**: The map shown in the Player Preview MUST be identical to the map in the player window at all times; any change to the player window view MUST be reflected immediately in the preview
- **FR-003**: Switching the active map tab in the central editing area MUST NOT affect the "Players see:" combobox selection or the player window display
- **FR-004**: Adding a new map to the project MUST NOT change the "Players see:" combobox selection or the player window display
- **FR-005**: When the map currently selected in "Players see:" is removed from the project, the combobox MUST reset to "None" (no map) if no other maps exist, or to the first remaining map if at least one map exists, and the player window MUST update accordingly
- **FR-006**: When a project is loaded, the "Players see:" combobox MUST restore to the `player_map_index` stored in the project file; if that index is absent or invalid, the combobox defaults to "None"
- **FR-007**: When File → New clears the project, the "Players see:" combobox MUST reset to "None" and the player window MUST show a blank state

### Key Entities

- **PlayerFacingMap**: The single map selection that determines what the player window and Player Preview display; authoritative source is `Session.player_map_index`; the only permitted writer is the "Players see:" combobox handler (plus the forced reset on map removal and project load/clear)

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: In a session with three maps, the master can switch between all three editing tabs without the player window ever changing from its combobox-selected map — 0 unintended player-view changes across all tab-switch actions
- **SC-002**: Adding five maps to a project in sequence results in 0 unintended changes to the player-facing map if the master did not touch the combobox
- **SC-003**: After a save-close-reopen cycle, the "Players see:" combobox and player window restore to the same map that was selected before closing — verified for 100% of project load operations

## Assumptions

- The "Players see:" combobox is the existing `PlayersSeeCombo` OptionButton introduced in feature 004; this feature restricts its callers, not its UI
- `Session.player_map_index` is the authoritative field for the player-facing map; `Session.set_player_map()` is the only method that should change it outside of explicit project lifecycle events (load, clear)
- A "None" state (player_map_index = -1) is a valid permanent state — it is not automatically resolved by picking the first map
- The player window is a separate OS window driven by `Session.player_map_changed`; this signal must only be emitted when the combobox selection changes or when an explicit project lifecycle event occurs
- The master's active editing tab (`master_map_index`) and the player-facing map (`player_map_index`) are already independent fields after feature 004; this feature enforces that independence at the call-site level

# Feature Specification: Fix Player Token Removal from All Maps

**Feature Branch**: `006-fix-remove-player-tokens`  
**Created**: 2026-06-14  
**Status**: Draft  
**Input**: User description: "Bug fixing required. When a player is removed, its token must be removed from all maps and every map must be redrawn."

## User Scenarios & Testing *(mandatory)*

### User Story 1 — Removed Player's Token Disappears from All Visible Maps (Priority: P1)

When the master removes a player from the session roster, that player's token should immediately disappear from every map view that is currently displaying it — both the master's editing view and the player-facing window.

**Why this priority**: Core correctness bug. A removed player's token lingering on the map is visually misleading and causes confusion about who is in the session.

**Independent Test**: Open a session with two maps. Place a player token on both maps. Remove the player from the roster. Verify that the token disappears from whichever map is currently displayed in both the master window and the player window.

**Acceptance Scenarios**:

1. **Given** a player has a token placed on the currently-visible map, **When** that player is removed from the session, **Then** the token is removed from the map view immediately without requiring a reload.
2. **Given** a player has tokens on multiple maps, **When** that player is removed, **Then** tokens are no longer shown on any map when those maps are loaded or are currently visible.
3. **Given** no players have tokens on the current map, **When** any player is removed, **Then** the map view is unaffected and shows no errors.

---

### Edge Cases

- What happens when the removed player is currently being dragged? The drag should cancel cleanly and the token removed.
- What if the player was removed from a map where they have no token? No visible change, no error.
- What if the session has no maps loaded? Removal succeeds silently.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The master window's map view MUST remove the visual token of a deleted player immediately upon deletion.
- **FR-002**: The player window's map view MUST remove the visual token of a deleted player immediately upon deletion.
- **FR-003**: If the deleted player's token is not present on the currently visible map, the view MUST remain unchanged (no crash, no redraw artifact).
- **FR-004**: If the deleted player was being actively dragged at the moment of deletion, the drag state MUST be cleaned up without error.
- **FR-005**: The removal MUST NOT affect the tokens of other players on the same map.

### Key Entities *(include if feature involves data)*

- **PlayerData**: Represents a player in the session; holds token appearance and per-map positions. Removal is initiated via `Session.remove_player()`.
- **TokenNode**: Visual scene node child of `MapView._token_layer`; references the `PlayerData` it represents via its `data` property.
- **MapView**: Rendering component used by both master and player windows; subscribes to Session signals to keep its display in sync.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: After a player is removed, their token is no longer visible on any map within the same frame — no lingering ghost tokens.
- **SC-002**: Removing a player while their token is on screen produces zero error log entries.
- **SC-003**: All other player tokens and map elements remain visually correct after any player removal.

## Assumptions

- Both the master window and the player window each contain their own `MapView` instance; the fix applies uniformly to all `MapView` instances.
- `Session.player_removed` signal already exists and is emitted correctly; only the subscriber (MapView) is missing.
- The `TokenNode` scene stores a reference to its `PlayerData` in a `data` property, which is the identity key used to locate the correct node to remove.
- Token position data (`PlayerData.positions`) is already cleaned up by the caller of `Session.remove_player()` or is irrelevant after removal; this spec does not cover persisting positional data on deletion.

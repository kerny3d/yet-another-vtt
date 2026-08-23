# Feature Specification: Temporary Ping Marker on the Player Map

**Feature Branch**: `013-ping-marker`
**Created**: 2026-08-23
**Status**: Draft
**Input**: User description: "Il master fa un breve click su un punto della sua mappa e sul display dei giocatori appare per ~4s un semplice marker geometrico (ping) in quel punto, poi svanisce. Serve per indicare velocemente una posizione."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Master pings a location for the players (Priority: P1)

As the master, I can click a point on my map and have a simple marker appear at that
point on the players' display for a few seconds, so I can quickly indicate a
position (e.g. confirming where a player said their character is).

**Why this priority**: This is the entire feature — a fast, transient "look here"
pointer during play.

**Independent Test**: Activate the Ping tool, click a point on the master map, and
confirm a marker appears at the corresponding point on the Player Display and
fades away after about 4 seconds.

**Acceptance Scenarios**:

1. **Given** the Ping tool is active, **When** the master clicks a point on the map,
   **Then** a geometric marker appears centered on the corresponding map point on
   the Player Display and fades out after about 4 seconds.
2. **Given** a marker is fading, **When** the master clicks again elsewhere, **Then**
   a second independent marker appears and fades on its own timer (multiple markers
   can coexist).
3. **Given** the marker is shown, **When** it is over fog-covered cells, **Then** it
   is drawn on top of everything (including the fog) and reveals nothing — it is a
   purely visual, temporary indicator.
4. **Given** the master pings, **When** the master looks at the preview and editing
   view, **Then** the same marker appears there too, so the master sees what the
   players saw.

---

### User Story 2 - Ping does not disturb normal map interaction (Priority: P1)

As the master, activating pinging must not interfere with my normal left-click
actions (dragging tokens, painting fog) or right-click pan; it is a distinct,
opt-in mode.

**Why this priority**: The master's left/right click are already assigned; pinging
must not hijack them or the tool becomes disruptive.

**Independent Test**: With the Ping tool inactive, click behaves as normal
(token drag / fog). Activate the Ping tool; clicks now ping. Deactivate; behavior
returns to normal.

**Acceptance Scenarios**:

1. **Given** the Ping tool is inactive, **When** the master clicks the map, **Then**
   the click performs its normal action (token drag or the active fog tool) and no
   marker appears.
2. **Given** the Ping tool is active, **When** the master clicks the map, **Then** a
   marker is pinged and no token is dragged / no fog is painted by that click.
3. **Given** the Ping tool is active, **When** the master right-clicks, **Then**
   panning still works as usual.

---

### Edge Cases

- **Pinged point outside the players' visible region**: the marker is placed at the
  map point, so it is only visible on the Player Display if that point is within the
  region the players currently see (consistent with the master framing what players
  see); no error occurs.
- **Rotation / physical scale / pan active**: the marker is anchored to the map
  point, so it appears at the correct place under any rotation, physical scale, or
  pan of the player view (it moves with the map, not the screen pixels).
- **No player-facing map set**: pinging on the master map produces no player-side
  marker (nothing to place it on); no error.
- **Rapid repeated pinging**: many markers may briefly coexist, each fading on its
  own timer, without blocking input.
- **Map or project change while a marker is visible**: transient markers are cleared
  (they are never persisted and do not carry across maps).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The master MUST be able to activate a dedicated "Ping" tool from the
  master toolbar (alongside the existing fog tools).
- **FR-002**: While the Ping tool is active, a single click on the master map MUST
  place a temporary marker at the clicked map point and MUST NOT trigger token
  dragging or fog painting.
- **FR-003**: While the Ping tool is inactive, clicks MUST behave exactly as before
  (token drag / active fog tool); right-click pan MUST work regardless of the Ping
  tool state.
- **FR-004**: The marker MUST appear centered on the corresponding map point on the
  Player Display and MUST fade out after about 4 seconds.
- **FR-005**: The marker MUST be a fixed, predefined geometric shape (e.g. a bright
  circle); it is not selectable, not configurable, and not an image in this version.
- **FR-006**: The marker MUST be anchored to the map point, so it renders at the
  correct location under the player view's pan, physical scale, and rotation.
- **FR-007**: The marker MUST be drawn above everything, including the fog of war,
  and MUST NOT interact with or reveal the fog.
- **FR-008**: The same marker MUST also appear on the master's preview and editing
  views so the master sees what the players saw.
- **FR-009**: Multiple markers MUST be able to coexist, each fading on its own timer.
- **FR-010**: Markers MUST be ephemeral — never saved in the project and not carried
  across map changes.
- **FR-011**: The feature MUST apply on all maps (combat and ambient).

### Key Entities *(include if feature involves data)*

- **Ping marker (transient)**: a momentary visual indicator at a normalized map
  position, with its own fade lifetime. Not persisted, not tied to a cell, carries
  no data beyond its position and remaining lifetime.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: With the Ping tool active, a click produces a marker on the Player
  Display at the matching map point within a fraction of a second.
- **SC-002**: The marker fully fades and disappears about 4 seconds after it appears.
- **SC-003**: The marker appears at the correct map location under any combination of
  pan, physical scale, and rotation of the player view.
- **SC-004**: With the Ping tool inactive, no click ever produces a marker, and token
  drag / fog / pan behave exactly as before.
- **SC-005**: Rapidly placing several markers never blocks other master interactions,
  and each marker fades independently.
- **SC-006**: No marker is ever written to a saved project.

## Assumptions

- Fade duration is about 4 seconds.
- Activation is via a dedicated "Ping" toolbar button (an always-available modifier
  such as Ctrl+click is an acceptable alternative to be decided at planning).
- The marker appears at the exact clicked point (not snapped to a cell center).
- The marker's shape and color are fixed and chosen for good visibility (e.g. a
  bright circle, possibly with a brief pulse), consistent on all surfaces.
- The marker builds on the existing player-facing rendering (pan/scale/rotation from
  features 007/008/011); it is anchored in normalized map coordinates so all
  surfaces place it consistently.

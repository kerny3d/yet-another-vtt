# Feature Specification: Godot Engine VTT Application

**Feature Branch**: `001-godot-vtt-app`
**Created**: 2026-04-26
**Status**: Draft
**Input**: User description: "Write a virtual table top application with Godot Engine..."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Master Controls Fog of War (Priority: P1)

The master (game master / dungeon master) opens the application on their monitor.
They load a map image and see it displayed with a grid overlay. They paint fog of
war over unexplored areas. The master sees the fog as a semi-transparent colored
overlay (so the map is still visible underneath). Players looking at the projector
see the same areas covered by a fully opaque gray fog — they cannot see what is
hidden beneath.

As gameplay progresses the master erases fog to reveal explored areas. The
player window updates to show the newly revealed regions.

**Why this priority**: Fog of war is the primary gameplay mechanic that
differentiates a digital VTT from a paper map. Without it, the application
has no core value.

**Independent Test**: Load a map, paint fog over half the grid, confirm master
sees transparent overlay and player window shows opaque gray for the same cells.
Erase some fog and confirm both windows update correctly.

**Acceptance Scenarios**:

1. **Given** a map is loaded, **When** the master paints fog over a grid cell,
   **Then** the master window shows that cell with a semi-transparent colored overlay
   and the player window shows it as fully opaque gray.
2. **Given** fog covers a cell, **When** the master erases fog from that cell,
   **Then** both windows update to show the map underneath within 1 second.
3. **Given** the master pans/zooms the map, **When** the map moves,
   **Then** the fog layer moves in lockstep with the map.

---

### User Story 2 - Players View the Projected Table (Priority: P1)

The player window is sent to a laser projector that displays the map face-up on
the physical table. Players see the map, their character tokens (custom icons),
and the fog of war (opaque gray). When the master moves the map or reveals fog,
the player window updates live.

The master can preview the player window from the master interface and control
the zoom level of the projected image. Fine-tuning controls allow the master to
calibrate the projector so that the map grid squares measure exactly 1 inch × 1 inch
on the physical table surface.

**Why this priority**: The player window is the physical output — without it
the application cannot be used at the table.

**Independent Test**: With two displays configured, open the application and
confirm a map appears on the secondary display with grid, tokens, and fog.
Adjust zoom calibration and measure grid squares with a ruler.

**Acceptance Scenarios**:

1. **Given** the application is running with a secondary display, **When** a map
   is loaded and sent to the player window, **Then** the map appears on the
   secondary display with grid and any active fog.
2. **Given** the projector calibration panel is open, **When** the master adjusts
   the zoom/scale fine-tuning controls, **Then** the player window updates
   in real time so grid squares can be measured with a ruler.
3. **Given** calibration is set, **When** the master switches to a different map,
   **Then** the calibration settings are preserved for the session.
4. **Given** the player window is active, **When** [NEEDS CLARIFICATION: how
   do players control zoom on a projector table — is zoom controlled exclusively
   by the master, or is there a shared input device at the table?], **Then**
   the map zooms accordingly.

---

### User Story 3 - Master Organizes Maps as Tabs (Priority: P2)

The master prepares a session by loading multiple maps — one per location or
quest segment. Maps are organized in a tab bar similar to browser tabs. The master
can add, reorder, and name tabs. During play, switching to a different tab sends
that map to the player window. Each map retains its own independent fog state.

**Why this priority**: Without multi-map support the master must restart the
application or lose fog state between locations.

**Independent Test**: Load three map images into separate tabs, paint different
fog patterns on each, switch between tabs, and confirm each map shows its own
fog state on both windows.

**Acceptance Scenarios**:

1. **Given** the master has loaded multiple maps, **When** they click a different
   tab, **Then** the player window switches to that map (with its own fog state)
   within 2 seconds.
2. **Given** multiple maps are loaded, **When** the master reorders tabs by
   dragging, **Then** the tab order updates accordingly.
3. **Given** the master is on map A with fog state X, **When** they switch to
   map B and back to map A, **Then** map A still shows fog state X (fog is
   preserved per map).

---

### User Story 4 - Master Plays Ambient Audio (Priority: P3)

The master has access to an audio panel with categorized ambient sound tracks:
rain, street crowd, forest, combat, and background music. Each track has an
independent volume slider (basic audio mixer). The master can start and stop
individual tracks and blend multiple tracks simultaneously. Audio plays through
the master machine's audio output.

**Why this priority**: Audio enhances immersion but the application remains
usable without it.

**Independent Test**: Open the audio panel, start the rain and forest tracks
simultaneously, adjust their volumes, then stop one. Confirm both tracks play
simultaneously with independent volume control.

**Acceptance Scenarios**:

1. **Given** the audio panel is open, **When** the master activates the rain
   track, **Then** rain ambient sound begins playing within 1 second.
2. **Given** two tracks are playing, **When** the master adjusts the volume
   slider for one track, **Then** only that track's volume changes.
3. **Given** a track is playing, **When** the master deactivates it,
   **Then** the sound stops within 1 second.
4. **Given** background music is playing, **When** the master starts a combat
   ambient track, **Then** both play simultaneously and are independently
   controllable.

---

### User Story 5 - Player Tokens Follow the Map (Priority: P2)

The master assigns a custom icon to each player character. Tokens appear on
the map at their current grid position. When the master pans or zooms the map,
all tokens move with it so their relative positions on the map are preserved.
The master can reposition tokens by dragging them on the master view.

**Why this priority**: Without visible tokens, players cannot orient themselves
on the projected map.

**Independent Test**: Assign icons to two players, place them on the map, pan
the map on the master window, confirm both tokens move with the map on both
the master and player windows.

**Acceptance Scenarios**:

1. **Given** tokens are placed on the map, **When** the master pans the map,
   **Then** all tokens move in lockstep with the map background on both windows.
2. **Given** a token is on the map, **When** the master drags it to a new
   grid cell, **Then** the token moves to that cell on both windows.
3. **Given** fog is painted over a token's position, **When** viewed on the
   player window, **Then** [NEEDS CLARIFICATION: should tokens be hidden by fog
   on the player window, or always visible above the fog?].

---

### Edge Cases

- What happens when a map image fails to load (corrupt file, unsupported format)?
- How does the application behave if the secondary display (projector) is disconnected
  mid-session?
- What happens to fog state if the application closes unexpectedly?
- Can the master undo a fog paint/erase action?
- What is the maximum number of maps (tabs) supported?
- What happens if a player token is dragged onto a fog-covered cell?

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The application MUST open two separate windows: a master window
  (primary display) and a player window (secondary display / projector output).
- **FR-002**: Each map MUST display a configurable grid overlay aligned to the
  map image.
- **FR-003**: The master window MUST display a fog-of-war layer above the map
  as a semi-transparent colored overlay; the player window MUST display the same
  fog layer as fully opaque gray.
- **FR-004**: The master MUST be able to paint and erase fog of war on individual
  grid cells (or regions).
- **FR-005**: Player tokens with custom icons MUST be placeable on the map and
  MUST move in lockstep when the master pans or zooms the map.
- **FR-006**: The master MUST be able to drag tokens to reposition them on the map.
- **FR-007**: The application MUST support at least 5 categorized ambient audio
  tracks: rain, street crowd, forest sounds, combat sounds, and background music.
- **FR-008**: Each audio track MUST have an independent volume control (audio mixer).
- **FR-009**: Multiple audio tracks MUST be playable simultaneously.
- **FR-010**: The master MUST be able to organize maps in named tabs, analogous
  to browser tabs.
- **FR-011**: Switching the active map tab MUST update the player window to the
  newly selected map.
- **FR-012**: Each map MUST maintain its own independent fog-of-war state when
  switching between tabs.
- **FR-013**: The master MUST have a projector calibration panel that controls
  the zoom/scale of the player window output.
- **FR-014**: The calibration controls MUST allow fine-grained adjustment so that
  the grid squares on the physical table surface measure 1 inch × 1 inch.
- **FR-015**: The master window MUST include a preview area showing what the
  player window currently displays.

### Key Entities

- **Session**: The active application state including all loaded maps, fog states,
  token positions, and audio settings.
- **Map**: A loaded image with an associated grid configuration, fog-of-war state,
  and a set of placed tokens. Belongs to a tab.
- **MapTab**: A named entry in the tab bar pointing to one Map. Tabs are ordered
  and switchable.
- **FogLayer**: Per-map data structure recording which grid cells are fogged,
  partially fogged, or revealed.
- **Token**: A player character marker with a custom icon and a grid position
  on a specific Map.
- **AudioTrack**: A categorized ambient sound (type, loop state, current volume,
  play/stop state).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: The master can paint or erase fog on any grid cell and both windows
  reflect the change within 1 second.
- **SC-002**: Switching between map tabs completes and the player window shows the
  new map within 2 seconds.
- **SC-003**: All 5 ambient audio categories play without audible gaps or latency
  when activated.
- **SC-004**: The projector calibration panel allows the master to achieve a
  physical grid size of 1 inch × 1 inch (±3mm tolerance on a typical 24"–40"
  projection surface).
- **SC-005**: Panning or zooming the map on the master window updates the player
  window within 1 second.
- **SC-006**: A complete session (multiple maps, tokens, fog, audio) can run for
  4+ hours without application crashes or memory degradation.
- **SC-007**: A new user (master) can load a map and set up fog of war without
  consulting documentation, within 10 minutes of first use.

## Assumptions

- The application runs on a single machine; the master and player windows are
  both local outputs (no network multiplayer between devices).
- The player window is a second monitor/projector output recognized by the OS;
  the application assigns the player window to the secondary display.
- Map images are pre-existing image files (PNG, JPG) loaded from disk; the
  application does not include a map drawing tool.
- Ambient audio tracks are pre-recorded samples bundled with the application;
  "synthesized" refers to looping/mixing pre-recorded samples, not procedural
  audio synthesis.
- Player characters do not have their own digital devices at the table; all
  player interaction is through the physical projected surface.
- Fog-of-war state and session data are held in memory; persistence to disk
  (save/load session) is out of scope for this version.
- The grid is a uniform square grid; hexagonal grids are out of scope for v1.
- The number of player tokens per session is ≤10 (typical tabletop party size).
- Undo/redo for fog painting is desirable but not required for v1.

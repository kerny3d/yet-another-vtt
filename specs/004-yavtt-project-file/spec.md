# Feature Specification: YAVTT Project File and UI Reorganization

**Feature Branch**: `004-yavtt-project-file`
**Created**: 2026-04-28
**Status**: Draft
**Input**: User description: "Save a project file for the app (.yavtt ZIP), with full session data and a reorganized master UI."

## User Scenarios & Testing *(mandatory)*

### User Story 1 — Save and Load a Session as a Project File (Priority: P1) 🎯 MVP

The master prepares a session with maps, audio tracks, token images, fog states, and grid configurations, then saves everything to a single `.yavtt` file. Later — on a different machine or after closing the app — the master opens that file and the session is fully restored: every map, every fog cell, every token position, every grid setting, exactly as left.

**Why this priority**: Without a project file, all work is lost when the app closes. This is the foundation that makes the tool usable for recurring campaigns.

**Independent Test**: Create a session with at least two maps (each with different fog and grid settings), save to `.yavtt`, close and reopen the app, open the file — all maps, fog states, grid configs, and player data are exactly as saved.

**Acceptance Scenarios**:

1. **Given** an active session with at least one map, audio tracks, and fog painted on some cells, **When** the master saves the project (File → Save / Ctrl+S), **Then** a `.yavtt` file is written to the chosen path containing all session data
2. **Given** a saved `.yavtt` file, **When** the master opens it (File → Open / Ctrl+O), **Then** the session is restored with all maps, fog states, grid configurations, player list, and token positions intact
3. **Given** a `.yavtt` file that references a map image, **When** the file is opened on a machine that does not have the original image on disk, **Then** the map still loads correctly (the image is bundled inside the file)
4. **Given** the master has unsaved changes, **When** they try to close or open a new project, **Then** the app prompts to save before proceeding
5. **Given** a corrupted or unrecognised file, **When** the master opens it, **Then** an informative error is shown and the current session is unaffected

---

### User Story 2 — Player Management (Priority: P2)

The master maintains a list of named players for the session. Each player is assigned a token image and has a position on each map. This list persists inside the project file.

**Why this priority**: Knowing which token belongs to which player, and where each player is on each map, is essential for running a session. Without this, tokens have no identity.

**Independent Test**: Add two players with names and assigned tokens, place them on different maps, save the project, reopen it — both players appear with the correct tokens and positions restored.

**Acceptance Scenarios**:

1. **Given** the player management panel is open, **When** the master adds a player with a name and assigns a token image, **Then** the player appears in the session's player list and their token appears on the current map at a default position
2. **Given** a player is placed on map A, **When** the master switches to map B, **Then** the player's token does not appear on map B unless the master explicitly places them there
3. **Given** the project is saved and reopened, **When** the master checks the player list, **Then** each player's assigned token and their last known position on every map are restored
4. **Given** a player is removed from the list, **When** the master confirms removal, **Then** the player's token disappears from all maps

---

### User Story 3 — Reorganized Master UI (Priority: P3)

The master interface is restructured around four zones: a top toolbar for global controls, a central editing area with Chrome-style map tabs, a left panel for project asset management, a top-right panel with audio and grid settings as always-visible tabs, and a bottom-right panel showing the live player view.

**Why this priority**: The current layout mixes editing and presentation concerns. The reorganized layout separates "master controls" from "player view" and makes the grid settings accessible without interrupting workflow.

**Independent Test**: Launch the app — observe the five zones are present and functional. Adjust grid settings in the right panel while panning the master map; settings respond live without any dialog.

**Acceptance Scenarios**:

1. **Given** the app is open with a project, **When** the master looks at the top toolbar, **Then** they see: a combo box listing all maps in the project (labelled "Players see:"), a fog paint single-cell tool, a fog paint area tool, an erase single-cell tool, and an erase area tool
2. **Given** multiple maps are in the project, **When** the master clicks a map tab in the central editing area, **Then** the master's editing view switches to that map; the combo box still controls what the player window shows independently
3. **Given** the master selects a different map from the "Players see:" combo box, **When** the selection changes, **Then** the player window updates to show that map immediately without affecting the master's current editing tab
4. **Given** the top-right panel is visible, **When** the master clicks the "Grid" tab, **Then** the grid settings (columns, rows, offset, cell size) are shown as live spinboxes; changing any value updates the master map in real time without closing the panel
5. **Given** the master is panning or zooming the map in the central area, **When** grid settings are visible in the right panel, **Then** the master can interact with both simultaneously — the grid panel does not block the map
6. **Given** the bottom-right panel is visible, **When** fog is painted on the master map, **Then** the player preview updates to reflect the new fog state

---

### User Story 4 — Area Fog Tools (Priority: P4)

In addition to painting single cells, the master can drag to paint or erase fog over a rectangular area in one gesture.

**Why this priority**: Filling large areas cell-by-cell is tedious. Area tools save significant time when revealing or hiding large portions of a map.

**Independent Test**: With an area tool active, drag a rectangle on the master map — all cells within that rectangle are painted or erased in a single gesture.

**Acceptance Scenarios**:

1. **Given** the fog area paint tool is active, **When** the master clicks and drags, **Then** a rectangle is highlighted; on release all fog cells within the rectangle are marked hidden
2. **Given** the fog area erase tool is active, **When** the master clicks and drags, **Then** on release all fog cells within the rectangle are cleared (revealed)
3. **Given** an area tool is active, **When** the master drags outside the map boundaries, **Then** only cells within the map are affected; no error occurs
4. **Given** either area tool is active, **When** the master presses Escape mid-drag, **Then** the operation is cancelled and no cells are changed

---

### Edge Cases

- What happens when a `.yavtt` file is opened and contains a map image in a format the app does not support? → The map tab shows an error label; other maps load normally.
- What if the project file cannot be written (disk full, permission denied)? → An error dialog is shown; the existing session is preserved in memory.
- What if a player's assigned token image file is missing from the project bundle? → The player entry is retained but a placeholder icon is shown; a warning is logged.
- What if the master renames a map while players are positioned on it? → Token positions are preserved; the rename only affects the display name.
- What happens when the master switches the player-facing map while the player window is on a secondary display? → The player window updates immediately regardless of display arrangement.
- What if the master drags a token onto an occupied cell or outside the map? → The drag is cancelled and the token snaps back to its original position; no position data is modified.
- What if a player's replacement token image file cannot be loaded? → A warning is shown; the previous token image is kept; the player entry is not modified.

## Requirements *(mandatory)*

### Functional Requirements

**Project File**

- **FR-001**: The app MUST be able to save a session to a file with the `.yavtt` extension
- **FR-002**: The `.yavtt` file MUST bundle all map images, token images, and audio files referenced in the session
- **FR-003**: The `.yavtt` file MUST include, for every map: the fog of war state (all hidden cells), the grid configuration (columns, rows, offset, cell size), and the display name
- **FR-004**: The `.yavtt` file MUST include the session's player list: each player's name, assigned token image reference, and last known position per map
- **FR-005**: Opening a `.yavtt` file MUST restore the complete session state, including all items in FR-003 and FR-004
- **FR-006**: The app MUST warn the master of unsaved changes before closing the app (File → Exit), opening a new project (File → New), opening an existing file (File → Open), or overwriting an existing file (File → Save when path already exists)
- **FR-007**: If a `.yavtt` file cannot be read or is structurally invalid, the app MUST display an informative error and leave the current session unchanged

**Player Management**

- **FR-008**: The master MUST be able to add a named player and assign a token image from the Players tab in the top-right panel; on creation, the player's token appears on the current map at the first available unoccupied cell starting from (0, 0), scanning left-to-right then top-to-bottom
- **FR-009**: Each player's token MUST be placeable on any map independently; a player may have positions on multiple maps simultaneously or none
- **FR-010**: The master MUST be able to remove a player from the Players tab, which removes their token from all maps
- **FR-011**: The master MUST be able to rename a player from the Players tab without affecting token positions

**Players Panel (Top-Right Panel Tab)**

- **FR-033**: The top-right panel MUST include a "Players" tab listing all players in the project; each row shows the player's name and a thumbnail of their currently assigned token image
- **FR-034**: Each player row in the Players tab MUST include a "Change Token" button; activating it opens a file picker so the master can select a replacement token image
- **FR-035**: When the master changes a player's token via the "Change Token" button, the token image MUST update immediately on the master map (and player window) without requiring a save
- **FR-036**: The Players tab MUST include an "Add Player" button; activating it opens a dialog for the player name and a file picker for the token image
- **FR-037**: The Players tab MUST include a "Remove Player" button (or per-row delete action) with a confirmation prompt
- **FR-041**: Each player row in the Players tab MUST include a "Place on map" button that is visible only when the player has no position on the currently active master map; activating it places the player at the first available unoccupied cell starting from (0, 0), scanning left-to-right then top-to-bottom

**Token Drag Interaction**

- **FR-038**: On the master map, a placed player token is draggable; releasing the drag moves the player's recorded position for the current map to the target grid cell
- **FR-039**: A player token MUST NOT be droppable onto a grid cell already occupied by another player token on the same map; if the target cell is occupied, the drag is cancelled and the token snaps back to its original cell
- **FR-040**: If a drag ends outside the map boundaries, the token MUST snap back to its original cell without modifying any position data

**File Menu Bar**

- **FR-030**: The app MUST include a menu bar at the top of the master window, styled as a standard desktop application (File menu visible at all times)
- **FR-031**: The File menu MUST contain the following items with keyboard shortcuts: New (Ctrl+N), Open… (Ctrl+O), Save (Ctrl+S), Save As… (Ctrl+Shift+S), and Exit
- **FR-032**: Selecting File → Exit MUST trigger the same unsaved-changes warning as File → New and File → Open (per FR-006) before closing the application

**Top Toolbar**

- **FR-012**: The toolbar MUST include a combo box labelled "Players see:" listing all maps in the current project; selecting a map updates the player window to show that map
- **FR-013**: The toolbar MUST include four fog/erase tools: paint single cell, paint area, erase single cell, erase area; only one tool may be active at a time
- **FR-014**: The master MUST be able to switch fog tools without losing the current map view or pan/zoom state

**Map Tabs (Central Area)**

- **FR-015**: Each map in the project MUST be represented as a tab in the central editing area; tabs MUST display the map's name
- **FR-016**: Switching map tabs MUST update the master's editing view without affecting the player-facing map selection (toolbar combo)
- **FR-017**: The master MUST be able to add a new map to the project from the left panel; the new map appears as a tab

**Left Panel**

- **FR-018**: The left panel MUST list all maps currently in the project
- **FR-019**: The master MUST be able to add a map image from the local filesystem to the project via the left panel; the image is bundled into the project on next save
- **FR-020**: The master MUST be able to remove a map from the project via the left panel, with a confirmation prompt

**Top-Right Panel**

- **FR-021**: The top-right panel MUST show an "Audio" tab containing the audio mixer (play/stop/volume per track), an "Add Track" button that opens a file picker, and a per-track "Remove" button
- **FR-042**: Activating "Add Track" opens a file picker defaulting to `<working_dir>/audio/`; the selected file is added to the session and bundled into the project on the next save
- **FR-022**: The top-right panel MUST show a "Grid" tab containing live spinboxes for columns, rows, offset X, offset Y, and cell size; changes apply immediately to the currently active map's grid without requiring a confirm action
- **FR-023**: The grid settings panel MUST remain visible and interactive while the master pans or zooms the map in the central area

**Bottom-Right Panel**

- **FR-024**: The bottom-right panel MUST show a scaled preview of what the player window currently displays: the active player-facing map with fog of war applied
- **FR-025**: The player preview MUST update in real time as fog is painted or erased

**Area Fog Tools**

- **FR-026**: With an area tool active, clicking and dragging on the map MUST highlight a rectangle of cells
- **FR-027**: On releasing an area paint gesture, all cells within the rectangle MUST be marked hidden
- **FR-028**: On releasing an area erase gesture, all cells within the rectangle MUST be revealed
- **FR-029**: Pressing Escape during an area drag MUST cancel the operation without modifying any cells

### Key Entities

- **Project**: The in-memory session and its persisted form; contains a list of maps, a player list, and audio track references
- **Map**: A battle map image with a display name, grid configuration, fog state, and a set of placed tokens
- **Player**: A named participant with an assigned token image and a per-map position record
- **Token**: A visual game piece; linked to one player and positioned at a grid cell on a specific map
- **FogState**: The set of hidden grid cells for a specific map
- **GridConfig**: The grid parameters (columns, rows, offset X, offset Y, cell size in pixels) for a specific map
- **AudioTrack**: An ambient audio file with a label, volume, and playing state; scoped to the project

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A master can close the app, reopen it, load a `.yavtt` file, and resume a session in under 30 seconds with all data intact — no manual reconfiguration required
- **SC-002**: Saving a project with 5 maps (each ~2 MB) completes in under 5 seconds on a standard desktop machine
- **SC-003**: The master can adjust grid settings and see the grid update on the map without opening any dialog — zero additional clicks after switching to the Grid tab
- **SC-004**: Painting fog over a 10×10 cell area requires one drag gesture instead of 100 individual clicks
- **SC-005**: All fog states, grid configs, and player positions for all maps survive a full save-close-reopen cycle with 100% fidelity

## Assumptions

- The `.yavtt` file is a standard ZIP archive with a custom extension; any ZIP-compatible tool can inspect it, but the app is the authoritative reader/writer
- The internal structure of the `.yavtt` archive is: `project.json` (session metadata, player list, map configs), `maps/` (map images), `tokens/` (token images), `audio/` (audio files)
- The project file stores references to audio by filename only; audio files originating from the working directory are copied into the archive on first save
- Auto-save is out of scope for this feature; saving is explicit only (File menu bar or keyboard shortcut)
- The combo box for "Players see:" shows map names as they appear in the tabs; order matches the tab order
- The left panel shows only maps; player management (add, remove, rename, change token) is done through the "Players" tab in the top-right panel; audio tracks are managed through the "Audio" tab in the same panel
- A player can have at most one position per map at any time; placing a player on a map where they already have a position moves them rather than creating a duplicate
- The Chrome-style tabs do not support drag-to-reorder in this version; reordering is done via the left panel
- The feature replaces the existing tab bar widget and side panel layout entirely; the grid config dialog is removed
- The "area fog" rectangle selection is axis-aligned only (no freehand or irregular shapes)

## Clarifications

### Session 2026-04-28

- Q: How does the master access file operations (save, open, new, exit)? → A: A classic Windows-style menu bar at the top of the master window with a File menu containing New (Ctrl+N), Open (Ctrl+O), Save (Ctrl+S), Save As (Ctrl+Shift+S), and Exit.
- Q: Where does the master manage players (add, remove, rename, change token)? → A: A dedicated "Players" tab in the top-right panel (alongside Audio and Grid). The panel lists all players with name, token thumbnail, and a "Change Token" button. Changing the token updates the master map immediately. Adding a player places their token on the current map at position (0, 0).
- Q: How does the master move a placed player token on the master map? → A: Drag the token to a new grid cell. Dragging onto an occupied cell or outside the map cancels the drag and snaps the token back to its original position.
- Q: How does the master place a player on a map where they have no existing position? → A: A "Place on map" button in the Players panel row places them at the first available unoccupied cell from (0, 0). Anti-stacking applies to all placement operations.
- Q: How does the master add audio tracks to a new project? → A: An "Add Track" button in the Audio tab opens a file picker defaulting to the working directory's audio folder; the selected file is added to the session and bundled on save.

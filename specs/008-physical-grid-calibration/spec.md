# Feature Specification: Physical-Scale Grid & Manual Screen Calibration

**Feature Branch**: `008-physical-grid-calibration`
**Created**: 2026-07-13
**Status**: Draft
**Input**: User description: "La finestra del giocatore deve mostrare la griglia a dimensione fisica reale (2,5 cm/cella su mappe da combattimento), con calibrazione manuale per-schermo da parte del master, distinzione tra mappe da combattimento (scala fisica, solo pan) e mappe d'ambiente (fit-to-screen, zoom libero, griglia nascosta), e revisione dello zoom sincronizzato introdotto nella feature 007."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Combat map shown at true physical scale (Priority: P1)

As the master, when I display a combat map on the player screen, its grid cells measure exactly 2.5 cm on that physical screen, so that physical miniatures placed on the screen line up with the grid.

**Why this priority**: This is the core value of the feature — physical miniatures on a horizontal screen only work if the grid matches real-world size. Everything else supports this.

**Independent Test**: Calibrate the player screen, mark a map as a combat map, display it, and measure a grid cell on the physical player screen with a ruler — it reads 2.5 cm regardless of the screen's resolution.

**Acceptance Scenarios**:

1. **Given** the player screen is calibrated and a combat map is selected, **When** the map is shown on the player window, **Then** each grid cell measures 2.5 cm when physically measured on that screen.
2. **Given** a combat map is displayed at physical scale and the map is larger than the screen, **When** the master pans the map, **Then** the player window shows a different portion of the map while cell size stays 2.5 cm.
3. **Given** a combat map is displayed, **When** the master attempts to change the zoom level of the player view, **Then** the physical cell size does not change (zoom that alters physical scale is not available for combat maps).

---

### User Story 2 - Master calibrates a player screen manually (Priority: P1)

As the master, I can calibrate the physical scale of the screen that hosts the player window by comparing an on-screen reference to a real ruler, so the grid is accurate even when the operating system reports an unreliable or missing pixel density.

**Why this priority**: Without reliable calibration, physical scale (US1) cannot be trusted. The two are jointly the MVP.

**Independent Test**: Open the calibration control, display the reference on the player screen, measure it with a real ruler, adjust until the on-screen length matches the real length, save, and confirm the calibration persists after restarting the application.

**Acceptance Scenarios**:

1. **Given** the master opens the calibration control, **When** calibration is started, **Then** the player window shows a reference of a known nominal length that the master can measure with a real ruler.
2. **Given** the reference is displayed, **When** the master adjusts the calibration value, **Then** the on-screen reference length changes accordingly and the master can make it match the real measured length.
3. **Given** the master saves a calibration for the current player screen, **When** the application is restarted, **Then** the same calibration is applied automatically to that screen without re-calibrating.
4. **Given** a screen has been calibrated, **When** the player window is on that screen, **Then** the calibration status is shown to the master as "calibrated".

---

### User Story 3 - Combat vs ambient map types (Priority: P2)

As the master, I can mark each map as a combat map or an ambient (interlude) map, so that combat maps enforce physical scale while ambient maps are shown full-frame to set the scene.

**Why this priority**: The physical-scale behavior is only desirable for combat. Ambient maps (travel, cutscenes, establishing shots) need to show the whole image and are not tied to miniatures. This makes the feature usable in real play, but the physical-scale MVP (US1+US2) can ship first with all maps treated as combat.

**Independent Test**: Set one map to "combat" and another to "ambient"; verify the combat map renders at physical scale with a visible grid and only pans, while the ambient map is fit to the screen with the grid hidden and can be freely zoomed and panned.

**Acceptance Scenarios**:

1. **Given** a newly added map, **When** its type is not explicitly set, **Then** it defaults to "combat".
2. **Given** a map is set to "ambient", **When** it is shown on the player window, **Then** the entire image is scaled to fit the screen and the grid is hidden.
3. **Given** an ambient map is displayed, **When** the master zooms or pans it, **Then** the view changes freely for scenic effect with no physical-scale constraint.
4. **Given** a combat map is displayed, **When** it is shown on the player window, **Then** the grid is visible and rendered at physical scale.
5. **Given** the map type is changed and the project is saved and reopened, **When** the map is loaded, **Then** its type is preserved.

---

### User Story 4 - Master preview mirrors the players' framing (Priority: P2)

As the master, the preview panel shows the same portion of the map that the players currently see, so I can decide what to reveal without looking at the player screen.

**Why this priority**: The preview is the master's control surface for panning combat maps. It is needed for comfortable play but the underlying physical scale (US1) works without it.

**Independent Test**: Display a combat map larger than the player screen, pan it, and confirm the preview panel always frames the same rectangle of the map that is visible on the player window (rescaled to fit the preview panel, not at physical size).

**Acceptance Scenarios**:

1. **Given** a combat map is displayed on the player window, **When** the master views the preview panel, **Then** the preview frames exactly the portion of the map visible on the player window, rescaled to fit the preview.
2. **Given** the master pans the map from the preview, **When** the pan changes, **Then** the preview and the player window move together to the same portion of the map.
3. **Given** the master's own editing view (center panel), **When** the players' view is panned or the player screen changes, **Then** the master editing view is unaffected.

---

### Edge Cases

- **Uncalibrated screen + combat map**: the system uses a default derived from the screen's estimated density and warns the master ("schermo non calibrato: le miniature potrebbero non corrispondere"); the map is still shown.
- **Player window moved to another screen**: the system detects the new screen and applies that screen's saved calibration if present; otherwise it falls back to the estimated default and signals that calibration is needed.
- **Combat map larger than the player screen at physical scale**: only a portion is visible; the master uses pan to choose the visible region.
- **Combat map smaller than the player screen at physical scale**: the map is centered and does not upscale beyond physical scale (empty margins are acceptable).
- **Ambient map**: calibration and physical scale are irrelevant; the grid is hidden even if the map has grid data.
- **Player window spanning multiple screens**: the calibration of the screen currently considered the window's screen is used (single-screen assumption for physical accuracy).
- **Migration of existing projects (from feature 007)**: maps that predate the map-type concept default to "combat".

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The system MUST determine which physical screen currently hosts the player window and detect when the player window moves to a different screen.
- **FR-002**: The system MUST allow the master to manually calibrate the physical scale of the player screen by comparing an on-screen reference of known nominal length against a real-world measurement.
- **FR-003**: The system MUST express calibration as a physical-scale value (pixels per centimetre or equivalent) associated with a specific screen.
- **FR-004**: The system MUST persist calibrations globally at the application level (per machine/screen), independent of any project, and reapply them automatically when the player window is on a previously calibrated screen.
- **FR-005**: The system MUST render the grid of a combat map so that each cell measures exactly 2.5 cm on the physical player screen, based on that screen's calibration.
- **FR-006**: When a combat map is shown on an uncalibrated screen, the system MUST use a default physical scale derived from the screen's estimated density and MUST warn the master that the screen is not calibrated.
- **FR-007**: The system MUST update the rendered grid whenever the player screen changes or its calibration changes.
- **FR-008**: The system MUST let the master classify each map as "combat" or "ambient", MUST default new and pre-existing (untyped) maps to "combat", and MUST persist the map type in the project.
- **FR-009**: For combat maps, the system MUST NOT provide a zoom that alters physical scale on the player window; the visible extent is determined by the player screen size and calibration.
- **FR-010**: For combat maps, the system MUST allow the master to pan the map to select which portion is shown to the players.
- **FR-011**: For ambient maps, the system MUST scale the whole image to fit the player screen, MUST hide the grid, and MUST allow the master to zoom and pan freely for scenic effect.
- **FR-012**: The master preview panel MUST display the same portion of the map that is visible on the player window (rescaled to fit the preview, not at physical size), and MUST stay synchronized as the players' framing changes.
- **FR-013**: Panning performed by the master MUST be reflected simultaneously on both the preview and the player window.
- **FR-014**: The master's own editing view MUST remain independent of the players' view (its own pan/zoom are unaffected by player-view or screen changes).
- **FR-015**: Calibration MUST be an action available only to the master; the player window MUST display the calibration reference only when the master requests it.
- **FR-016**: The system MUST show the master the calibration status (calibrated / not calibrated) of the screen currently hosting the player window.
- **FR-017**: The system MUST provide the map-type selector in the existing "Grid" side-panel tab and the calibration controls (start/stop reference, adjust value, save, status) in the existing "Calibration" side-panel tab.
- **FR-018**: The system MUST revise the existing preview→player zoom synchronization (feature 007) so that free zoom applies only to ambient maps, while combat maps synchronize pan only; physical scale on combat maps is never overridden by that mechanism.

### Key Entities *(include if feature involves data)*

- **Screen Calibration**: the physical-scale value for a specific screen (identified so it can be matched again on later runs), including whether the screen has been explicitly calibrated versus using an estimated default. Stored globally per machine, not per project.
- **Map Type**: a per-map classification, either "combat" (physical-scale grid, pan only, grid visible) or "ambient" (fit-to-screen, free zoom/pan, grid hidden). Stored in the project; defaults to "combat".
- **Player View Framing**: the portion of the current map visible to the players — for combat maps determined by screen size, calibration, and pan position; for ambient maps determined by fit plus free zoom/pan. Shared between the player window and the master preview.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: After calibration, a grid cell on a combat map measured with a physical ruler on the player screen is 2.5 cm ± 1 mm.
- **SC-002**: A calibration performed once for a screen is still in effect after the application is closed and reopened, with no re-calibration required.
- **SC-003**: When the player window is moved between two previously calibrated screens, the correct physical scale is applied for each without master intervention.
- **SC-004**: 100% of newly created maps and of maps from projects predating this feature are treated as combat maps until the master changes their type.
- **SC-005**: For a combat map larger than the player screen, the master can bring any chosen region of the map into the players' view using pan, and the preview always matches the region shown to the players.
- **SC-006**: On a combat map, no master action changes the physical size of grid cells; the only change to the players' view is which portion is visible.
- **SC-007**: The master can complete a first-time screen calibration in under 2 minutes.

## Assumptions

- The player screen used for combat is effectively flat and viewed such that on-screen distance equals physical distance (standard monitor/TV/table screen); projector keystone correction is out of scope.
- A single screen hosts the player window at any given time for the purpose of physical accuracy; multi-screen spanning of the player window is not a supported combat configuration.
- Screen identity for matching a saved calibration is stable enough across runs to reassociate a calibration with the same physical screen in a typical fixed setup.
- The 2.5 cm (1 inch) cell size is the fixed physical target for combat maps in this version; making it configurable is out of scope.
- The existing side-panel tabs "Grid" and "Calibration" are reused as the master's controls; no new top-level UI area is introduced.
- This feature supersedes and revises the preview/player zoom behavior introduced in feature 007; some of that logic will be removed or adapted rather than kept as-is.
- Calibration is a manual, master-driven process; no automatic physical-size detection is assumed to be reliable.

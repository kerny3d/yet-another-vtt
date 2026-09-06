# Feature Specification: Resizable Master Panels, Persisted Layout, Dark Compact Theme

**Feature Branch**: `016-master-ui-layout`
**Created**: 2026-09-06
**Status**: Draft
**Input**: User description: "Migliorare la UI del master: pannelli ridimensionabili con divisori, layout ricordato tra sessioni, tema scuro e compatto. La finestra del giocatore non cambia."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Resize the workspace panels (Priority: P1)

As the master, I can drag dividers between the left map list, the central map, and
the right side panel to resize them to my liking.

**Why this priority**: It is the main gap — panels are currently fixed and cannot be
resized, which is the primary complaint.

**Independent Test**: Drag the divider between the left panel and the center; the
left panel narrows/widens and the map area adjusts. Drag the divider between the
center and the right panel; likewise.

**Acceptance Scenarios**:

1. **Given** the master workspace, **When** the master drags the divider between two
   panels, **Then** the adjacent panels resize accordingly and the central map
   fills the remaining space fluidly.
2. **Given** a panel is dragged toward its edge, **When** it reaches its minimum
   width, **Then** it stops shrinking and remains usable (no collapse to zero).
3. **Given** the window is resized, **When** the layout reflows, **Then** the panels
   and map continue to fill the available space.

---

### User Story 2 - Remember the layout across sessions (Priority: P2)

As the master, the app remembers my panel sizes, the active side-panel tab, and the
window size/position, so reopening it restores my setup.

**Why this priority**: Convenience that makes the resizing worthwhile session over
session; the resizing (US1) is usable without it.

**Independent Test**: Resize the panels, switch to a specific tab, resize the
window; close and reopen the app; confirm sizes, tab, and window geometry are
restored.

**Acceptance Scenarios**:

1. **Given** the master has resized panels and selected a tab, **When** the app is
   closed and reopened, **Then** the panel sizes and active tab are restored.
2. **Given** the master resized/moved the window, **When** the app is reopened,
   **Then** the window size and position are restored.
3. **Given** no saved layout exists (first run), **When** the app opens, **Then**
   sensible default sizes, tab, and window geometry are used.

---

### User Story 3 - Dark, compact theme (Priority: P3)

As the master, the window uses a consistent dark, compact theme so it is pleasant
and space-efficient to work in.

**Why this priority**: Aesthetic polish; the app is fully functional without it.

**Independent Test**: Open the master window and confirm all controls (panels,
buttons, lists, spinboxes, tabs, labels, dialogs) are dark-themed, spacing is
compact but readable, and selected/active elements use a single accent color.

**Acceptance Scenarios**:

1. **Given** the master window, **When** it renders, **Then** all its controls use a
   consistent dark color scheme.
2. **Given** the compact layout, **When** controls are shown, **Then** margins and
   separations are reduced but content stays legible and uncramped.
3. **Given** an active tab or selected tool, **When** shown, **Then** it is
   highlighted with a single sober accent color.

---

### Edge Cases

- **Saved layout invalid for current window/screen** (e.g. saved position off-screen
  or panel size larger than the window): values are clamped to sensible bounds so
  the UI is always usable.
- **Very small window**: minimum panel widths are respected; the map area may become
  small but never negative.
- **Restructuring must not break behavior**: all existing controls and interactions
  (maps, players, enemies, fog, calibration, rotation, ping, preview) keep working.
- **Player window unaffected**: it still shows only the full-screen map.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The master workspace MUST provide draggable dividers that let the
  master resize the left map-list panel, the central map, and the right side panel.
- **FR-002**: Each panel MUST have a sensible minimum width and MUST NOT collapse to
  an unusable size.
- **FR-003**: The layout MUST remain responsive to window resizing (panels and map
  always fill the available space).
- **FR-004**: The app MUST persist and restore the panel divider positions, the
  active side-panel tab, and the master window size/position across sessions.
- **FR-005**: Layout persistence MUST be stored at the application/machine level
  (not in the project file), consistent with screen calibration.
- **FR-006**: On first run (no saved layout), the app MUST use sensible defaults for
  panel sizes, active tab, and window geometry.
- **FR-007**: A restored layout that is invalid for the current window/screen MUST
  be clamped to usable bounds.
- **FR-008**: The master window MUST use a consistent dark theme across all its
  controls (panels, buttons, lists, spinboxes, tabs, labels, dialogs).
- **FR-009**: The layout MUST be compact: reduced margins and separations while
  keeping content legible.
- **FR-010**: Active/selected elements (e.g. the current tab or selected tool) MUST
  be highlighted with a single accent color.
- **FR-011**: The change MUST NOT alter the behavior of existing features or the data
  saved in the project — it is presentation/layout only.
- **FR-012**: The player window MUST remain unchanged (full-screen map only).

### Key Entities *(include if feature involves data)*

- **UI layout state (new, per-machine, transient/config)**: panel divider positions,
  active side-panel tab index, and master window size/position. Stored at the
  application level (like calibration), not in the project.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: The master can resize each panel by dragging a divider, down to a
  minimum width, with the map filling the rest.
- **SC-002**: Panel sizes, active tab, and window geometry are restored after
  closing and reopening the app.
- **SC-003**: An off-screen or oversized saved layout is corrected to a usable state
  on load (no unreachable or collapsed UI).
- **SC-004**: All master controls render in a consistent dark theme with compact
  spacing and a single accent color on active elements.
- **SC-005**: All existing master features work exactly as before the UI change, and
  the player window is visually unchanged.

## Assumptions

- Dividers are draggable split handles with per-panel minimum widths.
- Persistence (divider positions, active tab, window size/position) is stored per
  machine at the application level, with defaults on first run.
- Dark theme with a single accent color and compact spacing; no theme-switching
  option in this version (dark only).
- Only the master window is restyled; the player window is untouched.
- This is a presentation/layout refactor; existing features and project data are
  unchanged.

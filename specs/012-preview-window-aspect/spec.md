# Feature Specification: Faithful Player-Preview Aspect & Resolution Readout

**Feature Branch**: `012-preview-window-aspect`
**Created**: 2026-07-13
**Status**: Draft
**Input**: User description: "Il pannello Player Preview deve rappresentare fedelmente la finestra dei giocatori: stesso aspect ratio (letterbox nel pannello), aggiornato quando la finestra cambia dimensione/schermo, con una piccola etichetta della risoluzione corrente."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Preview matches the player window shape (Priority: P1)

As the master, the Player Preview panel shows the players' view at the same
proportions as their actual window, so what I see in the preview corresponds 1:1
to what the players see, not stretched or cropped differently.

**Why this priority**: The preview is the master's control surface for what the
players see; if its shape differs from the player window, the master
misjudges framing. Faithful proportions are the core value.

**Independent Test**: With the player window at a given aspect ratio (e.g. 16:9),
open the preview and confirm its content area has the same proportions
(letterboxed within the side panel), so the framed region matches the player
window's framing.

**Acceptance Scenarios**:

1. **Given** the player window has a certain aspect ratio, **When** the master
   looks at the Player Preview, **Then** the preview's content area has the same
   aspect ratio, letterboxed within the side panel (empty margins where the panel
   is a different shape).
2. **Given** a map shown to the players, **When** the master compares the preview
   to the player window, **Then** the same region of the map is framed the same
   way in both (allowing for the preview being a smaller scaled copy).

---

### User Story 2 - Preview follows window size/screen changes (Priority: P1)

As the master, when the players' window is resized or moved to a different screen
(changing its aspect ratio), the preview updates its proportions to match, so it
stays a faithful representation.

**Why this priority**: A stale preview shape would misrepresent the players'
view; keeping it in sync is essential to the feature being trustworthy.

**Independent Test**: Resize the player window (or move it to a screen with a
different resolution) and confirm the preview's proportions update accordingly.

**Acceptance Scenarios**:

1. **Given** the preview matches the player window, **When** the player window is
   resized to a different aspect ratio, **Then** the preview updates its content
   area's proportions to match.
2. **Given** the player window is moved to a different screen with a different
   resolution, **When** the change takes effect, **Then** the preview updates to
   the new aspect ratio.

---

### User Story 3 - Resolution readout (Priority: P2)

As the master, I see a small label showing the players' current window resolution
(e.g. "1920×1080") near the preview, for quick reference.

**Why this priority**: A helpful reference, but the faithful proportions (US1/US2)
deliver the main value without it.

**Independent Test**: Read the label near the preview and confirm it shows the
player window's current pixel resolution; resize the window and confirm it
updates.

**Acceptance Scenarios**:

1. **Given** the player window has a known resolution, **When** the master views
   the label near the preview, **Then** it shows that resolution as width×height.
2. **Given** the player window is resized, **When** the change takes effect,
   **Then** the label updates to the new resolution.

---

### Edge Cases

- **Player window not yet available/sized**: the preview uses neutral fallback
  proportions and the label shows a placeholder until the real size is known.
- **Very tall or very wide player windows**: the preview letterboxes accordingly
  (margins on the sides or top/bottom) and never distorts the content.
- **Side panel too small**: the preview scales down to fit while keeping the
  player window's aspect ratio.
- **Physical scale unchanged**: the preview remains a scaled (non-physical)
  representation; matching proportions does not imply matching physical size.
- **Rotation (feature 011)**: when the player-facing map is rotated, the preview
  continues to represent the players' framing faithfully (proportions follow the
  player window; the rotated content is shown as the players see it).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The Player Preview's content area MUST have the same aspect ratio as
  the players' window, letterboxed within the side panel (neutral margins where
  the panel shape differs).
- **FR-002**: The preview MUST update its proportions when the player window's
  size or screen (and thus aspect ratio) changes.
- **FR-003**: The preview MUST remain a scaled, non-physical representation; this
  feature changes proportions and the size readout only, not physical scale.
- **FR-004**: The master MUST see a label showing the player window's current
  resolution as width×height, near the preview.
- **FR-005**: The resolution label MUST update when the player window's resolution
  changes.
- **FR-006**: When the player window size is not yet known, the preview MUST use a
  neutral fallback aspect ratio and the label MUST show a placeholder until the
  real size is available.
- **FR-007**: The feature MUST reuse the already-available player-window size
  information; it MUST NOT introduce new persistent data.
- **FR-008**: The behavior MUST apply on all maps (combat and ambient) and remain
  consistent with map rotation (the preview keeps representing the players'
  framing faithfully).
- **FR-009**: The preview MUST never distort the content to fill the panel; it
  letterboxes instead.

### Key Entities *(include if feature involves data)*

- **Player window size (existing, transient)**: the current pixel width/height of
  the players' window, already tracked in session state. This feature reads it to
  derive the preview's aspect ratio and the resolution label; it stores nothing
  new.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: The preview's content-area aspect ratio equals the player window's
  aspect ratio within a small rounding tolerance, for any window shape.
- **SC-002**: Resizing or rescreening the player window updates the preview's
  proportions without further master action.
- **SC-003**: The resolution label matches the player window's actual current
  resolution and updates on change.
- **SC-004**: The preview content is never stretched/distorted — only letterboxed.
- **SC-005**: No new persisted data is introduced.

## Assumptions

- The resolution label is always visible near the preview.
- If the player window is not yet available/sized, the preview falls back to a
  neutral aspect ratio and the label shows a placeholder until the real size is
  known.
- "Faithful proportions" means matching aspect ratio (a scaled copy), not matching
  physical size — physical size only makes sense on the players' real screen.
- The feature builds on the existing preview framing (features 007/008) and the
  tracked player-window size; it refines fidelity, it does not change what region
  is framed.

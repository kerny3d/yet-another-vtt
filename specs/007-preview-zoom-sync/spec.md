# Feature Specification: Player Preview Zoom Sync

**Feature Branch**: `007-preview-zoom-sync`  
**Created**: 2026-06-14  
**Status**: Draft  
**Input**: User description: "Feature request. The player preview panel must be zoomable with the mouse scroller. The same zoom level must be applied to the player window."

## User Scenarios & Testing *(mandatory)*

### User Story 1 — Master Zooms the Player Preview and the Player Window Follows (Priority: P1)

The game master uses the mouse scroll wheel while hovering over the Player Preview panel (the small map thumbnail visible in the right side panel) to zoom in or out. The player-facing window on the external monitor simultaneously reflects the same zoom level — players immediately see the zoomed view without any additional action from the master.

**Why this priority**: This is the only user story in this feature. It captures the complete interaction as described: zoom input on the preview, synchronized output on the player window.

**Independent Test**: Open a project with a map selected as the player-facing map. Hover over the Player Preview panel and scroll the mouse wheel up. Verify the preview zooms in. Switch focus to the player window and verify it shows the same zoom level. Scroll down to zoom out; verify both views return to a lesser zoom simultaneously.

**Acceptance Scenarios**:

1. **Given** a map is currently shown in the Player Preview, **When** the master scrolls up on the preview, **Then** both the preview and the player window zoom in by the same factor in the same frame.
2. **Given** the preview is zoomed in, **When** the master scrolls down, **Then** both the preview and the player window zoom out identically.
3. **Given** the preview is zoomed to the minimum level, **When** the master scrolls further out, **Then** the zoom stops at the minimum and neither view changes.
4. **Given** the preview is zoomed to the maximum level, **When** the master scrolls further in, **Then** the zoom stops at the maximum and neither view changes.
5. **Given** a new map is selected as the player-facing map, **When** the map loads, **Then** zoom resets to the default fit-to-screen level.

---

### Edge Cases

- What happens when no map is loaded in the preview? Scrolling should be a no-op with no error.
- What if the player window is not open? Zoom state should still update so it is applied when the window opens.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The Player Preview panel MUST respond to mouse scroll wheel input by zooming the preview in or out.
- **FR-002**: The zoom level applied to the Player Preview MUST be immediately reflected in the player window.
- **FR-003**: Zooming MUST be constrained to a minimum and maximum zoom level; scrolling beyond either limit MUST have no effect.
- **FR-004**: When a new map is loaded into the player view, the zoom MUST reset to the default fit-to-screen level.
- **FR-005**: Scroll input on the Player Preview MUST NOT interfere with any other panel or the master's editing map view.
- **FR-006**: The feature MUST work regardless of whether the player window is currently open or minimized.

### Key Entities

- **Zoom Level**: A scalar value representing the current magnification factor applied to the player-facing map; constrained between a minimum and maximum. Shared between the Player Preview and the Player Window.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A single mouse scroll step on the Player Preview produces a visible zoom change in the player window within the same frame — no perceptible delay.
- **SC-002**: Zoom level applied to the preview and the player window are identical — no divergence between the two views at any zoom step.
- **SC-003**: Scrolling beyond the zoom limits produces no change — confirmed by scrolling 10 steps past the limit and verifying the view does not change.

## Assumptions

- The Player Preview panel already renders the same map as the player window; this feature extends it with interactive zoom only.
- The master is the only party who can initiate zoom; the player window remains non-interactive (players cannot zoom independently).
- The default zoom level on map load is the fit-to-viewport scale (the current behavior) — the existing auto-fit serves as the zoom baseline.
- Zoom applies to the entire map view (pan position may shift to keep the map centred or remain at the current anchor point — either is acceptable for this feature).
- The player window is a separate OS window shown on a secondary monitor; it need not be in focus for zoom changes to apply.

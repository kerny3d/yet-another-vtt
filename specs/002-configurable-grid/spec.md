# Feature Specification: Configurable Map Grid

**Feature Branch**: `002-configurable-grid`
**Created**: 2026-04-27
**Status**: Draft

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Set Grid Size by Column and Row Count (Priority: P1)

As a game master preparing a battle map, I want to specify exactly how many columns and rows the grid has, so that the grid matches the printed grid on the map image precisely — regardless of the image pixel dimensions.

**Why this priority**: The most common pain point is that auto-calculated grid size (image width ÷ cell size) rarely matches the actual printed grid on commercially available battle maps. Explicit column/row counts fix this immediately and are required for correct fog-of-war cell alignment.

**Independent Test**: Load a map, set columns to 20 and rows to 15, and verify that exactly 20 vertical lines and 15 horizontal lines appear on the map, with the rightmost and bottommost lines coinciding with the last visible cell boundary.

**Acceptance Scenarios**:

1. **Given** a map is loaded with `grid_columns = 0` and `grid_rows = 0`, **When** the grid is displayed, **Then** the number of columns and rows is automatically derived from the image dimensions divided by the cell size (existing behaviour preserved).
2. **Given** a map is loaded with `grid_columns = 20` and `grid_rows = 15`, **When** the grid is displayed, **Then** exactly 20 columns and 15 rows appear regardless of the image pixel size.
3. **Given** explicit column/row counts are set, **When** the master paints or erases fog on a cell, **Then** the fog cell coordinates align with the visible grid lines.
4. **Given** explicit column/row counts are set, **When** a token is dragged and released, **Then** the token snaps to the centre of the grid cell that matches the visible grid.

---

### User Story 2 - Set Grid Origin Offset (Priority: P2)

As a game master using a commercially produced battle map, I want to define a pixel offset for the grid origin, so that the grid lines align with the printed grid on the image even when that printed grid does not start at the top-left pixel of the image.

**Why this priority**: Many battle maps include decorative borders, titles, or compass roses that push the playable grid inward. Without offset support, it is impossible to align the digital grid with the printed one, making fog-of-war placement wrong and token snap jarring.

**Independent Test**: Load a map with a 30-pixel horizontal and 20-pixel vertical border. Set `grid_offset = (30, 20)`. Verify that all grid lines, fog cells, and token snap positions are shifted by exactly that amount relative to the image origin.

**Acceptance Scenarios**:

1. **Given** `grid_offset = (0, 0)`, **When** the grid is displayed, **Then** the first grid line starts at the image top-left corner (existing behaviour preserved).
2. **Given** `grid_offset = (30, 20)`, **When** the grid is displayed, **Then** the first vertical line appears 30 pixels from the left edge and the first horizontal line appears 20 pixels from the top edge.
3. **Given** a non-zero offset is set, **When** the master paints fog by clicking on a cell, **Then** the fog rectangle is drawn at the offset-adjusted cell position, not at pixel (0, 0)-relative coordinates.
4. **Given** a non-zero offset is set, **When** a token is dragged and released inside the playable grid area, **Then** the token snaps to the nearest grid cell centre as defined by the offset grid origin.
5. **Given** a non-zero offset is set, **When** the player window renders fog, **Then** the fog rectangles align with the same offset so master and player views are consistent.

---

### User Story 3 - Per-Map Configuration Persistence (Priority: P3)

As a game master managing multiple maps in one session, I want each map to remember its own grid configuration (columns, rows, offset) independently, so that switching between tabs restores the correct grid for each map without manual re-entry.

**Why this priority**: The session already stores per-map fog state and zoom level. Grid configuration must follow the same pattern so the master can prepare all maps before the session without re-configuring after each tab switch.

**Independent Test**: Configure map A with `columns=20, rows=15, offset=(30,20)` and map B with `columns=25, rows=18, offset=(0,0)`. Switch tabs several times and verify each map retains its own configuration.

**Acceptance Scenarios**:

1. **Given** two maps with different grid configurations are loaded, **When** the master switches between their tabs, **Then** each map displays its own grid configuration without affecting the other.
2. **Given** a map with a custom offset, **When** the master switches to another map and back, **Then** the offset is restored exactly as configured.

---

### Edge Cases

- What if `grid_columns` or `grid_rows` is set to a value larger than `image_width / cell_px` or `image_height / cell_px`? The grid should draw beyond the image boundary without crashing; extra lines are simply visible outside the image sprite.
- What if `grid_offset` is negative? The grid origin shifts outside the top-left of the image. Lines before the image edge should be clipped by the viewport, not cause errors.
- What if `grid_offset` is larger than the image dimensions? The grid would appear entirely outside the image. This is a valid (if unusual) state; the system must not crash.
- What if a token is dragged to a position with a negative cell coordinate (before the offset origin)? Negative cell coordinates are valid integers; fog and token data must handle them without errors.
- What if `cell_size_px` is 0 or negative? Guard already exists; grid config changes must not bypass this guard.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Each map MUST store an explicit column count (`grid_columns`), an explicit row count (`grid_rows`), and a pixel grid origin offset (`grid_offset_x`, `grid_offset_y`) as part of its configuration.
- **FR-002**: When `grid_columns` is 0, the system MUST automatically calculate the column count from `(image_width - grid_offset_x) / cell_size_px`, rounding up to the nearest integer.
- **FR-003**: When `grid_rows` is 0, the system MUST automatically calculate the row count from `(image_height - grid_offset_y) / cell_size_px`, rounding up to the nearest integer.
- **FR-004**: The grid drawing MUST start at `grid_offset` and draw exactly `grid_columns` vertical lines and `grid_rows` horizontal lines (plus the closing boundary line).
- **FR-005**: Fog-of-war cell rendering MUST apply `grid_offset` so that each fog cell rectangle is positioned at `grid_offset + (cell_col * cell_size_px, cell_row * cell_size_px)`.
- **FR-006**: Fog painting hit-testing MUST apply `grid_offset` when converting a click position to a cell coordinate: `cell_col = floor((click_x - grid_offset_x) / cell_size_px)`.
- **FR-007**: Token snap-to-grid MUST apply `grid_offset` when converting a dragged position to a cell coordinate and when placing a token at a cell position.
- **FR-008**: The player window fog rendering MUST use the same `grid_offset` as the master window so both views are consistent.
- **FR-009**: Grid configuration changes MUST take effect immediately without requiring a map reload.
- **FR-010**: Each map's `grid_columns`, `grid_rows`, and `grid_offset` MUST be independent from other maps in the session.
- **FR-011**: The master window MUST provide a "⚙ Grid" button in the top bar that opens a grid configuration dialog for the currently active map.
- **FR-012**: The grid configuration dialog MUST expose all five parameters: columns (`grid_columns`), rows (`grid_rows`), offset X (`grid_offset_x`), offset Y (`grid_offset_y`), and cell size (`grid_cell_px`), each as an integer spinbox.
- **FR-013**: Each spinbox change in the dialog MUST immediately update the current map's `MapData` and refresh the grid, fog, and token positions in real time — no Confirm step is required.
- **FR-014**: The grid configuration dialog MUST pre-populate all spinboxes with the current map's values each time it is opened.

### Key Entities

- **MapData**: Extended with `grid_columns: int` (0 = auto), `grid_rows: int` (0 = auto), `grid_offset: Vector2` (pixel shift of grid origin). All fields default to 0 / Vector2.ZERO to preserve existing behaviour.
- **GridOverlay**: Rendering component updated to accept explicit column/row counts and an origin offset.
- **FogLayer**: Rendering component updated to apply origin offset when drawing fog cells.
- **MapView**: Coordinator updated to pass grid configuration to GridOverlay and FogLayer, and to apply offset in fog hit-test and token snap calculations.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A master can configure a map's grid (columns, rows, offset) and see the grid update within 1 second — no restart or reload required.
- **SC-002**: After setting a grid offset of (X, Y), 100% of fog cells and token snap positions are offset by exactly (X, Y) pixels relative to the no-offset baseline.
- **SC-003**: Switching between 5 maps with different grid configurations and back restores each map's configuration correctly in 100% of attempts.
- **SC-004**: Setting `grid_columns = 0` and `grid_rows = 0` produces identical grid output to the current auto-calculation behaviour (no regression).
- **SC-005**: Negative or out-of-bounds offset and column/row values do not cause application errors or crashes in any of the tested configurations.
- **SC-006**: Each spinbox change in the grid config dialog produces a visible grid update within 1 frame — no confirm step, no restart.

## Assumptions

- The existing `grid_cell_px` field in `MapData` remains the authoritative cell size; cell_size_px is also exposed in the grid config dialog.
- Cell coordinates remain signed integers (`Vector2i`). Negative coordinates are valid and must not be clamped.
- Fog and token data already stored in the session (from the previous feature) continues to use integer cell coordinates; the offset does not invalidate existing fog or token positions.
- The player window always mirrors the master's current map and grid configuration; there is no separate grid configuration for the player view.
- Grid configuration changes take effect live as the master adjusts spinbox values in the dialog — no explicit Confirm step is required.

## Clarifications

### Session 2026-04-27

- Q: How should the master access and edit the grid configuration? → A: Via a dedicated dialog opened by a "⚙ Grid" button in the master top bar.
- Q: Should the dialog expose all 5 grid parameters (columns, rows, offset_x, offset_y, cell_size_px)? → A: Yes — all 5 parameters are exposed in the dialog.
- Q: Should grid configuration changes apply live (as the master types) or only when the master confirms the dialog? → A: Live — each spinbox change immediately updates the grid, fog, and token positions. (Amended: initial answer was on-confirm; revised to live.)

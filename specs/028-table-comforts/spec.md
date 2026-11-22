# Feature Specification: Table Comforts

**Feature Branch**: `028-table-comforts`
**Created**: 2026-11-22
**Status**: Draft
**Input**: "Nel progetto salva anche la posizione della mappa nella vista del master
così quando riaprirà il progetto si troverà tutto come era prima di chiudere ·
Quando il master posiziona giocatori o nemici spesso li trova posizionati in alto a
sinistra: giusto ma scomodo · Aggiungi un flag ai nemici per renderli invisibili: in
questo modo il master può far apparire nemici solo dopo certi eventi"

## User Scenarios & Testing

### User Story 1 - Reopen the project where it was left (P1)

The master pans and zooms a map in their view, closes the app, reopens the project:
each map is framed as it was, and the players' screen shows the same part of the map
it showed.

**Acceptance Scenarios**:

1. **Given** the master zoomed in on a corner of map A and saved, **When** the project
   is reopened, **Then** map A is shown at that zoom, centred on the same spot.
2. **Given** two maps framed differently, **When** the master switches between them,
   **Then** each comes back framed as the master last left it (not reset to the
   top-left corner).
3. **Given** the players' frame was moved/zoomed, **When** the project is reopened,
   **Then** the players' screen shows the same region.
4. **Given** the master only panned or zoomed (nothing else changed), **When** they
   close the app, **Then** they are not asked about unsaved changes, and the framing
   is still kept for next time.

### User Story 2 - Tokens appear where the master is looking (P1)

"Place" on a player, adding an enemy, or "Place" on an enemy puts the token in the
middle of what the master's view currently shows - or the free spot nearest to it -
instead of the top-left of the map. A clone appears next to the enemy it copies.

**Acceptance Scenarios**:

1. **Given** the master's view shows the bottom-right of a map, **When** they add an
   enemy, **Then** it appears in the middle of that view.
2. **Given** that cell is taken, **Then** the token goes to the nearest free spot
   where its whole footprint fits.
3. **Given** an enemy, **When** it is cloned, **Then** the clone appears next to it.
4. **Given** the view's centre lies outside the map, **Then** the token goes to the
   nearest free spot on the map.

### User Story 3 - Hidden enemies (P1)

An enemy can be hidden: the master still sees it (faded, marked as hidden) and can
move it, but it never appears on the players' screen - fog or no fog - nor on the
master's preview of that screen, until the master shows it. Enemies can be added
already hidden, to prepare an ambush.

**Acceptance Scenarios**:

1. **Given** an enemy, **When** the master toggles its eye in the enemy list, **Then**
   it disappears from the players' screen and the preview, and looks faded on the
   master's view.
2. **Given** a hidden enemy on a cell without fog, **Then** the players still do not
   see it, and dice do not bounce off it.
3. **Given** the master toggles it back, **Then** it appears for the players at once.
4. **Given** the "hidden" option in the add-enemy form, **When** an enemy is added,
   **Then** it starts hidden; clones keep the hidden state of their source.
5. **Given** a saved project, **Then** hidden enemies are still hidden when reopened.

### Edge Cases

- Projects saved before this feature open framed as before (no stored view: the
  usual top-left framing), with every enemy visible.
- A stored view of a map whose image changed size is clamped like any pan.
- No free spot anywhere on the map: the token goes to the map's first cell, as today.
- A hidden enemy that is dead stays hidden.

## Requirements

- **FR-001**: Each map MUST remember the master's framing (zoom and centre) and
  restore it when shown again and when the project is reopened.
- **FR-002**: The players' framing (zoom and centre) MUST be saved with the project.
- **FR-003**: Changing only the framing MUST NOT mark the project as modified; when
  the app is closed with nothing else unsaved, the framing MUST still be kept.
- **FR-004**: Automatic placement MUST target the centre of the master's current view
  and pick the free spot nearest to it that fits the whole footprint; clones MUST
  target their source.
- **FR-005**: Enemies MUST have a hidden flag, toggled from the enemy list and set in
  the add form, saved with the project, copied by clones.
- **FR-006**: Hidden enemies MUST NOT be drawn on the players' screen or the master's
  preview, nor count as miniatures for the dice; on the master's view they MUST be
  drawn faded and marked as hidden.
- **FR-007**: New texts translated (Italian).

## Assumptions

- "Where the master is looking" is the centre of the master's map view.
- FR-003: when the app closes with an open, saved project whose only change is the
  framing, the project file is re-saved quietly with the new framing. A project never
  saved (no file yet) has nowhere to keep it.
- Hidden enemies are a master-side state: the players' screen behaves as if they did
  not exist.

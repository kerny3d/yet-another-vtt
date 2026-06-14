# Feature Specification: Working Directory Asset Loading

**Feature Branch**: `003-working-dir-assets`
**Created**: 2026-04-28
**Status**: Draft
**Input**: User description: "Create a spec about where to find the map images, token file and audio loops. The resources should be loaded from the current directory. The current directory must replicate the structure of assets directory. In current directory we must have an audio folder, a map folder and a tokens folder. If these directory don't exist the app must create them."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Load Maps from Working Directory (Priority: P1)

The master places map image files in a `maps/` folder alongside the application. When the application launches, it automatically discovers and loads all maps found in that folder, making them available as tabs in the master window.

**Why this priority**: Maps are the core content of every session. Without this, the app has no user-provided maps and cannot run a real session.

**Independent Test**: Place one or more image files in a `maps/` folder next to the app, launch the app — each image appears as a named map tab in the master window.

**Acceptance Scenarios**:

1. **Given** a `maps/` folder exists alongside the app with at least one image, **When** the app launches, **Then** each image appears as a named map tab in the master window
2. **Given** the `maps/` folder is empty, **When** the app launches, **Then** no map tabs are created and the app starts without error
3. **Given** no `maps/` folder exists, **When** the app launches, **Then** the folder is created automatically and the app starts without error

---

### User Story 2 - Load Tokens from Working Directory (Priority: P2)

The master places token image files in a `tokens/` folder alongside the application. When adding a token to a session, the token picker opens directly in that folder so images within it are available without navigating elsewhere.

**Why this priority**: Tokens are added mid-session; accessing them quickly from a predictable location reduces friction during play.

**Independent Test**: Place one or more image files in a `tokens/` folder next to the app, open the token picker — the file dialog opens at the `tokens/` folder with those images available.

**Acceptance Scenarios**:

1. **Given** a `tokens/` folder exists alongside the app, **When** the master opens the token picker, **Then** the file dialog opens at the `tokens/` folder
2. **Given** no `tokens/` folder exists, **When** the app launches, **Then** the folder is created automatically
3. **Given** the `tokens/` folder is empty, **When** the master opens the token picker, **Then** the file dialog opens showing an empty folder with no error

---

### User Story 3 - Load Audio Loops from Working Directory (Priority: P3)

The master places audio loop files in an `audio/` folder alongside the application. The audio panel automatically lists all audio files found in that folder as playable ambient tracks.

**Why this priority**: Audio enhances atmosphere but is not essential for core VTT functionality; lower priority than maps and tokens.

**Independent Test**: Place one or more audio files in an `audio/` folder next to the app, launch the app — the files appear as named tracks in the audio panel.

**Acceptance Scenarios**:

1. **Given** an `audio/` folder exists with at least one audio file, **When** the app launches, **Then** each audio file appears as a named track in the audio panel
2. **Given** the `audio/` folder is empty, **When** the app launches, **Then** the audio panel shows no tracks and no error
3. **Given** no `audio/` folder exists, **When** the app launches, **Then** the folder is created automatically

---

### Edge Cases

- What happens when a map image file is corrupted or unreadable? → The app skips that file, continues loading others, and shows a visible error label in place of the map.
- What if the app does not have write permission to create the working-directory folders? → The app starts normally without the missing folders and logs a non-blocking warning.
- What files are discovered? → Only files with supported extensions (png, jpg, jpeg, webp for images; ogg for audio); files with other extensions are silently ignored.
- What if two files share the same base name with different extensions? → Both are loaded; the display name is derived from the full filename including extension.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The app MUST discover map images from a `maps/` subfolder of the working directory
- **FR-002**: The app MUST discover token images from a `tokens/` subfolder of the working directory
- **FR-003**: The app MUST discover audio loop files from an `audio/` subfolder of the working directory
- **FR-004**: On startup, the app MUST automatically create any of the three subfolders (`maps/`, `tokens/`, `audio/`) that do not yet exist
- **FR-005**: Each map file discovered in `maps/` MUST appear as a separate named tab in the master window, using the filename without extension as the tab name
- **FR-006**: Each audio file discovered in `audio/` MUST appear as a named track in the audio panel, using the filename without extension as the track label
- **FR-007**: When the master opens the token file picker, the dialog MUST open at the `tokens/` working-directory subfolder by default
- **FR-008**: Files with unsupported extensions found in the working-directory subfolders MUST be silently ignored
- **FR-009**: If folder creation fails (e.g., permission denied), the app MUST start normally and log a non-blocking warning

### Key Entities

- **Working Directory**: The OS-level folder from which the application is launched; root for all user-provided content
- **Map File**: An image file in `<working-dir>/maps/` representing a battle map; carries a name (filename without extension) and a file path
- **Token File**: An image file in `<working-dir>/tokens/` representing a player token icon
- **Audio File**: An audio loop file in `<working-dir>/audio/` representing an ambient track; carries a label (filename without extension) and a file path

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A master can add a new map to a session by dropping an image file into the `maps/` folder and restarting the app — no in-app configuration required
- **SC-002**: All three working-directory folders exist after the very first launch, even on a machine where the app has never been run before
- **SC-003**: The app starts and reaches the main window without errors when all three folders are empty
- **SC-004**: A master can run a full session using only files from the working-directory folders, with no dependency on embedded test assets

## Assumptions

- The "working directory" is the OS folder containing the application executable (or the project root during development)
- Only the three top-level folders (`maps/`, `tokens/`, `audio/`) are auto-created; subdirectories within them are not required
- The embedded test assets (`res://assets/`) remain in the codebase for development and testing but are no longer loaded at runtime by default
- Supported image formats are those already accepted by the existing file picker: png, jpg, jpeg, webp
- Supported audio format is ogg (the format already used by the existing audio panel)
- Files are loaded in alphabetical order by filename; no custom sort order is required
- Nested subfolders within `maps/`, `tokens/`, or `audio/` are not scanned; only the top-level files in each folder are discovered

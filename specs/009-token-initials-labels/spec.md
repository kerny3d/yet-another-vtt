# Feature Specification: Token Initials on Player Display, Full Names for Master

**Feature Branch**: `009-token-initials-labels`
**Created**: 2026-07-13
**Status**: Draft
**Input**: User description: "I nomi dei giocatori sotto ai token si sovrappongono, soprattutto sul Player Display a scala fisica. Sul Player Display mostrare solo le iniziali dentro al token; sulle viste del master mostrare il nome intero."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Clean player tokens with initials (Priority: P1)

As a player looking at the Player Display, each token shows short initials drawn inside the token instead of a full name below it, so tokens no longer overlap each other or the map's own text and I can still tell which token is mine.

**Why this priority**: This is the reported problem — overlapping name labels make the player-facing table unreadable, especially at physical scale where tokens are small.

**Independent Test**: Place several players with long names close together on the Player Display and confirm no name text overlaps; each token shows legible initials inside it.

**Acceptance Scenarios**:

1. **Given** two players with long names on adjacent cells, **When** the Player Display shows them, **Then** neither token shows an external name label and their initials do not overlap each other or the map text.
2. **Given** a player named with multiple words (e.g. "John Smith"), **When** the token is shown on the Player Display, **Then** it shows the word initials in uppercase (e.g. "JS").
3. **Given** a player named with a single word (e.g. "Roweanna"), **When** the token is shown on the Player Display, **Then** it shows the first two letters in uppercase (e.g. "RO").
4. **Given** a token with a dark fill and a token with a light fill, **When** initials are drawn, **Then** the initials use a contrasting color (light on dark, dark on light) and remain readable in both cases.
5. **Given** tokens rendered at different cell sizes, **When** they are shown, **Then** the initials scale with the token and stay legible.

---

### User Story 2 - Master keeps full names (Priority: P1)

As the master, on my editing view and on the preview panel each token shows the full player name, so I can disambiguate players at a glance even when the players' own display only shows initials.

**Why this priority**: The master needs unambiguous identification to run the session; reducing everything to initials everywhere would lose information where it matters most.

**Independent Test**: With the same players, confirm the master editing view and preview show full names while the Player Display shows only initials.

**Acceptance Scenarios**:

1. **Given** players on the master editing view, **When** it renders, **Then** each token shows the full player name.
2. **Given** the master preview panel mirroring the player map, **When** it renders, **Then** each token shows the full player name (even though the Player Display shows initials for the same tokens).
3. **Given** a player's name is changed, **When** the change is applied, **Then** both the master's full name and the Player Display initials update to reflect the new name.

---

### Edge Cases

- **Empty or whitespace-only name**: the token shows no initials (falls back to color only) rather than blank artifacts; the master shows whatever the name is.
- **Name with more than three words**: initials are capped at three characters (first three word initials).
- **Name starting with non-letter characters / symbols / digits**: initials are derived from the available characters; if no usable letters exist, the token shows no initials (color only).
- **Very long single word**: still reduced to the first two letters on the Player Display.
- **Accented or non-Latin characters**: initials use the name's own characters, uppercased where applicable.
- **Token with an image icon vs colored-disc fallback**: initials are shown on both.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: On the Player Display, each player token MUST show initials drawn inside the token (centered over the disc/icon) and MUST NOT show an external full-name label.
- **FR-002**: On the master editing view and the master preview panel, each player token MUST show the full player name.
- **FR-003**: Initials MUST be derived from the player name at render time and MUST NOT be stored as separate player data.
- **FR-004**: When a name contains multiple words, initials MUST be the uppercase first letters of the words, capped at three characters.
- **FR-005**: When a name is a single word, initials MUST be its first two letters, uppercased.
- **FR-006**: Initials text color MUST contrast with the token color (light text on dark tokens, dark text on light tokens), chosen automatically from the token color's luminance.
- **FR-007**: Initials MUST scale with the token so they remain legible across different cell sizes.
- **FR-008**: Initials MUST be shown on both image-icon tokens and colored-disc (fallback) tokens.
- **FR-009**: The initials-vs-full-name distinction MUST depend on the rendering surface (Player Display vs master views), not on the map type; it applies on both combat and ambient maps.
- **FR-010**: When a player's name changes, the displayed initials (Player Display) and full name (master views) MUST update accordingly.
- **FR-011**: When a name yields no usable letters (empty, whitespace, or symbols only), the token MUST render without initials rather than showing blank or placeholder text.

### Key Entities *(include if feature involves data)*

- **Player token label**: a derived, non-persistent presentation of the existing player name — either the full name (master surfaces) or computed initials (Player Display). No new stored fields.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: With any arrangement of players (including adjacent tokens with long names), the Player Display shows zero overlapping name/initial text.
- **SC-002**: 100% of tokens on the Player Display show initials of at most three characters derived by the stated rules.
- **SC-003**: A viewer can read the initials on a token at the smallest supported combat cell size (~2.5 cm) without zooming.
- **SC-004**: The master's views always show the full name for every token; no master surface is reduced to initials.
- **SC-005**: Initials remain readable (sufficient contrast) for both the darkest and lightest token colors used.

## Assumptions

- On master surfaces the full name is always visible (not only on hover or selection).
- Initials are capped at three characters maximum.
- The full-name label styling on master surfaces can reuse the current name-label presentation; this feature changes where full names appear (master only) and adds in-token initials (Player Display), not the master label's look.
- Existing player color assignment already gives players distinguishable token colors, complementing the initials as a secondary cue.
- "Player Display" refers to the dedicated player-facing window; "master views" refers to the master's central editing map and the side preview panel.

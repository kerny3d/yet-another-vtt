# 042 - The ruler draws the area

Replaces the separate Area menu of 040: Marco tried area and ruler apart and
asked for one tool. The separate version stays on branch
`alt/area-ruler-separate` to compare.

## What the master gets

- **One Ruler tool** in the top bar (key M), exclusive with the fog brushes.
- **Drag from an empty cell**: the line, its length ("4,5 m · 3 caselle")
  and the area of that size centred on the cell - the area of an attack.
- **Drag from a PC or NPC**: the length is measured from the token's edge,
  and the area is its range around its footprint (a 2x2 ogre reaches further
  than a goblin). The token does not move.
- **Lengthening the ruler grows the area**, cell by cell, as it is dragged.
- **Master and players see both**, until Esc; a new drag replaces them. A
  ruler started on a hidden NPC is the master's alone.
- Diagonals as the group plays them (Grid panel, saved with the project):
  every diagonal 3 m by default - the area is a diamond.

## The arrow (043)

The ruler reads as an arrow: a ringed dot where the drag started, a solid
head on the cell it arrives at - which way it goes is clear at a glance, on
the players' screen too.

## Rules

- Not part of the project, not an unsaved change; a new project or removing a
  map takes it away.
- The length sits on the middle of the line, inside the area, so it never
  falls off the players' screen.

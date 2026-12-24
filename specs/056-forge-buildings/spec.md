# Feature Specification: Buildings in Map Forge

**Feature Branch**: `056-forge-buildings`
**Created**: 2026-12-24
**Input**: "In Map Forge bisogna fare l'ambientazione dei villaggi e delle città."
Agreed: roofs only (interiors come with the dungeons), hand tools before a generator.

First of four steps: **buildings (056)**, grounds and boundaries (cobbles, fields,
fences, walls), single objects (well, stalls, carts), then a village generator that
uses all of them. A map is at most 50 x 50 cells (75 m): the heart of a village or
a city quarter, not a whole city.

## Stories

1. **Draw a building (P1)**: with the building tool (H) or a roof in the palette, the
   master drags a rectangle: it follows the grid, shows its size in cells and becomes
   a house when the button is released. Four roofs: thatch, shingles, tiles, slate.
2. **Edit it (P1)**: with the select tool, dragging the house moves it, a corner
   resizes it (the opposite corner stays put), the round handle over it turns it in
   steps of 15 degrees; R turns it by 90. Its properties hold roof, direction and seed.
   Alt while dragging ignores the grid. Everything is undoable.
3. **It belongs to the picture (P1)**: the roof is lit by the map's sun whichever way
   it is turned, and throws its shadow on the ground. The seed decides gable or hipped,
   where the chimney is, and the wear. Snow lies on it in winter, moss grows on it in
   the swamp.

## Edge cases

- The smallest building is one cell per side; a click without dragging draws nothing.
- Trees, bushes and stones keep off buildings, wherever the wood is in the list.
- The ridge runs along the longer side. Small buildings have no chimney.
- Turning a house with one odd side by 90 degrees puts it back on the grid, and four
  quarter turns bring it back exactly where it was.
- Hiding, renaming, reordering, saving: like every other element.

## Assumptions

- No downloads: roofs are drawn by a shader.
- L-shaped houses are two buildings side by side, for now.
- Still behind the `map_forge` flag.

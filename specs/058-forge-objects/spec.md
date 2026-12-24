# Feature Specification: Objects in Map Forge

**Feature Branch**: `058-forge-objects`
**Created**: 2026-12-24
**Input**: third step of villages and cities (see 056, 057): what stands in the squares
and in the yards.

## Stories

1. **Objects (P1)**: with the place tool (L) the master puts down a well, a fountain, a
   market stall, a cart, barrels, crates, a haystack, a woodpile, a statue, a signpost
   or a trough, next to the fires that were already there. The object follows the mouse
   before the click.
2. **Turning (P1)**: R turns it by a quarter, its properties by steps of 15 degrees;
   while placing, R turns the one under the mouse. The light keeps coming from the sun
   and its shadow keeps falling away from it, whichever way it faces.
3. **Lamp posts (P1)**: an object that is also a light, live at the table like the fires.
4. **Variety (P2)**: the seed picks among a few versions and the colour of the cloth.

## Edge cases

- Trees and stones keep off objects. Roofs cover them.
- In winter snow settles on what faces up.

## Assumptions

- No downloads: the objects are carved by `ForgeObjects` and baked by
  `tools/style/bake_objects.gd`.

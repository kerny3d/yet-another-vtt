# Feature Specification: Biomes

**Feature Branch**: `030-biomes`
**Created**: 2026-11-22
**Input**: "Procedi con i biomi." (direction agreed earlier: biomes as variants of
the style, chosen per map, before dungeons and the world).

## Stories

1. **Choose a biome (P1)**: with nothing selected, Map Forge's map properties offer
   a biome - Temperate, Autumn, Winter, Arid, Swamp. The whole map is redrawn in it;
   the drawing itself does not change. Undoable, saved with the drawing.
2. **Each biome is a believable world (P1)**:

   | Biome | Ground | Woods | Water and the rest |
   |---|---|---|---|
   | Autumn | golden meadows | orange, red, yellow crowns (firs stay green) | dry reeds, warm light |
   | Winter | snow | snowy firs only | ice, snowy stones, drifts on rock, cold light |
   | Arid | cracked earth, sand patches | dead trees, dry scrub | muddy pools, warm rock |
   | Swamp | rank grass, mud patches | dark crowns | murky green water, dense reeds |

## Edge cases

- Drawings saved before this feature are temperate; an unknown biome is temperate.
- The sun is the same in every biome, so shadows and relief stay coherent.

## Assumptions

- No downloads: snow and cracked earth are baked textures; seasonal props come from
  the same generators as the temperate ones.
- A biome applies to a whole map (not per area): mixing seasons on one battle map is
  not a use case; a world of biomes is the later "world" step.

# Feature Specification: Village and city generator

**Feature Branch**: `059-forge-town`
**Created**: 2026-12-24
**Input**: last step of villages and cities (see 056-058): "hand tools first, then a
generator".

## Stories

1. **A town in one click (P1)**: a button in Map Forge opens a small panel: village or
   city, how crowded, walled or not, a seed. Generate lines houses along the roads the
   master drew; with no roads it lays them first, with a square where they meet.
2. **Ordinary elements (P1)**: what comes out is made of the same roads, buildings,
   boundaries and objects one draws by hand: each can be moved, changed, deleted. One
   Undo takes the whole town back.
3. **Another one (P1)**: rolling the seed again right after replaces the town just made
   instead of piling a second one on it, as long as nothing was touched meanwhile.
4. **It respects the drawing (P1)**: nothing is built on lakes, rivers, woods, mountains
   or on what is already there.

## Village and city

- Village: thatch and shingles set apart, yards with fences and hedges, vegetable plots,
  fields and groves around, a well on beaten earth; walled means a palisade.
- City: tiles and slate shoulder to shoulder, cobbled streets, a square with a fountain
  or a statue and market stalls, lamp posts; walled means a town wall. Only the two main
  streets go through its gates.

## Edge cases

- A small map gets what fits, down to a couple of houses, and no walls under 14 cells.
- Same drawing, same choices, same seed: same town.

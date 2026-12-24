# Feature Specification: Grounds and boundaries in Map Forge

**Feature Branch**: `057-forge-grounds`
**Created**: 2026-12-24
**Input**: second step of villages and cities (see 056): what lies between the houses,
and what closes them in.

## Stories

1. **Grounds (P1)**: four more areas - cobbles (a square), beaten earth (a yard),
   ploughed field, wheat - and one more stroke, the cobbled street. A field has a
   direction: its rows turn in steps of 15 degrees.
2. **Boundaries (P1)**: with the wall tool (W) the master clicks the corners of a
   fence, a hedge, a palisade or a town wall, on half cells (Alt: anywhere); Enter or
   the right button ends it, clicking the first corner closes it. Its points are then
   dragged, added and removed like any other's.
3. **Openings by themselves (P1)**: wherever a road, street or trail crosses a boundary
   there is an opening as wide as the road, as a bridge appears over a river. In a
   town wall two towers flank it.
4. **One palette per tool (P1)**: with this many things to draw, the palette shows only
   what the current tool draws.

## Edge cases

- A town wall has a tower at every point: adding a point adds a tower.
- Trees and stones keep off boundaries, but a wood inside a walled ring stays.
- Winter puts snow on squares, fields and walls; in winter there is no wheat, only the
  snowed-under field.

## Assumptions

- No downloads: cobbles, furrows and wheat are baked by `tools/style/bake_terrain.gd`.

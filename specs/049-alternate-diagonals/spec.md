# 049 - Diagonals always alternate 1.5 and 3 m

The group plays diagonals alternating 1.5 m and 3 m - the first diagonal step
1.5 m, the second 3 m, and so on; straight steps 1.5 m - always, with no
choice in the interface.

- Ruler, its circle and the area all count this way. A 3 m area from a cell
  covers 21 cells: nearly an octagon.
- The Grid panel no longer offers a rule. A project saved with another rule
  opens alternating all the same.
- The other rules (every diagonal 3 m, every step 1.5 m) stay in the code
  behind the hidden flag `vtt/features/diagonal_rule_choice`, off: switched on
  (project.godot or override.cfg) the Grid panel offers them again and each
  project keeps its own, as in 040.

# 052 - Undo and redo at the table

Ctrl+Z undoes the master's last step, Ctrl+Y (or Ctrl+Shift+Z) redoes it. Two
buttons in the top bar do the same; their tooltip says what would be undone.

- **Undoable**: fog (a brush stroke or an area is one step), PCs and NPCs moved,
  added, cloned or removed, NPCs marked dead or hidden and back (053), maps
  removed.
- **Not undoable**: names, colours, icons, size, map settings and
  added maps; dice, audio, zoom, ruler and area are not edits at all.
- What was removed comes back as it was: same place in the list, same cells,
  same state; a map with its fog, its NPCs and the PCs on it.
- If the step belongs to another map, the master is taken there. The players'
  screen does not move, except that a removed map they were watching returns to
  it - unless another was chosen for them since.
- The last 100 steps are kept while the project is open; saving keeps them,
  opening or starting a project clears them. Undoing is a change to save.
- While typing in a text field Ctrl+Z belongs to the text.

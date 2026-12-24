# 054 - Auto-save without a hitch

Auto-save used to stop the app while it rewrote maps and music (about 0.6 s on
the group's project). Now the file is written in the background.

- The file holds the project as it was when the auto-save started. What changes
  meanwhile stays "unsaved" and goes into the next one.
- Same care as before (051): written aside, read back, then swapped in. If it
  fails the old file stays, and it is said once.
- One at a time. Saving by hand, opening, starting a new project and closing
  first wait for the one under way, a moment at most.
- Saving by hand (Ctrl+S) still waits for the file: the master asked for it.

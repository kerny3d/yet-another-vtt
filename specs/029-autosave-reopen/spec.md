# Feature Specification: Auto-save and Reopening the Last Project

**Feature Branch**: `029-autosave-reopen`
**Created**: 2026-11-22
**Input**: "Aggiungi anche il salvataggio automatico del progetto e l'apertura
dell'ultimo progetto aperto all'avvio dell'app."

## Stories

1. **Auto-save (P1)**: a project that has a file saves itself every minute when
   anything changed (framing included). Acceptance: change something, wait a minute,
   the file holds the change and the "unsaved" dot is gone.
2. **Reopen at start-up (P1)**: the app starts on the project last opened or saved.

## Edge cases

- A project never saved has no file: it is not auto-saved (Save As first).
- An auto-save that fails is reported once, not every minute; the previous file is
  untouched (saves are atomic).
- The last project moved or deleted: the app starts empty, silently, and forgets it.
  A last project that fails to open is reported once and forgotten.

## Requirements

- FR-001 Auto-save every 60 s when modified and saved before; nothing written when
  unchanged.
- FR-002 File > "Auto-save" turns it on and off; on by default; per computer.
- FR-003 The project last opened or saved is reopened at start-up.
- FR-004 New texts translated.

## Assumptions

- Interval fixed at one minute. Preferences live in user://preferences.cfg (section
  "projects"), next to the language.

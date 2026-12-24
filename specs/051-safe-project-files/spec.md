# 051 - Opening and saving safely

A `.yavtt` file may come from anyone, be damaged, or meet a full disk.

- **Hostile file**: assets are extracted only inside the app's temporary
  folder, under names the app chooses, whatever the file says.
- **Damaged file**: project.json is checked whole before the open project is
  closed. If something has the wrong kind, opening fails naming the field
  (`maps[0].fog[3]`) and the open project stays. Absent fields are fine: older
  files lack many.
- **Missing images or sounds**: the project opens and a dialog lists whose they
  are. Auto-save and the quiet save on closing wait until the master saves by
  hand, so the file is not rewritten without them unasked.
- **Failed writes**: every write is checked and the new archive is read back
  before it replaces the old file. If it is not whole, the save fails and the
  old file stays.

extends SceneTree
## Write Godot's licence and those of what it is built with to a file, to go
## with the exported app: godot --headless -s tools/engine_licences.gd -- <file>

func _init() -> void:
	var out := PackedStringArray(["Godot Engine", "", Engine.get_license_text(), ""])
	for component in Engine.get_copyright_info():
		out.append("--- %s" % component["name"])
		for part in component["parts"]:
			for line in part["copyright"]:
				out.append("Copyright (c) %s" % line)
			out.append("Licence: %s" % part["license"])
		out.append("")
	var texts := Engine.get_license_info()
	for id in texts:
		out.append_array(["=== %s" % id, "", texts[id], ""])
	var file := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	file.store_string("\n".join(out))
	file.close()
	quit()

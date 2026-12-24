extends SceneTree
## Bakes the objects of Map Forge (feature 058) into assets/forge/props/: for each
## version a colour picture and a relief one (see ForgeObjects).
##
##   godot --headless --path . -s res://tools/style/bake_objects.gd
##   godot --headless --path . -s res://tools/style/bake_objects.gd -- well cart
##
## then `godot --headless --path . --import`. The PNGs are versioned with their
## import settings (mipmaps on; no alpha-border fix on the reliefs, whose alpha
## is not a transparency).

func _init() -> void:
	var cell := int(ForgeBuilding.CELL * 2.0)
	var only := OS.get_cmdline_user_args()
	var kinds := ForgePalette.objects()
	kinds["lamp"] = {"variants": 1}
	for key in kinds:
		if not only.is_empty() and not only.has(key):
			continue
		for variant in range(1, int(kinds[key]["variants"]) + 1):
			var images := ForgeObjects.bake(key, variant, cell)
			var names := ForgeObjects.files(key, variant)
			for i in 2:
				images[i].save_png(ProjectSettings.globalize_path(names[i]))
		print("baked ", key)
	quit()

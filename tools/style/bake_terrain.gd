extends SceneTree
## Bakes the terrain textures the photos do not cover (feature 030) into
## assets/forge/terrain/baked/: snow and cracked earth.
##
##   godot --headless --path . -s res://tools/style/bake_terrain.gd
##
## then `godot --headless --path . --import`. The PNGs are versioned with their
## import settings (mipmaps, VRAM compression, like the photos).

const OUT := "res://assets/forge/terrain/baked/"
const SIZE := 1024

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for name in ["snow", "cracked"]:
		var images: Array[Image] = ForgeTextures.bake_snow(SIZE) if name == "snow" else ForgeTextures.bake_cracked(SIZE)
		images[0].save_png(ProjectSettings.globalize_path(OUT + "%s_diff.png" % name))
		images[1].save_png(ProjectSettings.globalize_path(OUT + "%s_nor_gl.png" % name))
		print("baked ", name)
	quit()

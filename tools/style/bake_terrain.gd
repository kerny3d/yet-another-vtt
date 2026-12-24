extends SceneTree
## Bakes the terrain textures the photos do not cover (feature 030) into
## assets/forge/terrain/baked/: snow, cracked earth, cobbles, ploughed field, wheat.
##
##   godot --headless --path . -s res://tools/style/bake_terrain.gd
##   godot --headless --path . -s res://tools/style/bake_terrain.gd -- cobbles wheat
##
## then `godot --headless --path . --import`. The PNGs are versioned with their
## import settings (mipmaps, VRAM compression, like the photos).

const OUT := "res://assets/forge/terrain/baked/"
const SIZE := 1024

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var makers := {"snow": ForgeTextures.bake_snow, "cracked": ForgeTextures.bake_cracked,
		"cobbles": ForgeTextures.bake_cobbles, "field": ForgeTextures.bake_field,
		"wheat": ForgeTextures.bake_wheat}
	var only := OS.get_cmdline_user_args()
	for name in makers:
		if not only.is_empty() and not only.has(name):
			continue
		var images: Array[Image] = (makers[name] as Callable).call(SIZE)
		images[0].save_png(ProjectSettings.globalize_path(OUT + "%s_diff.png" % name))
		images[1].save_png(ProjectSettings.globalize_path(OUT + "%s_nor_gl.png" % name))
		print("baked ", name)
	quit()

extends SceneTree
## Bakes the props of the Map Forge style (feature 026) into assets/forge/props/.
##
## Trees and boulders are made by ForgeProps from the style's sun, so after
## changing ForgeStyle.light - or ForgeProps itself - bake them again:
##
##   godot --headless --path . -s res://tools/style/bake_props.gd
##
## or only some kinds: `... bake_props.gd -- reeds bush`,
## then `godot --headless --path . --import`. Takes a few minutes: it is plain
## GDScript, run once, and the PNGs are versioned with their import settings
## (mipmaps on: the shadows are drawn from a blurred mipmap).

const OUT := "res://assets/forge/props/"
## Picture size per kind, in map pixels: drawn 1:1 at prop scale 1.
const KINDS := {
	"tree": {"count": 10, "size": 320, "seed": 1000},
	"conifer": {"count": 4, "size": 256, "seed": 2000},
	"boulder": {"count": 10, "size": 192, "seed": 3000},
	"bush": {"count": 6, "size": 160, "seed": 4000},
	"reeds": {"count": 5, "size": 128, "seed": 5000},
	# Biomes (feature 030).
	"tree_autumn": {"count": 10, "size": 320, "seed": 1100},
	"bush_autumn": {"count": 4, "size": 160, "seed": 4100},
	"conifer_snow": {"count": 6, "size": 256, "seed": 2100},
	"bush_snow": {"count": 4, "size": 160, "seed": 4200},
	"boulder_snow": {"count": 6, "size": 192, "seed": 3100},
	"tree_dead": {"count": 6, "size": 256, "seed": 6000},
	"bush_dry": {"count": 4, "size": 160, "seed": 4300},
	"tree_swamp": {"count": 6, "size": 320, "seed": 1200},
	"reeds_dry": {"count": 4, "size": 128, "seed": 5100},
	# Fires (feature 031).
	"campfire": {"count": 1, "size": 128, "seed": 7000},
	"torch": {"count": 1, "size": 96, "seed": 7100},
}

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var light := ForgeStyle.current().light_direction()
	var only := OS.get_cmdline_user_args()
	for kind in KINDS:
		if not only.is_empty() and not only.has(kind):
			continue
		var spec: Dictionary = KINDS[kind]
		for i in int(spec["count"]):
			var seed := int(spec["seed"]) + i
			var size := int(spec["size"])
			var image: Image
			match kind:
				"tree": image = ForgeProps.bake_tree(seed, size, light)
				"conifer": image = ForgeProps.bake_conifer(seed, size, light)
				"bush": image = ForgeProps.bake_bush(seed, size, light)
				"reeds": image = ForgeProps.bake_reeds(seed, size, light)
				"tree_autumn": image = ForgeProps.bake_tree(seed, size, light, "autumn")
				"bush_autumn": image = ForgeProps.bake_bush(seed, size, light, "autumn")
				"conifer_snow": image = ForgeProps.bake_conifer(seed, size, light, 0.95)
				"bush_snow": image = ForgeProps.bake_bush(seed, size, light, "bush", 0.9)
				"boulder_snow": image = ForgeProps.bake_boulder(seed, size, light, 0.6)
				"tree_dead": image = ForgeProps.bake_dead_tree(seed, size, light)
				"bush_dry": image = ForgeProps.bake_bush(seed, size, light, "dry")
				"tree_swamp": image = ForgeProps.bake_tree(seed, size, light, "swamp")
				"reeds_dry": image = ForgeProps.bake_reeds(seed, size, light, true)
				"campfire": image = ForgeProps.bake_campfire(seed, size, light)
				"torch": image = ForgeProps.bake_torch(seed, size, light)
				_: image = ForgeProps.bake_boulder(seed, size, light)
			var file := OUT + "%s_%02d.png" % [kind, i + 1]
			image.save_png(ProjectSettings.globalize_path(file))
			print("baked ", file)
	quit()

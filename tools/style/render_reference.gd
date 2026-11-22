extends SceneTree
## Renders the style reference maps (feature 026, Map Forge style).
##
## Style work needs a fixed point of comparison: the same drawing, rendered the
## same way after every change. Each tools/style/*.json is a ForgeDocument
## using every element; this renders them through Map Forge exactly as a map of
## the project is rendered, and writes PNGs next to them in
## tools/style/renders/ (not versioned).
##
##   godot --path . -s res://tools/style/render_reference.gd
##   godot --path . -s res://tools/style/render_reference.gd -- winter arid
##
## With biomes named (feature 030), every map is rendered in each of them, as
## renders/<map>_<biome>.png.
##
## Needs a window (not --headless): rendering is real rendering.

const DIR := "res://tools/style"
const OUT_DIR := "res://tools/style/renders"

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	for file in DirAccess.get_files_at(DIR):
		if not file.ends_with(".json"):
			continue
		var data = JSON.parse_string(FileAccess.get_file_as_string(DIR.path_join(file)))
		if not data is Dictionary:
			push_error("render_reference: %s is not a document" % file)
			continue
		var biomes: Array = OS.get_cmdline_user_args()
		if biomes.is_empty():
			biomes = [""]
		for biome in biomes:
			var forge := (load("res://scenes/forge/map_forge.tscn") as PackedScene).instantiate() as MapForge
			root.add_child(forge)
			await process_frame
			var doc := ForgeDocument.from_dict(data)
			if biome != "":
				doc.biome = biome
			forge.open_document(doc)
			for i in 3:
				await process_frame
			var image: Image = await forge.render_image()
			var stem: String = file.get_basename() + ("_" + str(biome) if str(biome) != "" else "")
			var out := ProjectSettings.globalize_path(OUT_DIR.path_join(stem + ".png"))
			image.save_png(out)
			print("rendered ", out, " ", image.get_size())
			forge.queue_free()
			await process_frame
	quit()

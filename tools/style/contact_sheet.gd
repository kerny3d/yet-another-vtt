extends SceneTree
## A contact sheet of the terrain textures (feature 026): every colour map in
## assets/forge/terrain, side by side at the scale a map shows it, with its
## name, so they can be judged together.
##
##   godot --headless --path . -s res://tools/style/contact_sheet.gd
##
## Writes tools/style/renders/terrain_sheet.png.

const DIR := "res://assets/forge/terrain"
const TILE := 400
const COLUMNS := 3

func _init() -> void:
	var files := Array(DirAccess.get_files_at(DIR)).filter(
		func(f: String) -> bool: return f.ends_with("_diff_2k.jpg"))
	files.sort()
	var rows := ceili(files.size() / float(COLUMNS))
	var sheet := Image.create(TILE * COLUMNS, TILE * rows, false, Image.FORMAT_RGB8)
	sheet.fill(Color(0.1, 0.1, 0.1))
	for i in files.size():
		var image := Image.load_from_file(ProjectSettings.globalize_path(DIR.path_join(files[i])))
		# 2048 px span about 20 cells at 100 px/cell: shown here at a fifth.
		image.resize(TILE, TILE, Image.INTERPOLATE_LANCZOS)
		image.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(image, Rect2i(0, 0, TILE, TILE), Vector2i((i % COLUMNS) * TILE, (i / COLUMNS) * TILE))
		print(i, " ", files[i])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tools/style/renders"))
	sheet.save_png(ProjectSettings.globalize_path("res://tools/style/renders/terrain_sheet.png"))
	quit()

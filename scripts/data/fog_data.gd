extends Resource
class_name FogData
## FogData tracks which grid cells are hidden from players.
##
## Cells are stored in a sparse dictionary: only hidden cells are stored.
## A cell absent from the dictionary is considered fully revealed.
## This keeps memory usage proportional to the number of fogged cells,
## not the total map area.
##
## Cell coordinates are Vector2i (column, row) in grid space,
## not pixel coordinates.
##
## Usage:
##   fog.set_cell(Vector2i(2, 3), true)   # hide cell (2,3)
##   fog.set_cell(Vector2i(2, 3), false)  # reveal cell (2,3)
##   fog.is_hidden(Vector2i(2, 3))        # → false

## Sparse set of hidden cells. Key: Vector2i, Value: always true.
var _hidden_cells: Dictionary = {}

func set_cell(cell: Vector2i, hidden: bool) -> void:
	if hidden:
		_hidden_cells[cell] = true
	else:
		_hidden_cells.erase(cell)

func is_hidden(cell: Vector2i) -> bool:
	return _hidden_cells.has(cell)

## Returns every currently hidden cell as an array.
func all_hidden_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for key in _hidden_cells:
		result.append(key)
	return result

## Hides all cells in the rectangle defined by top-left/bottom-right.
func hide_rect(top_left: Vector2i, bottom_right: Vector2i) -> void:
	for row in range(top_left.y, bottom_right.y + 1):
		for col in range(top_left.x, bottom_right.x + 1):
			_hidden_cells[Vector2i(col, row)] = true

## Reveals all cells — clears all fog on this map.
func reveal_all() -> void:
	_hidden_cells.clear()

## Hides all cells in a region. Useful for covering a new map entirely.
func hide_all(map_width_cells: int, map_height_cells: int) -> void:
	for row in range(map_height_cells):
		for col in range(map_width_cells):
			_hidden_cells[Vector2i(col, row)] = true

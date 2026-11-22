class_name TokenPlacement
## Where a token can be put down automatically: "Place", adding an enemy,
## cloning one.
##
## A spot is free when the token's whole footprint - one cell for a player, an
## N x N block for an enemy - lies on the map and touches no cell anyone is
## already on. The master window used to check only the top-left cell, and
## each caller only against one kind of token, so a 3x3 enemy could be dropped
## over another or across the map's edge.
##
## "No room" is null, never a sentinel cell: since the global grid of feature
## 017 a map can start at negative cells, and (-1, -1) is as real as any other.

## Every cell taken on `map`: players by their position there, enemies by their
## whole block. `ignore` is the token being placed, which must not count as
## standing in its own way.
static func occupied_cells(map: MapData, players: Array, ignore: Object = null) -> Dictionary:
	var taken := {}
	for player in players:
		if player != ignore and player.positions.has(map.map_id):
			taken[player.positions[map.map_id]] = true
	for enemy in map.enemies:
		if enemy == ignore:
			continue
		for dy in enemy.size:
			for dx in enemy.size:
				taken[enemy.cell + Vector2i(dx, dy)] = true
	return taken

## Top-left cell of the first size x size block inside `bounds` that touches no
## taken cell, scanning row by row; null when there is none.
static func first_free_cell(bounds: Rect2i, size: int, taken: Dictionary) -> Variant:
	if size < 1 or bounds.size.x < size or bounds.size.y < size:
		return null
	for y in range(bounds.position.y, bounds.end.y - size + 1):
		for x in range(bounds.position.x, bounds.end.x - size + 1):
			if _block_is_free(Vector2i(x, y), size, taken):
				return Vector2i(x, y)
	return null

## Top-left cell of the free size x size block inside `bounds` whose centre is
## nearest to `target` (feature 028): tokens appear where the master is looking
## - the centre of their view - or as close to it as there is room; a clone
## next to its source. null when there is no room at all.
static func nearest_free_cell(bounds: Rect2i, size: int, taken: Dictionary, target: Vector2i) -> Variant:
	if size < 1 or bounds.size.x < size or bounds.size.y < size:
		return null
	# Where the block's top-left goes for its centre to land on the target.
	var wanted := Vector2(target) - Vector2(size - 1, size - 1) * 0.5
	var best: Variant = null
	var best_distance := INF
	for y in range(bounds.position.y, bounds.end.y - size + 1):
		for x in range(bounds.position.x, bounds.end.x - size + 1):
			var distance := Vector2(x, y).distance_squared_to(wanted)
			if distance < best_distance and _block_is_free(Vector2i(x, y), size, taken):
				best_distance = distance
				best = Vector2i(x, y)
	return best

static func _block_is_free(top_left: Vector2i, size: int, taken: Dictionary) -> bool:
	for dy in size:
		for dx in size:
			if taken.has(top_left + Vector2i(dx, dy)):
				return false
	return true

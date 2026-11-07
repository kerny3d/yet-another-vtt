class_name PlayerFrame
## Which part of a map the player window shows, worked out without the window
## (feature 022).
##
## The master's main view draws this region as a frame - the players' screen
## outlined on the map, everything outside it dimmed - because the small preview
## alone made it hard to tell where the players were looking, or where the map
## ended under the fog. It is the same arithmetic the player window's MapView
## does to frame itself, so the two cannot drift: MapView.apply_player_pan clamps
## through clamp_center below.
##
## All sizes are in grid units, the MapView's local space, in map axes: a view
## rotated by 90 degrees shows a region whose width and height are swapped, but
## the region itself stays an upright rectangle on the map.

## The player window's size turned into map axes for a map's display rotation.
static func oriented(player_vp: Vector2, rotation_degrees: int) -> Vector2:
	var quarter := (int(round(rotation_degrees / 90.0)) % 4 + 4) % 4
	return Vector2(player_vp.y, player_vp.x) if quarter % 2 == 1 else player_vp

## The size of the region the players see, or ZERO when it cannot be known.
## A combat map is shown at its physical scale and ignores the zoom; an ambient
## map is fitted to the window and then zoomed.
static func visible_size(map: MapData, map_size: Vector2, player_vp: Vector2, ppcm: float, zoom: float) -> Vector2:
	if map == null or map_size.x <= 0.0 or map_size.y <= 0.0:
		return Vector2.ZERO
	var vp := oriented(player_vp, map.rotation_degrees)
	if vp.x <= 0.0 or vp.y <= 0.0:
		return Vector2.ZERO
	if int(map.map_type) == MapData.MapType.COMBAT:
		if ppcm <= 0.0:
			return Vector2.ZERO
		return vp / ((ppcm * MapView.CM_PER_COMBAT_CELL) / MapView.GRID_CELL_UNIT)
	if zoom <= 0.0:
		return Vector2.ZERO
	var fit: float = min(vp.x / map_size.x, vp.y / map_size.y)
	return vp / (fit * zoom)

## Where the view's centre really ends up, as a fraction of the map: kept far
## enough from the edges that the map still covers the screen, and in the middle
## along any axis where the screen shows more than the whole map.
static func clamp_center(norm_center: Vector2, visible: Vector2, map_size: Vector2) -> Vector2:
	var half := (visible / map_size) * 0.5
	return Vector2(
		0.5 if half.x >= 0.5 else clampf(norm_center.x, half.x, 1.0 - half.x),
		0.5 if half.y >= 0.5 else clampf(norm_center.y, half.y, 1.0 - half.y))

## The region the players see, in grid space, or an empty Rect2 when unknown.
static func region(map: MapData, origin: Vector2, map_size: Vector2, norm_center: Vector2,
		player_vp: Vector2, ppcm: float, zoom: float) -> Rect2:
	var visible := visible_size(map, map_size, player_vp, ppcm, zoom)
	if visible == Vector2.ZERO:
		return Rect2()
	var center := origin + map_size * clamp_center(norm_center, visible, map_size)
	return Rect2(center - visible * 0.5, visible)

## A grid-space point as the normalized view centre that puts it mid-screen.
static func norm_center(point: Vector2, origin: Vector2, map_size: Vector2) -> Vector2:
	return (point - origin) / map_size

## The normalized centre of the players' tokens on a map - the middle of the box
## around them - or null when none of them is on it.
static func group_center(map: MapData, players: Array[PlayerData], origin: Vector2, map_size: Vector2) -> Variant:
	if map == null or map_size.x <= 0.0 or map_size.y <= 0.0:
		return null
	var box := Rect2()
	var any := false
	for player in players:
		if not player.positions.has(map.map_id):
			continue
		var cell: Vector2i = player.positions[map.map_id]
		var cell_rect := Rect2(Vector2(cell) * MapView.GRID_CELL_UNIT, Vector2.ONE * MapView.GRID_CELL_UNIT)
		box = cell_rect if not any else box.merge(cell_rect)
		any = true
	if not any:
		return null
	return norm_center(box.get_center(), origin, map_size)

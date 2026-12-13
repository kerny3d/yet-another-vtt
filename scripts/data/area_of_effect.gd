class_name AreaOfEffect
## Distances on the grid (features 040-042): how far a distance in metres
## reaches, and which cells fall inside - the area the ruler draws. A cell is
## 1.5 m.

const CELL_M := 1.5
const SIZES_M := [3, 6, 9, 12, 15, 18]

## How a diagonal step counts, as the group plays it:
## - "diagonal_3": every diagonal step is 3 m - as much as two straight ones;
## - "alternate": diagonal steps alternate 1.5 m and 3 m;
## - "uniform": every step is 1.5 m, diagonal or not.
const RULES := ["diagonal_3", "alternate", "uniform"]
## The rule the group plays (feature 049); the others only with the hidden
## FeatureFlags.DIAGONAL_RULE_CHOICE.
const DEFAULT_RULE := "alternate"

static func is_rule(rule: String) -> bool:
	return RULES.has(rule)

static func rule_label(rule: String) -> String:
	match rule:
		"alternate":
			return TranslationServer.translate("Diagonals alternate 1.5 m and 3 m")
		"uniform":
			return TranslationServer.translate("Every step 1.5 m, diagonals too")
	return TranslationServer.translate("Every diagonal 3 m")

## Distance in metres between two cells, walking the grid.
static func distance_m(a: Vector2i, b: Vector2i, rule: String) -> float:
	var dx := absi(a.x - b.x)
	var dy := absi(a.y - b.y)
	var steps: int
	match rule:
		"alternate":
			steps = maxi(dx, dy) + mini(dx, dy) / 2
		"uniform":
			steps = maxi(dx, dy)
		_:
			steps = dx + dy
	return steps * CELL_M

## The cells within `metres` of any of `origin` (a token's footprint, or the
## single cell an attack is centred on), inside `bounds`. `include_origin`
## keeps the origin cells themselves - an area does, a range does not.
static func cells(origin: Array, metres: float, rule: String, bounds: Rect2i, include_origin: bool) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if origin.is_empty():
		return out
	var reach := int(floor(metres / CELL_M + 0.001))
	var lo: Vector2i = origin[0]
	var hi: Vector2i = origin[0]
	for c in origin:
		lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
		hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
	for y in range(lo.y - reach, hi.y + reach + 1):
		for x in range(lo.x - reach, hi.x + reach + 1):
			var cell := Vector2i(x, y)
			if bounds.size != Vector2i.ZERO and not bounds.has_point(cell):
				continue
			if origin.has(cell):
				if include_origin:
					out.append(cell)
				continue
			for c in origin:
				if distance_m(c, cell, rule) <= metres + 0.001:
					out.append(cell)
					break
	return out

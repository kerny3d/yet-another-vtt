# Map Forge props

Every picture here is generated: `tools/style/bake_props.gd` builds them with
`ForgeProps` (scripts/forge/forge_props.gd) from the style's light. No
third-party art, nothing to attribute.

Bake again after changing `ForgeStyle.light` or `ForgeProps`, then import.
The biomes' variants (feature 030) are kinds of their own: tree_autumn,
bush_autumn, conifer_snow, bush_snow, boulder_snow, tree_dead, bush_dry,
tree_swamp, reeds_dry.

The `.import` files are versioned on purpose (`*.import` is otherwise ignored):
mipmaps must be on, because a prop's shadow is drawn from a blurred mipmap of
its picture.

The objects (well, cart, stall... and their `_relief` pictures, feature 058) are
carved by `ForgeObjects` through `tools/style/bake_objects.gd`, in the same way.

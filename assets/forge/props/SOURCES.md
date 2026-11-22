# Map Forge props

Every picture here is generated: `tools/style/bake_props.gd` builds them with
`ForgeProps` (scripts/forge/forge_props.gd) from the style's light. No
third-party art, nothing to attribute.

Bake again after changing `ForgeStyle.light` or `ForgeProps`, then import.

The `.import` files are versioned on purpose (`*.import` is otherwise ignored):
mipmaps must be on, because a prop's shadow is drawn from a blurred mipmap of
its picture.

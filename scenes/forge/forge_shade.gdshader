// The shadow a raised Map Forge terrain casts (feature 026): black, as opaque
// as the shape's coverage (vertex alpha, soft across the border band). Drawn in
// a CanvasGroup, whose own opacity is the shadow's darkness.
shader_type canvas_item;

void fragment() {
	COLOR = vec4(0.0, 0.0, 0.0, smoothstep(0.0, 1.0, COLOR.a));
}

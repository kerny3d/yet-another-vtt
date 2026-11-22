// The shadow a Map Forge prop casts on the ground (feature 026).
//
// The prop's own silhouette, blurred by reading a smaller mipmap, in black.
// Shadows are drawn inside a CanvasGroup, so where two of them overlap the
// ground does not get darker twice: one sun, one shade.
shader_type canvas_item;

uniform float blur = 2.5;

void fragment() {
	COLOR = vec4(0.0, 0.0, 0.0, textureLod(TEXTURE, UV, blur).a * COLOR.a);
}

// The shadow an object casts on the ground (feature 058): from each point of the
// ground, look towards the sun for anything taller than the ray.
shader_type canvas_item;

uniform sampler2D colour_tex : filter_linear_mipmap, repeat_disable;
uniform sampler2D relief_tex : filter_linear_mipmap, repeat_disable;
uniform vec2 size_px;
uniform vec2 quad_px;
uniform float top_px = 200.0;
uniform vec2 throw = vec2(0.6, 0.6);

void fragment() {
	vec2 p = (UV - 0.5) * quad_px;
	float shaded = 0.0;
	for (int i = 0; i <= 50; i++) {
		float rise = float(i) * 3.2;
		vec2 at = (p - throw * rise) / size_px + 0.5;
		if (at.x < 0.0 || at.y < 0.0 || at.x > 1.0 || at.y > 1.0) {
			continue;
		}
		// Softer the farther it falls.
		float over = texture(relief_tex, at).b * top_px - rise;
		shaded = max(shaded, smoothstep(0.0, 3.0 + rise * 0.06, over) * texture(colour_tex, at).a);
	}
	COLOR = vec4(0.0, 0.0, 0.0, shaded);
}

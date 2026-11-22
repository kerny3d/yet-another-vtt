// Smooths the relief of a Map Forge map (feature 026). Shapes lay their
// heights as stacks of sharp contour steps; blurred over about one step, the
// terraces become a slope. Two passes, across then down, every texel sampled:
// sparse taps on sharp steps would leave a grid.
shader_type canvas_item;

uniform sampler2D relief_tex : filter_linear, repeat_disable;
// (1, 0) for the pass across, (0, 1) for the pass down.
uniform vec2 direction = vec2(1.0, 0.0);
uniform float sigma = 6.0;

void fragment() {
	vec2 texel = direction / vec2(textureSize(relief_tex, 0));
	float total = 0.0;
	float weight = 0.0;
	for (int i = -18; i <= 18; i++) {
		float w = exp(-float(i * i) / (2.0 * sigma * sigma));
		total += texture(relief_tex, UV + texel * float(i)).r * w;
		weight += w;
	}
	float h = total / weight;
	COLOR = vec4(h, h, h, 1.0);
}

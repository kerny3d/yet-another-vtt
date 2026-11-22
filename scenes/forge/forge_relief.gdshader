// One step of a shape's relief in a Map Forge map (feature 026).
//
// The relief viewport holds heights (ForgeStyle.relief_value). A shape lifts
// (or sinks) the ground in a stack of thin contour steps, each ADDING its share
// across a narrow band: summed up they are a smooth slope, and every band stays
// narrow enough never to fold over itself, whatever the slope's width. Hills on
// a mountain stand on the mountain.
shader_type canvas_item;
render_mode blend_add;

uniform sampler2D noise_tex : filter_linear, repeat_enable;
// What this step adds where it is fully present (negative sinks).
uniform float delta = 0.0;
// Crags on top: how far they reach, at what size, sharp or rolling.
uniform float rugged = 0.0;
uniform float crag_scale = 260.0;
uniform bool ridged = true;
uniform bool across_stroke = false;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float crags(vec2 p) {
	float total = 0.0;
	float amp = 0.55;
	float scale = crag_scale;
	for (int i = 0; i < 3; i++) {
		float n = texture(noise_tex, p / scale + vec2(0.13 * float(i), 0.71 * float(i))).r;
		total += (ridged ? 1.0 - abs(n * 2.0 - 1.0) : n) * amp;
		amp *= 0.5;
		scale *= 0.5;
	}
	return total;
}

void fragment() {
	float coverage = across_stroke
		? clamp((1.0 - abs(UV.y * 2.0 - 1.0)) * 1.4, 0.0, 1.0)
		: COLOR.a;
	float h = delta;
	if (rugged != 0.0) {
		h += rugged * (crags(world) - 0.48) * 2.0;
	}
	h *= coverage;
	COLOR = vec4(h, h, h, 1.0);
}

// A plank bridge of a Map Forge map (feature 026), where a road or a trail
// crosses a river. UV.x runs along the bridge, UV.y across it: planks lie
// across, two beams run along the sides. The planks are flat, so the bridge
// can turn with its road; only the side beams catch the sun differently, and
// that comes in as beam_light.
shader_type canvas_item;

uniform sampler2D noise_tex : filter_linear, repeat_enable;
uniform vec4 wood : source_color = vec4(0.47, 0.38, 0.28, 1.0);
uniform float length_px = 200.0;
uniform float width_px = 80.0;
uniform float plank = 16.0;
// Brightness of the beam on the UV.y = 0 side and on the UV.y = 1 side.
uniform vec2 beam_light = vec2(1.0, 1.0);

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void fragment() {
	float x = UV.x * length_px;
	float y = UV.y * width_px;
	float index = floor(x / plank);
	float f = fract(x / plank);
	vec3 col = wood.rgb * (0.8 + 0.32 * hash(index));
	// Grain runs along each plank, across the bridge.
	float grain = texture(noise_tex, vec2(index * 0.37 + f * 0.05, y / 70.0)).r;
	col *= 0.82 + 0.36 * grain;
	// Weathered: some planks greyer than others.
	col = mix(col, vec3(dot(col, vec3(0.333))), 0.2 + 0.35 * hash(index + 7.0));
	// The gap between two planks.
	col *= mix(0.3, 1.0, smoothstep(0.0, 0.09, f) * smoothstep(1.0, 0.91, f));
	float beam = 0.13;
	float side = UV.y < beam ? beam_light.x : (UV.y > 1.0 - beam ? beam_light.y : 0.0);
	if (side > 0.0) {
		float along = texture(noise_tex, vec2(x / 150.0, UV.y * 4.0)).r;
		col = wood.rgb * 0.72 * side * (0.85 + 0.3 * along);
	}
	COLOR = vec4(col, 1.0);
}

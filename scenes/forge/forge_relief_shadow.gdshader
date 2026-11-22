// The shadows of the relief of a Map Forge map (feature 026): drawn over the
// finished board, trees included, before the grade.
//
// From every point it walks towards the sun across the relief: if the ground
// rises above the ray anywhere, a mountain stands between the point and the
// sun. Multiplies what is under it, so it only ever darkens.
shader_type canvas_item;
render_mode blend_mul;

uniform sampler2D relief_tex : filter_linear, repeat_disable;
uniform vec3 light_dir = vec3(-0.5, -0.5, 0.7);
uniform float opacity = 0.5;
uniform float relief_unit = 200.0;
// Map pixels covered by the whole relief texture.
uniform vec2 map_px = vec2(2800.0, 2000.0);

float height_at(vec2 uv) {
	return (texture(relief_tex, uv).r - 1.0) * relief_unit;
}

void fragment() {
	float h0 = height_at(UV);
	vec2 toward = normalize(light_dir.xy);
	float rise = light_dir.z / length(light_dir.xy);
	float shade = 0.0;
	// Each pixel starts its walk a little further on than its neighbours, so
	// the steps of the walk do not show as bands.
	float jitter = fract(sin(dot(UV, vec2(12.9898, 78.233))) * 43758.5453);
	for (int i = 0; i < 96; i++) {
		float t = (float(i) + jitter) * 6.0 + 2.0;
		float above = height_at(UV + toward * t / map_px) - (h0 + t * rise);
		// The further the edge that casts it, the softer the shadow.
		shade = max(shade, smoothstep(0.0, 12.0 + t * 0.06, above));
	}
	COLOR = vec4(vec3(1.0 - shade * opacity), 1.0);
}

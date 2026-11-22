// Water of a Map Forge map in the semi-realistic style (feature 026).
//
// Seen from above, water is mostly what lies under it and how much water is in
// between: the bed shows through at the shore and disappears where it is deep.
// How far a point is from the shore comes from the canvas signed distance
// field - every lake is also a LightOccluder2D - so depth follows the real
// shape of the lake, narrows and bays included. A river has no inside to
// measure, so it is deepest along its middle (UV.y across the stroke).
//
// On top: ripples catching the style's sun, a pale sheen of sky, and a thin
// wet line where the water meets the shore. The map is a still picture, so
// nothing moves.
shader_type canvas_item;

uniform sampler2D bed_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D bed_normal_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear, repeat_enable;
uniform float tex_scale = 500.0;
uniform vec4 bed_tint : source_color = vec4(1.0);
uniform vec4 shallow : source_color = vec4(0.36, 0.52, 0.48, 1.0);
uniform vec4 deep : source_color = vec4(0.07, 0.17, 0.22, 1.0);
uniform vec4 sky : source_color = vec4(0.75, 0.84, 0.88, 1.0);
// Map pixels from the shore to full depth.
uniform float depth_px = 220.0;
uniform float clarity = 0.6;
uniform float sky_sheen = 0.08;
uniform float glint = 0.35;
uniform float ripple_scale = 170.0;
uniform float wet_line = 0.25;
uniform vec3 light_dir = vec3(-0.5, -0.5, 0.7);
uniform float ragged = 0.4;
uniform float ragged_scale = 140.0;
uniform float softness = 0.12;
uniform bool across_stroke = false;
// How deep a river gets along its middle, on the lakes' scale: shallow enough
// to flow into a lake without a seam where it meets the shore.
uniform float river_depth = 0.3;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float edge_noise(vec2 p) {
	return texture(noise_tex, p / ragged_scale).r * 0.65
		+ texture(noise_tex, p / (ragged_scale * 0.31) + vec2(0.37, 0.71)).r * 0.35;
}

void fragment() {
	vec2 uv = world / tex_scale;
	vec3 bed = texture(bed_tex, uv).rgb * bed_tint.rgb;
	vec3 bn = texture(bed_normal_tex, uv).rgb * 2.0 - 1.0;
	bn.y = -bn.y;
	bed *= mix(1.0, clamp(dot(normalize(bn), light_dir) / light_dir.z, 0.0, 2.0), 0.4);

	// 0 at the shore, 1 at full depth; the shore line wobbles a little.
	float from_shore;
	if (across_stroke) {
		from_shore = (1.0 - abs(UV.y * 2.0 - 1.0)) * river_depth;
	} else {
		float sdf = texture_sdf(screen_uv_to_sdf(SCREEN_UV));
		from_shore = clamp(-sdf / depth_px, 0.0, 1.0);
	}
	float wobble = (texture(noise_tex, world / 260.0).r - 0.5) * 0.25;
	float d = clamp(from_shore + wobble * from_shore, 0.0, 1.0);
	d = 1.0 - pow(1.0 - d, 2.0);

	// The bed fades out under the water column as it deepens.
	vec3 water = mix(shallow.rgb, deep.rgb, d);
	float seen = (1.0 - d) * clarity;
	vec3 col = mix(water, bed * shallow.rgb * 1.6, seen);

	// Ripples: a normal from broad map-space noise (fine noise only speckles),
	// lit by the sun, plus the sky's sheen.
	float e = 6.0 / 512.0;
	vec2 rp = world / ripple_scale;
	float h0 = texture(noise_tex, rp).r;
	float hx = texture(noise_tex, rp + vec2(e, 0.0)).r;
	float hy = texture(noise_tex, rp + vec2(0.0, e)).r;
	vec3 n = normalize(vec3((h0 - hx) * 3.0, (h0 - hy) * 3.0, 1.0));
	// Brighter on the slopes facing the sun, like the ground.
	float facing = clamp(dot(n, light_dir) / light_dir.z, 0.0, 2.0);
	col *= mix(1.0, facing, glint);
	col += sky.rgb * sky_sheen * (0.5 + d * 0.5);

	// A darker wet line right at the water's edge.
	float edge = 1.0 - smoothstep(0.0, 0.08, from_shore);
	col *= 1.0 - edge * wet_line;

	float coverage = across_stroke
		? clamp((1.0 - abs(UV.y * 2.0 - 1.0)) * 1.8, 0.0, 1.0)
		: COLOR.a;
	float a = smoothstep(0.5 - softness, 0.5 + softness,
		coverage + (edge_noise(world) - 0.5) * ragged);
	if (coverage >= 0.999) {
		a = 1.0;
	}
	COLOR = vec4(col, a);
}

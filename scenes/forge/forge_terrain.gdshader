// One terrain of a Map Forge map in the semi-realistic style (feature 026).
//
// The texture is laid in MAP space, not along the shape: two pieces of the same
// terrain touching each other are one continuous ground, and nothing slides
// when a shape is edited. The relief of the normal map is lit by the style's
// single sun, so every map shades the same way.
//
// Coverage - how much of this terrain is here - comes from the vertex alpha of
// an area's feather band, or from across the stroke for a path (Line2D UV.y).
// Noise breaks the fade up, so where two terrains meet they interleave in
// ragged patches instead of blurring into each other.
shader_type canvas_item;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D variation_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : filter_linear, repeat_enable;
uniform float tex_scale = 600.0;
uniform vec4 tint : source_color = vec4(1.0);
// Below 1, the photo's own colour gives way to grey before the tint: how a
// saturated photo is pulled into the style's palette.
uniform float saturation = 1.0;
uniform vec3 light_dir = vec3(-0.5, -0.5, 0.7);
uniform float relief = 0.8;
uniform float variation_amount = 0.0;
uniform float variation_patch = 900.0;
uniform float ragged = 0.6;
uniform float ragged_scale = 140.0;
uniform float softness = 0.12;
uniform bool across_stroke = false;
// A raised terrain (style "rise"): its border band is a slope facing outwards,
// the outward normal coming in the vertex colour. 0 = flat.
uniform float slope = 0.0;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

// Map-space noise in 0..1, two octaves so the edge is ragged at two sizes.
float edge_noise(vec2 p) {
	return texture(noise_tex, p / ragged_scale).r * 0.65
		+ texture(noise_tex, p / (ragged_scale * 0.31) + vec2(0.37, 0.71)).r * 0.35;
}

void fragment() {
	vec2 uv = world / tex_scale;
	vec3 col = texture(albedo_tex, uv).rgb;
	if (variation_amount > 0.0) {
		float patch = smoothstep(0.38, 0.62, texture(noise_tex, world / variation_patch + vec2(0.5, 0.2)).r);
		vec3 other = texture(variation_tex, uv * 0.83 + vec2(0.31, 0.17)).rgb;
		col = mix(col, other, patch * variation_amount);
	}
	// OpenGL normal maps point green up the image; the map's y runs down.
	vec3 n = texture(normal_tex, uv).rgb * 2.0 - 1.0;
	n.y = -n.y;
	n = normalize(n);
	// 1.0 on flat ground, brighter facing the sun, darker away from it.
	float lit = clamp(dot(n, light_dir) / light_dir.z, 0.0, 2.0);
	col *= mix(1.0, lit, relief);
	if (slope > 0.0 && !across_stroke && COLOR.a < 0.999) {
		// Steepest at the foot, levelling out into the top.
		vec2 outward = COLOR.rg * 2.0 - 1.0;
		float steep = slope * (1.0 - COLOR.a * COLOR.a);
		vec3 face = normalize(vec3(outward * steep, 1.0));
		col *= clamp(dot(face, light_dir) / light_dir.z, 0.35, 1.6);
	}
	col = mix(vec3(dot(col, vec3(0.299, 0.587, 0.114))), col, saturation);
	col *= tint.rgb;

	// A stroke is solid along its middle and frays towards both sides.
	float coverage = across_stroke
		? clamp((1.0 - abs(UV.y * 2.0 - 1.0)) * 1.6, 0.0, 1.0)
		: COLOR.a;
	float a = smoothstep(0.5 - softness, 0.5 + softness,
		coverage + (edge_noise(world) - 0.5) * ragged);
	// Fully inside stays fully inside, however ragged the edge is.
	if (coverage >= 0.999) {
		a = 1.0;
	}
	COLOR = vec4(col, a);
}

// An object of a Map Forge map (feature 058): colour plus relief, lit here, in
// the object's own frame, so that it can face any way under the same sun.
shader_type canvas_item;

uniform sampler2D colour_tex : source_color, filter_linear_mipmap, repeat_disable;
// Slope in rg, height in b, cloth where alpha is one half.
uniform sampler2D relief_tex : filter_linear_mipmap, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec2 size_px;
uniform vec2 quad_px;
uniform float top_px = 200.0;
// Where the shadow of one pixel of height falls.
uniform vec2 throw = vec2(0.6, 0.6);
uniform vec3 sun = vec3(-0.47, -0.47, 0.75);
uniform vec4 cloth : source_color = vec4(0.6, 0.17, 0.13, 1.0);
uniform vec4 tint : source_color = vec4(1.0);
uniform float snow = 0.0;
uniform float seed = 0.0;

void fragment() {
	vec4 base = texture(colour_tex, UV);
	vec4 relief = texture(relief_tex, UV);
	vec3 n = vec3(relief.rg * 2.0 - 1.0, 0.0);
	n.z = sqrt(max(1.0 - dot(n.xy, n.xy), 0.05));
	float h = relief.b * top_px;
	vec3 col = base.rgb;
	float woven = smoothstep(0.85, 0.65, relief.a);
	col = mix(col, cloth.rgb * dot(col, vec3(0.4)) , woven);
	col *= tint.rgb;
	// Anything between here and the sun that is taller than the ray.
	float shaded = 0.0;
	for (int i = 1; i <= 26; i++) {
		float rise = float(i) * 5.0;
		vec2 at = UV - throw * rise / size_px;
		float over = texture(relief_tex, at).b * top_px - h - rise;
		shaded = max(shaded, smoothstep(0.0, 5.0, over));
	}
	vec2 p = UV * size_px;
	float drift = texture(noise_tex, p / 260.0 + seed * vec2(0.137, 0.291)).r * 0.7 + texture(noise_tex, p / 45.0).r * 0.3;
	float settle = snow > 0.0 ? smoothstep(-0.05, 0.12, drift - 0.66 + snow * 0.42) * smoothstep(0.62, 0.9, n.z) : 0.0;
	col = mix(col, vec3(0.8, 0.83, 0.88), settle * 0.9);
	float lit = clamp(dot(n, sun) / sun.z, 0.0, 1.5) * (1.0 - shaded * 0.88);
	COLOR = vec4(col * (0.34 + 0.68 * lit), base.a);
}

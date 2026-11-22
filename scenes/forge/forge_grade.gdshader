// The colour grade of a Map Forge map (feature 026): laid over the finished
// board, so every terrain - photos shot in different light by different
// people - comes out as one picture from one camera.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float contrast = 1.0;
uniform float saturation = 1.0;
uniform float warmth = 0.0;
uniform float brightness = 1.0;

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	c *= brightness;
	float luma = dot(c, vec3(0.2126, 0.7152, 0.0722));
	c = mix(vec3(luma), c, saturation);
	c = (c - 0.5) * contrast + 0.5;
	c += vec3(warmth, warmth * 0.35, -warmth);
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}

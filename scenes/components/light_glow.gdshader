shader_type canvas_item;
// The warm glow round each fire (feature 031), added over the picture: what a
// multiplied darkness cannot do is make the ground near a fire brighter.
render_mode blend_add, unshaded;

#include "res://scenes/components/light_common.gdshaderinc"

uniform float gain = 1.0;

varying vec2 world;

void vertex() {
	world = VERTEX;
}

void fragment() {
	vec3 glow = vec3(0.0);
	for (int i = 0; i < light_count; i++) {
		float f = flicker(light_phase[i], TIME);
		float d = distance(world, light_pos[i]) / (light_tint[i].a * 0.42 * f);
		glow += light_tint[i].rgb * pow(clamp(1.0 - d, 0.0, 1.0), 2.4) * f;
	}
	COLOR = vec4(glow * gain * 0.38, 1.0);
}

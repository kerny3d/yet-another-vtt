shader_type canvas_item;
// The hour's light over a map (feature 031), multiplied into the picture:
// the ambient colour of the time of day, opened up around every fire.
render_mode blend_mul, unshaded;

#include "res://scenes/components/light_common.gdshaderinc"

uniform vec3 ambient = vec3(1.0);
// How much the fires count at this hour.
uniform float gain = 1.0;

varying vec2 world;

void vertex() {
	world = VERTEX;
}

void fragment() {
	vec3 lit = ambient;
	for (int i = 0; i < light_count; i++) {
		float reach = light_tint[i].a * (0.94 + 0.06 * flicker(light_phase[i], TIME));
		float d = distance(world, light_pos[i]) / reach;
		float fall = pow(clamp(1.0 - d, 0.0, 1.0), 1.7);
		lit += light_tint[i].rgb * fall * gain * 1.4;
	}
	COLOR = vec4(min(lit, vec3(1.0)), 1.0);
}

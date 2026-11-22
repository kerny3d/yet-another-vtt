shader_type canvas_item;
// One flame seen from above (feature 031): a white-hot heart, yellow and orange
// tongues licking outwards, pushed about by noise that keeps rising.
render_mode unshaded;

#include "res://scenes/components/light_common.gdshaderinc"

// Half the flame's square, in the node's units; the polygon is centred on 0.
uniform float radius = 20.0;
uniform float phase = 0.0;

varying vec2 local;

void vertex() {
	local = VERTEX;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	return noise(p) * 0.6 + noise(p * 2.1 + 3.7) * 0.3 + noise(p * 4.3 + 9.1) * 0.1;
}

void fragment() {
	vec2 p = local / radius;
	float r = length(p);
	float a = atan(p.y, p.x);
	float t = TIME * 2.6 + phase;
	// Tongues: the outline pushed out and in by noise round the circle and
	// along time, so it seems to rise and dance.
	float tongues = fbm(vec2(a * 1.9 + phase, r * 3.0 - t));
	float swirl = fbm(p * 2.5 + vec2(0.0, -t * 0.8));
	float shape = 1.0 - smoothstep(0.15, 0.95, r + (tongues - 0.5) * 0.75 + (swirl - 0.5) * 0.3);
	shape *= flicker(phase, TIME);
	vec3 col = mix(vec3(0.8, 0.18, 0.03), vec3(1.0, 0.62, 0.16), smoothstep(0.1, 0.5, shape));
	col = mix(col, vec3(1.0, 0.95, 0.72), smoothstep(0.6, 0.95, shape));
	COLOR = vec4(col, smoothstep(0.04, 0.3, shape));
}

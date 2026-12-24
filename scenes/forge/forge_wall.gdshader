// A stretch of a boundary seen from above (feature 057), or a tower of a town
// wall. Works like the roofs: in its own frame, x along the stretch, map
// pixels, with the sun already turned into that frame.
shader_type canvas_item;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec2 size_px = vec2(400.0, 80.0);
uniform vec2 quad_px = vec2(408.0, 88.0);
// 0 wooden fence, 1 palisade, 2 town wall, 3 tower.
uniform int kind = 0;
uniform vec3 sun = vec3(-0.47, -0.47, 0.75);
uniform float seed = 0.0;
uniform float snow = 0.0;
uniform float moss = 0.0;
uniform vec4 tint : source_color = vec4(1.0);

float hash(vec2 v) {
	return fract(sin(dot(v + seed * 0.013, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 at) {
	return texture(noise_tex, at + seed * vec2(0.137, 0.291)).r;
}

float cover(float d) {
	return smoothstep(-0.7, 0.7, d);
}

vec3 slabs(vec2 p, vec2 slab) {
	float row = floor(p.y / slab.y);
	float x = p.x / slab.x + hash(vec2(row, 3.0));
	vec2 g = vec2(fract(x), fract(p.y / slab.y));
	vec2 to_edge = min(g, 1.0 - g) * slab;
	float h = hash(vec2(floor(x), row));
	vec3 col = mix(vec3(0.56, 0.54, 0.49), vec3(0.44, 0.42, 0.39), h);
	return col * mix(0.6, 1.0, smoothstep(0.3, 1.8, min(to_edge.x, to_edge.y)));
}

// How far inside a merlon a point of the parapet is (below 0 outside). `t` runs
// along the parapet, `d` in from its outer edge.
float merlon(float t, float d, float step_px) {
	float f = (fract(t / step_px) - 0.5) * step_px;
	return min(step_px * 0.31 - abs(f), min(d, 17.0 - d));
}

void fragment() {
	vec2 p = (UV - 0.5) * quad_px;
	vec2 extent = size_px * 0.5;
	float fine = noise(p / 40.0);
	float wear = noise(p / 260.0 + 0.2);
	vec3 col = vec3(0.0);
	vec2 lean = vec2(0.0);
	float shade = 1.0;
	float alpha = 0.0;
	vec2 toward = normalize(sun.xy);

	if (kind == 0) {
		float count = max(1.0, floor((size_px.x - size_px.y) / 62.0 + 0.5));
		float step_px = (size_px.x - size_px.y) / count;
		float at = p.x + extent.x - size_px.y * 0.5;
		float i = clamp(floor(at / step_px + 0.5), 0.0, count);
		vec2 o = vec2(at - i * step_px, p.y);
		// Two rails, a hand's breadth apart from above.
		float bay = floor(at / step_px);
		float skew = (hash(vec2(bay, 1.0)) - 0.5) * 3.0 * (fract(at / step_px) * 2.0 - 1.0);
		float rail = 2.6 - abs(p.y - skew);
		alpha = cover(min(rail, extent.x - size_px.y * 0.4 - abs(p.x)));
		col = vec3(0.47, 0.37, 0.26) * (0.75 + 0.5 * noise(vec2(p.x / 90.0, p.y / 7.0 + bay * 0.3)));
		lean = vec2(0.0, clamp((p.y - skew) / 2.6, -1.0, 1.0) * 0.7);
		float r = 5.4 + hash(vec2(i, 5.0)) * 1.2;
		float post = cover(r - length(o));
		vec3 wood = mix(vec3(0.6, 0.49, 0.36), vec3(0.4, 0.31, 0.22), smoothstep(r - 2.2, r, length(o)));
		wood *= 0.88 + 0.24 * fract(length(o) * 0.55 + fine);
		col = mix(col, wood, post);
		lean = mix(lean, o / r * smoothstep(r - 2.5, r, length(o)), post);
		alpha = max(alpha, post);
	} else if (kind == 1) {
		float step_px = 17.0;
		float count = max(1.0, floor(size_px.x / step_px + 0.5));
		step_px = size_px.x / count;
		float at = (p.x + extent.x) / step_px;
		float i = floor(at);
		vec2 o = vec2((fract(at) - 0.5) * step_px, p.y - (hash(vec2(i, 2.0)) - 0.5) * 5.0);
		float r = min(extent.y - 2.5, 10.5) * (0.88 + 0.16 * hash(vec2(i, 7.0)));
		float d = length(o);
		alpha = cover(r - d);
		// Sharpened: a pale cone on a dark log.
		col = mix(vec3(0.7, 0.57, 0.4), vec3(0.4, 0.3, 0.2), smoothstep(r * 0.6, r * 0.8, d));
		col *= 0.8 + 0.3 * hash(vec2(i, 11.0)) + 0.15 * fine;
		lean = o / max(d, 0.01) * 1.3 * smoothstep(0.0, 1.5, d);
	} else {
		float inward;
		float t;
		vec2 out_dir;
		float step_px;
		if (kind == 2) {
			inward = extent.y - abs(p.y);
			out_dir = vec2(0.0, sign(p.y));
			float count = max(1.0, floor(size_px.x / 44.0 + 0.5));
			step_px = size_px.x / count;
			t = p.x + extent.x;
			alpha = cover(min(inward, extent.x - abs(p.x) + 1.0));
			col = slabs(p, vec2(46.0, 23.0));
		} else {
			float d = length(p);
			inward = extent.x - d;
			out_dir = p / max(d, 0.01);
			float ring = TAU * (extent.x - 8.0);
			step_px = ring / floor(ring / 44.0 + 0.5);
			t = (atan(p.y, p.x) / TAU + 0.5) * ring;
			alpha = cover(inward);
			col = slabs(p, vec2(34.0, 22.0));
			// The way down.
			vec2 hatch = abs(p - vec2(extent.x * 0.22, -extent.x * 0.12));
			float door = min(15.0 - hatch.x, 13.0 - hatch.y);
			float plank = 0.75 + 0.3 * hash(vec2(floor(p.x / 6.0), 21.0));
			col = mix(col, vec3(0.42, 0.32, 0.21) * plank * mix(0.5, 1.0, smoothstep(0.0, 1.5, 3.0 - abs(fract(p.x / 6.0) - 0.5) * 6.0)), cover(door));
			shade *= mix(1.0, 0.7, cover(door + 2.0) * (1.0 - cover(door)));
		}
		// The parapet: a low course all along, merlons on it, both with their shade
		// on the walkway.
		float low = cover(17.0 - inward);
		float tooth = cover(merlon(t, inward, step_px));
		float cast = 0.0;
		for (int k = 1; k <= 7; k++) {
			vec2 q = p + toward * float(k) * 4.0;
			float qi;
			float qt;
			if (kind == 2) {
				qi = extent.y - abs(q.y);
				qt = q.x + extent.x;
			} else {
				qi = extent.x - length(q);
				qt = (atan(q.y, q.x) / TAU + 0.5) * TAU * (extent.x - 8.0);
			}
			cast = max(cast, k <= 3 ? cover(min(qi, 17.0 - qi)) * 0.8 : 0.0);
			cast = max(cast, cover(merlon(qt, qi, step_px)));
		}
		shade *= mix(1.0, 0.5, cast * (1.0 - tooth) * (1.0 - low * 0.35));
		float block = hash(vec2(floor(t / step_px), 17.0));
		vec3 stone = mix(vec3(0.6, 0.58, 0.53), vec3(0.5, 0.48, 0.44), block);
		col = mix(col, stone * 0.86, low);
		col = mix(col, stone * 1.16, tooth);
		float rim = smoothstep(4.0, 0.0, inward) - smoothstep(13.0, 17.0, inward) * low;
		lean = out_dir * rim * 0.6;
		shade *= mix(1.0, 0.72, low * (1.0 - tooth) * 0.6);
	}
	col *= tint.rgb * (0.85 + 0.3 * wear) * (0.9 + 0.2 * fine);
	float green = smoothstep(0.55, 0.75, noise(p / 120.0 + 0.6) * 0.6 + fine * 0.4 + moss * 0.25) * min(moss * 1.6, 1.0);
	col = mix(col, vec3(0.27, 0.32, 0.13) * (0.7 + 0.6 * fine), green * 0.7);
	float white = snow > 0.0 ? smoothstep(-0.05, 0.1, noise(p / 300.0 + 0.45) * 0.75 + fine * 0.25 - 0.62 + snow * 0.45) : 0.0;
	col = mix(col, vec3(0.8, 0.83, 0.88), white * (kind == 0 ? 0.75 : 0.9));
	vec3 n = normalize(vec3(lean, 1.0));
	float lit = max(dot(n, sun), 0.0) / sun.z;
	COLOR = vec4(col * (0.32 + 0.68 * lit) * shade, alpha);
}

// A roof of a Map Forge building, seen from above (feature 056).
//
// Works in the roof's own frame, in map pixels from its centre: x along the
// ridge, y down the slopes. `sun` comes already turned into that frame, so the
// light stays where it is on the map whichever way the building stands.
shader_type canvas_item;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec2 size_px = vec2(400.0, 300.0);
uniform vec2 quad_px = vec2(416.0, 316.0);
// 0 thatch, 1 wooden shingles, 2 clay tiles, 3 slate.
uniform int kind = 1;
uniform vec4 base : source_color = vec4(0.5, 0.4, 0.3, 1.0);
uniform vec4 other : source_color = vec4(0.4, 0.3, 0.2, 1.0);
// Depth of a row down the slope, width of a tile along it, and how steep.
uniform float course = 22.0;
uniform float tile = 16.0;
uniform float pitch = 0.8;
uniform bool hipped = false;
// Centre and half size of the chimney; no chimney when the size is zero.
uniform vec4 chimney = vec4(0.0);
uniform vec3 sun = vec3(-0.47, -0.47, 0.75);
uniform float seed = 0.0;
uniform float snow = 0.0;
uniform float moss = 0.0;
uniform vec4 weather_tint : source_color = vec4(1.0);

float hash(vec2 v) {
	return fract(sin(dot(v + seed * 0.013, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 at) {
	return texture(noise_tex, at + seed * vec2(0.137, 0.291)).r;
}

float inside(vec2 at, vec2 centre, vec2 extent) {
	vec2 d = extent - abs(at - centre);
	return smoothstep(-0.7, 0.7, min(d.x, d.y));
}

void fragment() {
	vec2 p = (UV - 0.5) * quad_px;
	vec2 q = abs(p);
	vec2 extent = size_px * 0.5;

	// The outline: thatch is round at the corners and ragged, the rest is cut.
	float edge = min(extent.x - q.x, extent.y - q.y);
	if (kind == 0) {
		vec2 d = q - (extent - vec2(26.0));
		edge = 26.0 - (length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0));
		edge += (noise(p / 60.0) - 0.5) * 9.0 + (noise(p / 14.0) - 0.5) * 5.0;
	}
	float alpha = smoothstep(-0.7, 0.7, edge);

	// Which slope this is, how far up from its eaves, and where along it.
	float side = extent.y - q.y;
	float end = extent.x - q.x;
	bool on_end = hipped && end < side;
	vec2 down = on_end ? vec2(sign(p.x), 0.0) : vec2(0.0, sign(p.y));
	vec2 along = vec2(down.y, down.x);
	float up = on_end ? end : side;
	float t = dot(p, along);
	float plane = down.x + down.y * 2.0;

	float wear = noise(p / 420.0);
	float fine = noise(p / 46.0 + 0.3);
	vec3 col;
	// The covering's own relief: a tilt down the slope and one along it.
	float tilt = 0.0;
	float roll = 0.0;
	float shade = 1.0;

	if (kind == 0) {
		// Straw: strands down the slope, laid in thick coats.
		float strand = noise(vec2(t / 11.0, up / 210.0) + plane);
		float hair = noise(vec2(t / 4.0, up / 120.0) + plane * 0.7);
		float lay = up + (noise(vec2(t / 170.0, plane)) - 0.5) * 26.0;
		float f = fract(lay / course);
		col = mix(other.rgb, base.rgb, smoothstep(0.25, 0.75, strand * 0.6 + hair * 0.4));
		col *= 0.8 + 0.4 * hair;
		// From noise of its own: tied to the colour, light and colour would
		// cancel out on the slopes that face away from the sun.
		roll = (noise(vec2(t / 6.0 + 0.4, up / 160.0) + plane * 0.3) - 0.5) * 1.5;
		tilt = (1.0 - smoothstep(0.0, 0.2, f)) * 0.3;
		shade = mix(0.84, 1.0, smoothstep(0.0, 0.12, 1.0 - f));
	} else {
		float wave = (noise(vec2(t / 260.0, plane + up / 500.0)) - 0.5) * (kind == 1 ? 6.0 : 2.5);
		float r = (up + wave) / course;
		float row = floor(r);
		float f = fract(r);
		float shift = kind == 2 ? 0.0 : row * 0.5 + (hash(vec2(row, plane)) - 0.5) * 0.35;
		float c = t / tile + shift;
		float g = fract(c);
		vec2 id = vec2(floor(c), row + plane * 57.0);
		float h = hash(id);
		col = mix(base.rgb, other.rgb, h) * (0.86 + 0.28 * hash(id + 31.0));
		if (kind == 2) {
			// Round tiles: each one a little barrel, a channel between two.
			float x = g * 2.0 - 1.0;
			roll = x * 1.1;
			shade *= mix(0.45, 1.0, smoothstep(1.0, 0.62, abs(x)));
		} else {
			// Flat ones: a gap between two, no two lying quite alike.
			float gap = 1.6 / tile;
			shade *= mix(0.5, 1.0, smoothstep(0.0, gap, g) * smoothstep(1.0, 1.0 - gap, g));
			roll = (hash(id + 77.0) - 0.5) * 0.22;
			tilt = (hash(id + 13.0) - 0.5) * 0.25;
		}
		if (kind == 1) {
			float grain = noise(vec2(t / 7.0, up / 90.0) + h);
			col *= 0.72 + 0.56 * grain;
			col = mix(col, vec3(dot(col, vec3(0.333))) * vec3(1.02, 1.0, 0.96), 0.45 * wear + 0.25 * h);
		}
		// The lower edge of a row catches the light; the row above shades its top.
		tilt += (1.0 - smoothstep(0.0, 0.14, f)) * 0.35;
		shade *= mix(0.48, 1.0, smoothstep(0.0, 0.24, 1.0 - f));
	}
	col *= weather_tint.rgb * (0.82 + 0.36 * wear);
	col *= 0.93 + 0.14 * fine;

	// The ridge and, on a hipped roof, the four hips: capped.
	float cap = kind == 0 ? 15.0 : 6.5;
	float ridge = extent.y - side;
	bool on_hip = hipped && q.x > extent.x - extent.y;
	float seam = on_hip ? abs(end - side) * 0.707 : ridge;
	vec2 cap_down = on_hip ? normalize(vec2(-sign(p.x) * sign(end - side), sign(p.y) * sign(end - side))) : vec2(0.0, sign(p.y));
	float slope = pitch;
	vec2 lean = down * (pitch + tilt) + along * roll;
	if (kind == 0) {
		// A ridge of straw bent over both slopes, its lower edge cut in points.
		cap += abs(fract((on_hip ? q.x * 1.414 : p.x) / 30.0) - 0.5) * 14.0 - 3.0;
	}
	float capped = 1.0 - smoothstep(cap - 0.8, cap + 0.8, seam);
	if (capped > 0.0) {
		float s = on_hip ? q.x * 1.414 : p.x;
		float piece = fract(s / (kind == 0 ? 34.0 : 24.0));
		vec3 cap_col = mix(base.rgb, other.rgb, 0.35 + 0.4 * hash(vec2(floor(s / 24.0), 9.0)));
		if (kind == 0) {
			cap_col = mix(other.rgb, base.rgb, 0.25 + 0.9 * noise(vec2(s / 5.0, seam / 90.0)));
			// The hazel rods that hold it down.
			cap_col *= mix(0.62, 1.0, smoothstep(0.8, 2.0, abs(seam - 9.0)));
		} else {
			cap_col *= 1.05 * mix(0.6, 1.0, smoothstep(0.0, 0.1, piece));
		}
		cap_col *= weather_tint.rgb;
		vec2 cap_lean = cap_down * (seam / cap) * (kind == 0 ? pitch : 1.1);
		col = mix(col, cap_col, capped);
		lean = mix(lean, cap_lean, capped);
		shade = mix(shade, 1.0, capped);
	}
	// The cap's own shade on the covering just below it.
	shade *= mix(0.68, 1.0, smoothstep(cap, cap + 5.0, seam) + capped);
	// A gable ends in a bargeboard.
	if (!hipped && kind != 0) {
		float board = 1.0 - smoothstep(4.2, 5.2, end);
		col = mix(col, vec3(0.34, 0.26, 0.19) * (0.8 + 0.4 * fine), board);
		lean = mix(lean, down * pitch, board);
		shade = mix(shade * mix(0.7, 1.0, smoothstep(5.0, 9.0, end)), 1.0, board);
	}

	// Moss, thicker low on the slope and where the sun does not dry it.
	float damp = 0.5 - 0.5 * dot(down, normalize(sun.xy));
	float patches = noise(p / 150.0 + 0.7) * 0.65 + fine * 0.35;
	float green = smoothstep(0.62, 0.78, patches + moss * 0.42 * (0.45 + 0.55 * damp) - 0.08) * min(moss * 2.2, 1.0);
	col = mix(col, vec3(0.27, 0.32, 0.13) * (0.7 + 0.6 * fine), green * 0.8);

	// Snow: a smooth blanket, thinner by the ridge and slipping off in places.
	float lying = noise(p / 1100.0 + 0.45) * 0.8 + noise(p / 260.0) * 0.2;
	float bare = 1.0 - smoothstep(0.0, 22.0, seam);
	float white = snow > 0.0 ? smoothstep(-0.06, 0.1, lying - 0.64 + snow * 0.5 - 0.07 * bare) : 0.0;
	col = mix(col, vec3(0.8, 0.83, 0.88) * (0.96 + 0.08 * fine), white * 0.95);
	lean = mix(lean, down * pitch * 0.6 + (vec2(fine, patches) - 0.5) * 0.3, white * 0.85);
	shade = mix(shade, 1.0, white * 0.8);

	vec3 n = normalize(vec3(lean, 1.0));
	// 1.0 is flat ground in the sun; the rest is what the sky gives.
	float lit = max(dot(n, sun), 0.0) / sun.z;
	float light = (0.3 + 0.7 * lit) * shade;

	if (chimney.z > 0.0) {
		// Its shadow slides down the roof, away from the sun.
		vec2 thrown = -sun.xy / sun.z * 46.0;
		float shadow = 0.0;
		for (int i = 0; i <= 46; i++) {
			shadow = max(shadow, inside(p, chimney.xy + thrown * float(i) / 46.0, chimney.zw));
		}
		light *= mix(1.0, 0.48, shadow);
		float stack = inside(p, chimney.xy, chimney.zw);
		vec2 o = p - chimney.xy;
		float rim = min(chimney.z - abs(o.x), chimney.w - abs(o.y));
		vec2 out_side = chimney.z - abs(o.x) < chimney.w - abs(o.y) ? vec2(sign(o.x), 0.0) : vec2(0.0, sign(o.y));
		float block = hash(floor((o + 100.0) / 8.5));
		vec3 stone = mix(vec3(0.5, 0.47, 0.43), vec3(0.38, 0.35, 0.32), block) * (0.85 + 0.3 * fine);
		stone = mix(stone, vec3(0.72, 0.76, 0.83), step(0.01, snow) * 0.7);
		float stone_light = 1.05 + 0.45 * dot(out_side, sun.xy) * (1.0 - smoothstep(2.0, 4.5, rim));
		float flue = smoothstep(6.5, 8.0, rim);
		stone = mix(stone * stone_light, vec3(0.05, 0.045, 0.04), flue);
		col = mix(col * light, stone, stack);
	} else {
		col *= light;
	}
	COLOR = vec4(col, alpha);
}

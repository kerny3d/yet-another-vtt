// Shared by the light passes (feature 031): the fires, and how they flicker.
// A fire's flicker is the same function of time and of its own phase in every
// pass, so its flame and the light it throws pulse together.

const int MAX_LIGHTS = 32;
uniform int light_count = 0;
uniform vec2 light_pos[32];
// rgb: the light's colour; a: how far it reaches, in the layer's units.
uniform vec4 light_tint[32];
uniform float light_phase[32];

// Around 1.0: a few unrelated waves, never quite repeating.
float flicker(float phase, float time) {
	return 0.86 + 0.07 * sin(time * 7.3 + phase)
		+ 0.05 * sin(time * 13.7 + phase * 2.3)
		+ 0.03 * sin(time * 23.1 + phase * 4.1);
}

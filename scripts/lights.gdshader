shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform int pattern = 7;
uniform bool strand = false;

float brightness(int mode, float i, float t) {
	if (mode < 0) return 0.0;
	if (mode == 0) mode = 1 + int(mod(floor(t / 8.0), 7.0));
	float group = mod(i, 4.0);
	if (mode == 1) return 0.5 + 0.5 * sin(i * 0.48 - t * 3.0);
	if (mode == 2) return step(group, mod(floor(t * 3.0), 5.0) - 0.5);
	if (mode == 3) return 0.5 + 0.5 * sin(t * 1.15 + group * 1.5708);
	if (mode == 4) return group == mod(floor(t * 5.0), 4.0) ? 1.0 : 0.05;
	if (mode == 5) return 0.5 + 0.5 * sin(t * 1.2);
	if (mode == 6) {
		float phase = fract(sin(i * 42.37) * 253.13);
		return 0.08 + 0.92 * pow(max(0.0, sin(t * (2.0 + phase) + i * 7.3)), 6.0);
	}
	return 1.0;
}

// One fixed colour per bulb. Programs only change the intensity.
vec3 bulb_color(float index) {
	int slot = int(mod(index, 4.0));
	if (slot == 0) return vec3(0.06, 1.0, 0.26); // Green
	if (slot == 1) return vec3(0.12, 0.66, 1.0); // Sky blue
	if (slot == 2) return vec3(1.0, 0.09, 0.07); // Red
	return vec3(1.0, 0.73, 0.09); // Gold
}

void vertex() {
	float bulb = strand ? float(INSTANCE_ID) : round(UV.x);
	float level = brightness(pattern, bulb, TIME);
	vec3 tint = bulb_color(bulb);
	// Keep the secondary channels below clipping in both renderers.
	if (OUTPUT_IS_SRGB) {
		COLOR.rgb = tint * (0.075 + level * 0.925);
	} else {
		COLOR.rgb = pow(tint, vec3(2.2)) * (0.005 + level * 1.7);
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
}

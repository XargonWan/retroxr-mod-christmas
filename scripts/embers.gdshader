shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

void fragment() {
	float y = 1.0 - UV.y;
	float t = TIME * 3.1;
	float x = UV.x * 7.0 + y * (0.32 * sin(t + 6.0*y) + 0.18 * cos(11.0*UV.x - t));
	float wave = sin(5.3*x - t) * 0.09 + sin(9.0*x + 1.7*t) * 0.06;
	float edge = max(0.0, 1.0 - pow(abs(2.0*UV.x - 1.0), 2.0));
	float h = (0.7 + wave + 0.12*sin(2.8*x + t)) * sqrt(edge);
	float taper = abs(fract(x)-0.5) * 0.9;
	float heat = h - y - taper * y;
	ALBEDO = mix(vec3(1.,.12,.01), vec3(1.,.86,.28), smoothstep(.08,.55,heat));
	ALPHA = smoothstep(-.05,.10,heat) * smoothstep(0.,.11,y) * smoothstep(0.,.18,edge);
}

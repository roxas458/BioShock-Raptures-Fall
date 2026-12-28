shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

uniform float opacity : hint_range(0.0,1.0) = 1.0;

void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float hot = 1.0 - smoothstep(0.025, 0.145, x);
	float glow = pow(max(0.0, 1.0-x), 3.5);
	ALBEDO = vec3(0.08,0.31,1.0) * glow + vec3(0.93,0.99,1.0) * hot;
	ALPHA = opacity * UV.y;
}

shader_type canvas_item;
render_mode unshaded;
void fragment() {
	vec2 p = UV - 0.5;
	float edge = smoothstep(0.10, 0.54, dot(p, p));
	float lower = smoothstep(0.75, 1.0, UV.y);
	float upper = smoothstep(0.77, 1.0, 1.0 - UV.y);
	COLOR = vec4(0.003, 0.007, 0.01, clamp(0.56*edge + 0.48*lower + 0.27*upper, 0.0, 0.78));
}

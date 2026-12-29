shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

// One plane per window bank. The mullions cast a soft pattern on the floor.
// Compute the slow drift in the vertex stage, with no screen or depth reads.
uniform float bays = 8.0;
varying vec2 drift;

void vertex() {
	drift = vec2(sin(TIME * 0.39), cos(TIME * 0.53));
}

void fragment() {
	float depth = UV.y;
	vec2 p = vec2(UV.x * bays, depth * 2.7);
	float bend = sin(p.y * 6.0 + p.x * 2.2 + drift.x);
	float rib = abs(fract(p.x + depth * 0.42 + 0.025 * bend) - 0.5);
	float light = (1.0 - smoothstep(0.25, 0.5, rib)) * (1.0 - smoothstep(0.02, 0.98, depth));
	float wave = sin(13.0 * p.y + bend * 1.8 + drift.y + p.x);
	float ripple = sin(9.0 * p.x + 2.0 * wave + drift.x * 1.7);
	float crest = smoothstep(0.62, 1.0, 1.0 - abs(wave + ripple) * 0.7);
	float edge = smoothstep(0.0, 0.04, min(UV.x,1.0 - UV.x)) * smoothstep(0.0, 0.11, depth);
	ALBEDO = OUTPUT_IS_SRGB ? vec3(0.13,0.42,0.43) : vec3(0.025,0.14,0.15);
	ALPHA = light * edge * (0.32 + crest * 0.31 + ripple * 0.08);
}

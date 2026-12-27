shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
varying vec3 vertex_world;
uniform sampler2D frame : hint_screen_texture, filter_linear_mipmap,repeat_disable;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y)*q.z);
}
void vertex() {
	vertex_world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment() {
	vec2 p = vertex_world.xz;
	float phase = TIME*1.38;
	vec2 wave = vec2(sin(p.x*3.+p.y*4.-phase)+cos(p.y*8.+phase),sin(p.y*6.+phase+.43*sin(p.x*5.)));
	wave += vec2(sin(18.*p.y+wave.x*2.-phase),sin(14.*p.x+wave.y*2.+phase))*.24;
	// Each leak has an independent phase, offset and a finite ripple radius.
	vec2 cell = floor(p*.59);
	float jitter = hash(cell);
	vec2 drop = fract(p*.59)-.34-vec2(jitter,hash(cell+7.82))*.32;
	float r = length(drop);
	float t = fract(TIME*.71+jitter);
	float pulse = (r-t*.32)*126.;
	float ring = sin(pulse)*exp(-abs(pulse)*.28)*smoothstep(0.,.09,t)*(1.-t);
	wave += drop/(r+.04)*ring*2.7;
	vec2 mirror = vec2(SCREEN_UV.x,clamp(1.05-SCREEN_UV.y,.04,.96));
	vec3 lamp = textureLod(frame,mirror+wave*vec2(.004,.012),1.95).rgb;
	vec3 normal = normalize(NORMAL+.076*vec3(wave,0.));
	float edge = 1.-abs(dot(normal,VIEW));
	ALBEDO = vec3(.022,.061,.061);
	ROUGHNESS = .18;
	METALLIC = .44;
	EMISSION = lamp*(.09+.28*edge)+vec3(.015,.041,.039)*max(0.,ring);
	ALPHA = .47+.12*edge;
	NORMAL = normal;
}

shader_type spatial;
// Worn two-colour stone. Mortar follows world space, moisture follows the old plaster grain.
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cracks : repeat_enable, filter_linear_mipmap;
uniform sampler2D grain : hint_normal, repeat_enable, filter_linear_mipmap;
varying vec2 world;
void vertex() { world = (MODEL_MATRIX*vec4(VERTEX,1.)).xz; }
void fragment(){
	vec2 p = world*1.52;
	vec2 tile=floor(p);
	float n=fract(sin(dot(mod(tile,103.), vec2(41.94,15.63)))*1272.05);
	float dark=mod(tile.x+tile.y,2.);
	vec2 uv=world*.218;
	vec3 veining=texture(stone,uv+vec2(n,.6*n)).rgb;
	float dirt=texture(cracks,uv*.62).r;
	vec2 edge=abs(fract(p)-.5);
	float rim=max(edge.x,edge.y)+.013*(dirt-.5);
	float line=smoothstep(.475,.499,rim);
	float water=smoothstep(.34,.69,dirt+.18*sin(world.x*.9+world.y*.82));
	vec3 pigment=mix(vec3(.58,.55,.49),vec3(.041,.060,.064),dark);
	ALBEDO=mix(pigment*(.39+veining*1.28)*(.62+.52*n),vec3(.024,.026,.022),line)*(1.14-.35*water);
	ROUGHNESS=mix(.56,.145,water)+line*.22;
	METALLIC=.11+.18*water;
	NORMAL_MAP=texture(grain,uv).rgb;
	NORMAL_MAP_DEPTH=.39-.26*water;
}

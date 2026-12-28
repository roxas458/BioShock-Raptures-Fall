shader_type spatial;
// Worn two-colour stone. Mortar follows world space, moisture follows the old plaster grain.
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cracks : repeat_enable, filter_linear_mipmap;
uniform sampler2D grain : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D patina : source_color, repeat_enable, filter_linear_mipmap;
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
	float wear=texture(stone,uv*.51).g;
	float scuff=texture(grain,uv*.42).r;
	dirt=clamp(dirt*.81+scuff*.26+.22*wear,0.,1.);
	vec2 edge=abs(fract(p)-.5);
	float rim=max(edge.x,edge.y)+.013*(dirt-.5);
	float line=smoothstep(.475,.499,rim);
	float water=smoothstep(.34,.69,dirt+.18*sin(world.x*.9+world.y*.82));
	vec3 pigment=mix(vec3(.58,.55,.49),vec3(.063,.086,.092),dark);
	ALBEDO=mix(pigment*(.34+veining*1.82)*(.55+.6*n)*(.87+clamp(2.*scuff-.7,0.,.77)),vec3(.024,.026,.022),line)*(1.14-.35*water);
	// Worn glaze, exposed aggregate and parallel trolley tracks in the ward.
	vec3 chips=texture(patina,world*.166).rgb;
	float plaster=smoothstep(.15,.43,chips.r+.13*wear);
	float crust=clamp(.19+plaster+2.35*(scuff-.48),.24,1.36);
	ALBEDO*=crust;
	ALBEDO+=vec3(.09,.076,.059)*(.23+.77*dark)*(1.-plaster)*dirt;
	vec2 path=world+vec2(38.,19.8);
	float track=abs(abs(dot(path,vec2(.21,.977))+.24*sin(path.x*.76))-.366);
	float rubber=(1.-smoothstep(.013,.065,track))*(1.-smoothstep(3.,6.5,abs(path.x-2.)));
	ALBEDO*=1.-rubber*.56;
	ROUGHNESS=mix(.56,.145,water)+line*.22+rubber*.18;
	METALLIC=.11+.18*water;
	NORMAL_MAP=texture(grain,uv).rgb;
	NORMAL_MAP_DEPTH=.39-.26*water;
}

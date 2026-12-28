shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D skin_map : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 charge = vec3(0.);
uniform float pulse = 0.;
uniform bool active_hand = false;
uniform int ability = 0;

float branch(vec2 p,vec2 a,vec2 b) {
	vec2 dir=b-a;
	return length(p-a-dir*clamp(dot(p-a,dir)/dot(dir,dir),0.,1.));
}
void fragment() {
	vec2 p = UV;
	float grain = texture(skin_map,p*.64).r;
	float fine = texture(skin_map,p*2.7).g;
	float ridge = (grain-.49)*.095+(fine-.44)*.043;
	float blood = exp(-17.*abs(p.y-.91))*.28;
	vec3 skin = vec3(.38,.172,.095)*vec3(1.+blood,1.-blood,1.-blood);
	skin = mix(skin,vec3(.54,.329,.21),COLOR.g);
	ALBEDO = skin*(.92+ridge*2.1-.17*COLOR.b);
	ROUGHNESS = .59+.19*fine-.23*COLOR.g;
	SPECULAR = .27;
	EMISSION = skin*.08;
	if (!active_hand && p.y<-.205) {
		// Rib knit on both uniform cuffs, using the unbent forearm coordinates.
		float rib = sin(p.x*101.+.21*sin(p.y*6.));
		float edge = 1.-smoothstep(.007,.017,abs(p.y+.32));
		vec3 yarn = vec3(.035,.056,.055)*(.9+.16*rib+.62*fine);
		ALBEDO = mix(yarn,vec3(.39,.21,.062)*(.55+fine),edge);
		ROUGHNESS = .87-.34*edge;
		EMISSION = ALBEDO*.042;
	}
	if(active_hand) {
		// Coordinates are taken before flexion, so the branches stick to the knuckles.
		p.x += .014*sin(p.y*19.+p.x*8.)+.009*cos(p.y*39.+p.x*27.)+.006*sin(p.y*56.);
		p.y += .011*sin(p.x*39.+p.y*6.);
		float r = branch(p,vec2(-.03,-1.2),vec2(-.105,.075));
		r = min(r,branch(p,vec2(-.105,.075),vec2(.058,.414)));
		r = min(r,branch(p,vec2(.058,.414),vec2(.17,.715)));
		r = min(r,branch(p,vec2(.17,.715),vec2(.28,1.19)));
		r = min(r,branch(p,vec2(-.105,.075),vec2(-.29,.49)));
		r = min(r,branch(p,vec2(-.29,.49),vec2(-.26,1.04)));
		r = min(r,branch(p,vec2(-.04,.24),vec2(.28,.334)));
		r = min(r,branch(p,vec2(.28,.334),vec2(.59,.75)));
		r = min(r,branch(p,vec2(.059,.43),vec2(-.076,.78)));
		r = min(r,branch(p,vec2(-.076,.78),vec2(.002,1.19)));
		r = min(r,branch(p,vec2(-.125,-.53),vec2(.178,.005)));
		r = min(r,branch(p,vec2(.178,.005),vec2(.305,.14)));
		float beat = .62+.18*sin(6.7*TIME-6.*p.y)+.11*sin(21.*TIME+7.*p.x)+pulse;
		float arc = exp(-r*152.)*3.4+exp(-r*51.)*.51+exp(-r*12.)*.09;
		ALBEDO *= .59;
		if (ability==1) {
			float coal = texture(skin_map,vec2(p.x*1.7,p.y*.84-TIME*.35)).r;
			float hot = smoothstep(.5,.91,p.y+.5*(coal-.5));
			EMISSION += hot*vec3(1.,.165,.018)*(.19+coal*beat)*(.42+pulse);
			ALBEDO *= 1.-hot*.73;
			arc *= .4+.55*coal;
		}
		if (ability==2) {
			float ring = abs(fract(3.1*length(p-vec2(.02,.72))-TIME*.77)-.5);
			EMISSION += charge*(.13+pulse*.54)*exp(-27.*ring)*COLOR.r;
			arc *= .52;
		}
		EMISSION += charge*arc*beat*(.51+.49*COLOR.r)*(1.-smoothstep(.7,1.32,p.y));
	}
}

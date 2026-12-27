shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;

// All the exterior pieces live in the same water column. UVs are in metres.
varying vec3 world;
varying vec3 norm;
varying flat vec4 style;
varying vec3 size;
varying vec3 local;
float hash(vec2 p) {
	vec3 v = fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	v += dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
void vertex() {
	style = INSTANCE_CUSTOM;
	vec3 pos = VERTEX;
	size = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	local = pos * size;
	// Fin and tail flex, on the trailing half only.
	if(style.x == 7.0) {
		pos.z += sin(TIME*6.4 + pos.x*7.0 + style.z)*(.21-.38*pos.x);
	}
	if(style.x == 8.0) {
		pos.x += sin(TIME*1.25+pos.y*3.0+style.z)*(.5+pos.y)*.9;
		pos.z += cos(TIME*.76+style.z)*(.5+pos.y)*1.6;
	}
	// Animate the bubbles here instead of rewriting their transforms on the CPU.
	if(style.x == 9.0) {
		float y = MODEL_MATRIX[3].y;
		pos += vec3(.21*sin(style.z*.88+TIME),
			mod(y+TIME*(.65+.08*mod(style.z,7.))+8.,16.)-8.-y,
			.28*cos(style.z+TIME))/size;
	}
	VERTEX = pos;
	world = (MODEL_MATRIX*vec4(pos,1.)).xyz;
	norm = normalize(mat3(MODEL_MATRIX)*NORMAL);
}
vec3 sea(vec3 d, float dist) {
	// Sunlit particles, denser and darker beneath the occupied floors.
	float depth = clamp(.47 + .61*d.y + .05*sin(5.*d.x+1.),0.,1.);
	vec3 tint = mix(vec3(.006,.061,.099),vec3(.059,.355,.388),depth);
	float u = dot(d.xz,vec2(.71,-.8))/(1.62+d.y);
	float t = TIME*.09;
	float bands = .60*sin(u*39.+t)+.24*sin(u*89.-t*.7)+.16*sin(u*179.+t);
	float beam = smoothstep(.06,1.,bands);
	tint += (.08+.11*depth)*vec3(.28,1.,.86)*beam;
	tint += vec3(.08,.14,.12)*smoothstep(.15,.83,d.y);
	return tint*(.63+.37*smoothstep(0.,75.,dist));
}

vec3 stone(vec3 n, float g) {
	float light = .52+.42*dot(n,normalize(vec3(.48,.73,.31)));
	vec2 wall = vec2(abs(n.z)>.66 ? world.x : world.z,world.y);
	float streak = hash(floor(wall*vec2(26.,.36)));
	float gleam = sin(world.y*3.+sin(world.x*3.+world.z)+TIME*.7);
	return vec3(.048,.146,.163)*(light+.26*g+.16*streak+.14*gleam);
}

vec3 tower(vec3 base, vec3 n, float seed) {
	if(abs(n.y)>.6) return base;
	vec2 face = vec2(abs(n.z)>.65 ? local.x : local.z, local.y+size.y*.5);
	float width = abs(n.z)>.65 ? size.x : size.z;
	float count = max(3.,floor(width*1.42));
	vec2 tile = vec2((face.x/width+.5)*count, face.y*.88);
	vec2 m = abs(fract(tile)-.5);
	vec2 id = floor(tile);
	float lamp = hash(id+seed+floor(n.xz*4.));
	float edge = min(id.x,count-id.x-1.);
	float trim = step(.434,m.x)+.62*step(.45,m.y);
	float grid = smoothstep(.35,.38,m.x)-smoothstep(.402,.425,m.x);
	base *= .82+.42*grid-.36*trim;
	float flare = (1.-smoothstep(.0,.54,m.x))*(1.-smoothstep(.0,.47,m.y));
	float lit = smoothstep(.43,.58,lamp);
	float slats = 1.-.52*step(m.x,.025)-.56*step(m.y,.026);
	float pane = (1.-smoothstep(.20,.24,m.x))*(1.-smoothstep(.25,.275,m.y));
	float shade = .8+.19*sin(39.*face.y)*step(.72,lamp);
	vec3 gold = mix(vec3(.98,.44,.10),vec3(1.12,.8,.42),lamp);
	if (lamp>.96 || style.w==1.) gold=mix(gold,vec3(.22,.96,.93),.76);
	vec3 glow = gold*lit*(pane*slats*shade+.29*flare);
	if(edge<.4) {
		glow *= .06;
		base *= 1.26+.26*cos(tile.x*19.);
	}
	float top = exp(-abs(face.y-size.y)*.52);
	return base+glow+vec3(.36,.29,.12)*top*(.54+.32*sin(tile.x*6.28));
}

void fragment() {
	vec3 n = normalize(norm);
	vec3 ray = world-CAMERA_POSITION_WORLD;
	float dist = length(ray);
	vec3 water = sea(normalize(ray),dist);
	float g = hash(floor(vec2(world.x+world.z,world.y)*49.1));
	vec3 c = stone(n,g);
	float k = style.x;
	vec3 light = vec3(1.51,.97,.33);
	if(style.y==1.) light=vec3(.26,1.56,1.40);
	if(style.y==2.) light=vec3(1.72,.24,.31);
	if(style.y==3.) light=vec3(1.36,.54,.11);
	if(k==1.) {
		c = tower(c,n,style.z);
	} else if(k==2.) {
		c += vec3(.33,.22,.094)*(.69+.31*n.y+.3*g);
	} else if(k==3.) {
		c = light*(.93+.07*g);
	} else if(k==4.) {
		float along = fract(local.y*1.6);
		float facing = abs(dot(n,normalize(ray)));
		c = mix(vec3(.02,.26,.27),vec3(.19,.62,.65),1.-facing);
		c += light*(.14+.7*(1.-smoothstep(-.65,.15,n.y)))*(.76+.15*sin(19.*world.y));
		c *= (.62+.38*step(.049,along));
		c += vec3(.17,.18,.13)*pow(1.-facing,3.);
	} else if(k==5.) {
		c = water;
	} else if(k==6.) {
		c += light*(.72+.7*sin(TIME*2.+style.z));
	} else if(k==7.) {
		c = vec3(.01,.033,.049) + max(n.y,0.)*vec3(.062,.186,.166);
	} else if(k==8.) {
		c = vec3(.035,.16,.099)*(.81+.6*g+.53*local.y/size.y);
	} else if(k==9.) {
		c = vec3(.16,.33,.32)+vec3(.49,.70,.67)*pow(1.-abs(dot(n,normalize(ray))),2.);
	}
	float shafts = .65*sin(.37*world.x+.5*world.z+.17*world.y+TIME*.16) + .35*cos(.75*world.x+world.z+.24*world.y-TIME*.2);
	c += vec3(.022,.095,.105)*smoothstep(.29,1.,shafts);
	float extinction = smoothstep(0.,118.,dist);
	float haze = .66*extinction+.34*(1.-exp(-dist*.029));
	if(k==3. || k==6.) {
		haze *= .83;
	}
	c = mix(c*vec3(exp(-dist*.007),1.,1.),water,haze);
	if(k==5.) c=water;
	c *= vec3(.69,.69,.66);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(max(c,vec3(0.)),vec3(2.2));
}

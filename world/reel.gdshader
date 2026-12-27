shader_type spatial;
render_mode unshaded, cull_disabled;
uniform bool running = false;
uniform sampler2D ward : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D files : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D clinic : source_color, filter_linear_mipmap, repeat_disable;

float noise_at(vec2 p) {
	return fract(sin(dot(p,vec2(12.73,78.88)))*43758.54);
}
float luma(vec3 x) {
	return dot(x,vec3(.29,.62,.09));
}
vec3 exposure(float f, vec2 uv) {
	// Four abrupt cuts. The same three people appear on the release
	// form, then on the duplicate admission card with changed numbers.
	float cut = mod(f,360.);
	float slide = mod(cut,90.)/90.;
	vec2 q = (uv-.5)*(.96-.09*slide)+.5;
	vec3 still = texture(ward,q).rgb;
	if (cut>=180. && cut<270.) still = texture(clinic,q).rgb;
	if (mod(cut,180.)>=90.) {
		float slot = floor(uv.x*3.);
		float person = slot+3.;
		vec2 sub = vec2(fract(uv.x*3.),uv.y);
		float album = cut>270. ? 2.-slot : slot;
		vec2 face = vec2(mod(person,4.),floor(person/4.));
		vec2 crop = (sub-.5)*vec2(.55,.83)*(.95-.08*slide)+.5;
		vec3 photo = texture(files,(face+crop)*.25).rgb;
		float glow = pow(luma(photo),.72);
		float mask = step(.06,sub.x)*step(sub.x,.94)*step(.07,sub.y)*step(sub.y,.89);
		still = vec3(mix(.018,glow,mask));
		float stripe = fract((sub.x-.36)*8.);
		if (sub.y>.916 && sub.y<.932 && sub.x>.36 && sub.x<.36+(album+.95)*.125 && stripe<.61) still = vec3(.79);
	}
	return still;
}
void fragment() {
	float f = floor(TIME*18.);
	vec2 uv = UV+vec2(.002*noise_at(vec2(f)),.003*noise_at(vec2(1.,f)));
	float shade = .055;
	if (running) {
		uv.x += .0006*sin(f*1.152+uv.y);
		vec3 film = exposure(f,uv);
		shade = (.83+.22*noise_at(vec2(f,2.0))-.43*length(uv-.5))*pow(luma(film),.47);
		shade += .13*step(.997,fract(uv.x*2.7+sin(f*.008)))+.042*noise_at(floor(uv*vec2(760.,410.))+f);
		shade += .44*step(89.,mod(f,90.));
	}
	ALBEDO = vec3(1.,.844,.616)*shade;
}

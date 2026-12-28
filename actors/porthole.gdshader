shader_type spatial;
render_mode cull_back;
uniform vec3 tint : source_color;
uniform bool caution = false;
uniform float surge = 0.0;
void fragment() {
	vec3 n=normalize(NORMAL);
	float incidence=max(dot(n,normalize(VIEW)),0.);
	float edge=pow(1.-incidence,2.);
	float lamp=.88+.035*sin(TIME*3.1)+surge*.24*cos(TIME*22.);
	if (caution) lamp*=.62+.42*sin(TIME*9.5);
	float caustic=pow(max(0.,dot(n,normalize(vec3(-.39,.47,1.)))),28.);
	float rim=smoothstep(.04,.44,incidence);
	ALBEDO=tint*.15;
	METALLIC=.19;
	ROUGHNESS=.21;
	EMISSION=lamp*(tint*(.35+3.45*rim)+vec3(1.,.92,.76)*(.68*caustic+.28*edge));
}

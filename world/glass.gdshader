shader_type spatial;
render_mode blend_mix, depth_draw_never;
uniform sampler2D wear : source_color, repeat_enable;
uniform sampler2D scene : hint_screen_texture, filter_linear_mipmap,repeat_disable;
void fragment() {
	vec2 s = UV*vec2(4.,1.);
	float speck = texture(wear,s*.86).r;
	float scratch = texture(wear,s*vec2(3.2,.31)).r;
	float rim = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
	vec2 shift = NORMAL.xy*(.046+.027*rim)+.004*vec2(speck,scratch);
	vec3 refraction = textureLod(scene,SCREEN_UV+shift,1.1).rgb;
	float veins = sin(89.*s.y + TIME*4.1)+sin(s.y*35.-TIME*3.1)*2.1+sin(s.y*16.+TIME)*3.1;
	float arc = exp(-abs(fract(s.x)-.5-veins*.01)*225.);
	ROUGHNESS = .08+.24*(1.-speck);
	ALBEDO = vec3(.16,.27,.25)*(.45+.42*scratch);
	EMISSION = refraction*.79+vec3(.11,.26,.23)*rim+vec3(.13,1.,.79)*arc*(.27+.18*cos(TIME*9.));
	ALPHA = .47+rim*.23;
}

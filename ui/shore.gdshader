shader_type canvas_item;
render_mode unshaded;
void fragment() {
	vec3 base = texture(TEXTURE,UV).rgb;
	vec2 d = (UV - vec2(.5,.293)) * vec2(3.92,4.52);
	float patina = 1.0-smoothstep(.86,1.02,length(d));
	float luma = dot(base,vec3(.29,.55,.16));
	vec3 silver = (luma * .87+.018) * vec3(.83,.91,1.);
	vec3 moon = mix(base,vec3(luma*.97,luma,luma*1.17),.52);
	float sea = smoothstep(.67,.78,UV.y);
	moon += vec3(.034,.033,.052)*(1.-sea);
	moon *= 1.-sea*.18;
	// Narrow specular reflection on the embossed type.
	float sweep = max(0.,cos(UV.x*8.+UV.y*1.9+TIME*.48));
	silver += vec3(.15,.16,.17)*luma*sweep*sweep;
	COLOR = vec4(mix(moon,silver,patina*.89),1.);
}

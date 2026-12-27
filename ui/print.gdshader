shader_type canvas_item;
render_mode unshaded;
uniform sampler2D grain : source_color;
void fragment() {
	vec3 src = texture(TEXTURE,UV).rgb;
	float paper = texture(grain,UV).r;
	float luma = dot(src,vec3(.27,.58,.15));
	vec3 sepia = mix(src,luma*vec3(1.09,.98,.79),.79);
	float edge = smoothstep(.1,.52,dot(UV-.5,UV-.5));
	COLOR = vec4((sepia*1.12+.043)*(.67+paper*.59)*(1.-edge*.48),1.);
}

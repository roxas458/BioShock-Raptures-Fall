shader_type spatial;

// Keep the anisotropic sampling of timber, metal and cloth. Each side
// of the box has a constant normal, so the two unused projections vanish.
uniform vec4 tint : source_color;
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float frequency;
uniform bool in_world;
uniform float metal;
uniform float rough;

void vertex() {
	vec3 p = in_world ? (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz : VERTEX;
	vec3 axis = abs(in_world ? normalize(MODEL_NORMAL_MATRIX * NORMAL) : NORMAL);
	UV = frequency * vec2(axis.x > .5 ? -p.z : p.x, axis.y > .5 ? p.z : -p.y);
}

void fragment() {
	ALBEDO = tint.rgb * COLOR.rgb * texture(paint,UV).rgb;
	METALLIC = metal;
	ROUGHNESS = rough;
}

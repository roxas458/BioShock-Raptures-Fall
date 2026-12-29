shader_type spatial;

// Flat, axis-aligned architecture. Each face has exactly one non-zero
// triplanar weight. Resolve that projection at the vertices, preserving
// metre scale, texture direction and the tangent frame of the normal map.
uniform vec4 tint : source_color;
uniform sampler2D paint : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D finish : hint_roughness_r, filter_linear_mipmap, repeat_enable;
uniform float frequency;
uniform float strength;
uniform float metal;
uniform float rough;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz * frequency;
	vec3 axis = abs(normalize(MODEL_NORMAL_MATRIX * NORMAL));
	vec3 u = axis.x > 0.5 ? vec3(0.,0.,-1.) : vec3(1.,0.,0.);
	vec3 v = axis.y > 0.5 ? vec3(0.,0.,-1.) : vec3(0.,1.,0.);
	UV = vec2(dot(p,u), -dot(p,v));
	mat3 to_model = inverse(MODEL_NORMAL_MATRIX);
	TANGENT = to_model * u;
	BINORMAL = to_model * v;
}

void fragment() {
	ALBEDO = tint.rgb * texture(paint,UV).rgb;
	METALLIC = metal;
	ROUGHNESS = rough * texture(finish,UV).r;
	NORMAL_MAP = texture(relief,UV).rgb;
	NORMAL_MAP_DEPTH = strength;
}

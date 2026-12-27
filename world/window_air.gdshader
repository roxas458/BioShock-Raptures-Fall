shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

// Analytic sphere projection. All the tiny bubbles in a window share a draw.
// Centre of mass follows the same 5-second rise with buoyancy and crossflow.
varying float phase;
void vertex() {
	float t = fract(TIME * .2 + INSTANCE_CUSTOM.x) * 5.;
	vec3 centre = MODEL_MATRIX[3].xyz;
	centre += normalize(MODEL_MATRIX[0].xyz) * (.045*t*t + sin(3.1*t + INSTANCE_CUSTOM.w*6.28)*.036);
	centre.y += t*(INSTANCE_CUSTOM.y + .155*t);
	vec3 view = (VIEW_MATRIX * vec4(centre, 1.)).xyz;
	view.xy += VERTEX.xy*INSTANCE_CUSTOM.z;
	POSITION = PROJECTION_MATRIX*vec4(view,1.);
	phase = smoothstep(0.,.1,t)*(1.-smoothstep(4.7,5.,t));
	// Set the shading position as well so fog uses the displaced centre.
	VERTEX.y += t*(INSTANCE_CUSTOM.y + .155*t);
}

void fragment() {
	vec2 q = UV*2.-1.;
	float square = dot(q,q);
	float edge = min(fwidth(square)*.55,.65);
	float rim = smoothstep(.5,.97,square);
	float shine = 1.-smoothstep(.0,.21,dot(q+vec2(.31,.44),q+vec2(.31,.44)));
	ALBEDO = vec3(.16,.76,.76)+rim*vec3(.39,.46,.54)+shine*.92;
	ALPHA = phase*(.62+rim*.27+.11*shine)*(1.-smoothstep(1.-edge,1.+edge,square));
}

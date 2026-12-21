shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
#include "res://assets/view_clearance.gdshaderinc"

varying float height;
void vertex() {
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	// Directional shadows use an orthographic projection.
	if (PROJECTION_MATRIX[3][3] == 0.0 && blocks_scout(VERTEX, FRAGCOORD.xy, height)) discard;
	float facing=abs(dot(NORMAL,VIEW));
	float up=(INV_VIEW_MATRIX*vec4(NORMAL,0.)).y;
	vec3 glaze=mix(vec3(.72,.81,.98),vec3(1.12,1.045,.88),smoothstep(-.26,.5,up));
	ALBEDO=COLOR.rgb*glaze*(.47+.53*smoothstep(.035,.23,facing));
	float polish = smoothstep(.74,.98,COLOR.r) * smoothstep(.48,.69,COLOR.g);
	EMISSION = COLOR.rgb * (.048 + .15*polish + .065*(1.-smoothstep(.1,.46,facing)));
	ROUGHNESS = .89 - .53 * polish;
}

shader_type spatial;
render_mode cull_disabled;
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
	vec3 glaze=mix(vec3(.67,.79,.84),vec3(1.1,1.02,.87),smoothstep(-.16,.35,up));
	ALBEDO=COLOR.rgb*glaze*(.39+.61*smoothstep(.05,.22,facing));
	ROUGHNESS = 0.92;
}

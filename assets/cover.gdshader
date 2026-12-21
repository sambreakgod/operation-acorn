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
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.92;
}

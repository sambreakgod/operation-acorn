shader_type spatial;
render_mode cull_disabled, specular_disabled;

// Model-space grain stays pinned to each moving part. Vertex alpha is a
// material tag (fur, brass/glass, cloth), never transparency.
varying vec3 local_pos;
void vertex() {
	local_pos = VERTEX;
}
void fragment() {
	float facing = clamp(abs(dot(NORMAL, VIEW)), 0., 1.);
	float rim = pow(1.0 - facing, 3.0);
	float fur = 1.0 - step(.43, COLOR.a);
	float shine = step(.43, COLOR.a) - step(.86, COLOR.a);
	vec3 dye = COLOR.rgb;
	float sweep = dot(local_pos, vec3(36., 13., 27.));
	float strand = local_pos.y * 585. + sin(sweep) * 5. - 120. * abs(local_pos.x) + local_pos.z * 47.;
	float fine = 1. - smoothstep(.6, 3.1, fwidth(strand));
	dye *= 1. + fur * fine * (.045 * sin(strand) + .03 * sin(strand * 1.63));
	vec3 edge = mix(vec3(.052,.019,.022), dye * .5, .76);
	ALBEDO = mix(edge, dye, smoothstep(.04, .24, facing));
	EMISSION = dye * (.10 + rim * (.30 + fur * .39)) + vec3(.038,.022,.018) * rim;
	ROUGHNESS = .9 - shine * .72;
}
void light() {
	float wrap = clamp(dot(NORMAL,LIGHT) * .74 + .26, 0., 1.);
	float tone = .12 + wrap * .84 + .13 * smoothstep(.32,.42,wrap);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * ATTENUATION * tone / PI;
	float half_dot = max(dot(NORMAL, normalize(LIGHT+VIEW)), 0.);
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * pow(half_dot, 42.) * mix(.22,.013,ROUGHNESS);
}

shader_type spatial;
render_mode cull_disabled, unshaded;
uniform float moon = 0.;
varying vec3 point;

void vertex() {
	point = VERTEX;
}

void fragment() {
	float bank = dot(point.xz, vec2(.77, .63));
	float slide = point.y + TIME*13.;
	float ribbon = sin(bank*3.+sin(slide*.38+bank)) + sin(bank*7.3+slide*.72);
	float froth = smoothstep(.92,1.9,ribbon) + (1.-smoothstep(9.,15.,point.y));
	vec3 water = mix(COLOR.rgb, vec3(.035,.67,.79), moon*.8);
	ALBEDO = mix(water,vec3(.86,1.,.98),min(.88,froth*.58));
}

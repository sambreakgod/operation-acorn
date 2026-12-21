shader_type spatial;
render_mode cull_disabled, specular_disabled;

// Paint dark contours directly on the curved geometry. A second silhouette
// pass would double the draw calls on phones.
void fragment() {
	float facing=abs(dot(NORMAL,VIEW));
	float edge=smoothstep(.08,.30,facing);
	float glint=smoothstep(.22,.32,facing)*(1.-smoothstep(.32,.55,facing));
	vec3 dye=COLOR.rgb;
	vec3 ink=mix(vec3(.072,.025,.039),dye*.15,.54);
	ALBEDO=mix(ink,dye,edge);
	EMISSION=dye*(.074+.13*glint)+vec3(.055,.034,.01)*glint;
	ROUGHNESS=.77;
}

void light() {
	float facing=dot(NORMAL,LIGHT);
	float tone=.12+.41*smoothstep(-.22,.06,facing)+.49*smoothstep(.34,.55,facing);
	float shine=smoothstep(.948,.998,dot(NORMAL,normalize(LIGHT+VIEW)));
	DIFFUSE_LIGHT+=ALBEDO*LIGHT_COLOR*ATTENUATION*tone/PI;
	SPECULAR_LIGHT+=LIGHT_COLOR*ATTENUATION*shine*.037;
}

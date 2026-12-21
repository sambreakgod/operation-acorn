shader_type spatial;
render_mode cull_disabled;

// The narrow coloured rim catches light on round edges without a second pass.
// Keep pigments stable on the shaded side, especially in the blue night light.
void fragment() {
	float facing = clamp(abs(dot(NORMAL, VIEW)), 0., 1.);
	float edge = smoothstep(.045, .235, facing);
	float rim = (1. - smoothstep(.17, .61, facing)) * edge;
	vec3 dye = COLOR.rgb;
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.)).y;
	vec3 bounce = mix(vec3(.74,.85,1.04), vec3(1.06,1.015,.91), smoothstep(-.65,.62,up));
	ALBEDO = mix(dye * vec3(.32,.24,.39), dye, edge) * bounce;
	EMISSION = dye * (.085 + .16 * rim) + vec3(.061,.046,.024) * rim;
	// Match only the bright brass accents, leaving bark and cloth matte.
	float brass = smoothstep(.76,.96,dye.r) * smoothstep(.5,.71,dye.g) * (1.-smoothstep(.28,.54,dye.b));
	ROUGHNESS = .84 - brass * .56;
}

void light() {
	float facing = dot(NORMAL,LIGHT);
	float wrap = clamp(.28 + .72 * facing, 0., 1.);
	float tone = .09 + wrap * .91 + .10 * smoothstep(.06,.27,facing);
	float shine = smoothstep(.92,.998,dot(NORMAL, normalize(LIGHT+VIEW)));
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * ATTENUATION * tone / PI;
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * shine * mix(.18,.008,ROUGHNESS);
}

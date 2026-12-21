shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;

// UV follows the curl. Vary the width and colour of individual locks without
// adding more geometry or relying on a texture that changes with the camera.
void fragment() {
	float flow=UV.x*6.2831853+.23*sin(UV.y*3.2+UV.x*1.7);
	float line=sin(flow*3.+.7*sin(flow+UV.y*1.2));
	float fine=sin(flow*7.+1.8*cos(flow*2.));
	float coverage=1.-smoothstep(.19,.68,fwidth(UV.x));
	float fringe=pow(1.-abs(dot(NORMAL,VIEW)),3.);
	float tint=.98+.07*sin(flow)+coverage*(.075*line+.047*fine);
	ALBEDO=COLOR.rgb*tint;
	EMISSION=COLOR.rgb*fringe*.145;
	ROUGHNESS=1.;
}

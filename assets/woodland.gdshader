shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;

uniform bool foliage = false;
varying vec3 world;
varying vec3 local;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(.1031,.1030,.0973));
	q += dot(q,q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float patches(vec2 p) {
	vec2 a=floor(p);
	vec2 t=smoothstep(vec2(0.0),vec2(1.0),fract(p));
	return mix(mix(hash(a),hash(a+vec2(1,0)),t.x),
		mix(hash(a+vec2(0,1)),hash(a+vec2(1,1)),t.x),t.y);
}

void vertex() {
	local = VERTEX;
	world = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	if (foliage) {
		VERTEX.x += sin(2.1*TIME + world.z + world.x*.61)*.11*clamp(VERTEX.y,0.0,1.0);
	}
}

void fragment() {
	if (foliage) {
		float coverage = smoothstep(.54,1.75,length(VERTEX));
		if (coverage < hash(floor(FRAGCOORD.xy))) discard;
	}
	// Small mineral flecks and narrow vertical grain on bark.
	vec2 uv = vec2(world.x + world.y*.165,world.z - world.y*.26);
	float grain = hash(floor(uv*19.0));
	float tile = patches(uv*3.2);
	float sun = patches(world.xz*.5 + world.y*.12 + vec2(TIME*.043,0.0));
	float tone = .83 + tile*.18 + grain*.10;
	tone *= .91 + .24*smoothstep(.49,.8,sun);
	if (foliage) tone *= .76+.3*smoothstep(.0,.38,local.y);
	ALBEDO = COLOR.rgb*tone;
	ROUGHNESS = 1.0;
}

shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;

#include "res://assets/view_clearance.gdshaderinc"

uniform vec3 scout = vec3(0.,-1000.,0.);
uniform bool terrain = false;
uniform bool foliage = false;
uniform float gust = 0.0;
uniform bool autumn = false;
uniform float moon = 0.;
uniform float wet = 0.0;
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
	// Alpha tags, independent of the surface's opacity: crown .25, fungus .5.
	// Near and distant oaks use the same palette and do not pop at the LOD seam.
	if (COLOR.a < .35) {
		vec3 summer = mix(vec3(.042,.34,.28), vec3(.68,.89,.18), COLOR.g);
		vec3 harvest = mix(vec3(.78,.115,.055), vec3(1.,.85,.13), COLOR.g);
		COLOR.rgb = mix(autumn ? harvest : summer,vec3(.023,.28,.31),.51*moon) * (.81+.21*COLOR.r);
	} else if (COLOR.a < .65) {
		COLOR.rgb = mix(COLOR.rgb,vec3(.043,.65,.69),moon);
	}
	if (foliage) {
		VERTEX.x += sin(2.1*TIME + world.z + world.x*.61)*(.11+.25*gust)*clamp(VERTEX.y,0.0,1.0);
		VERTEX.z += cos(1.7*TIME + world.x*.56 + world.z*.44)*(.09+.19*gust)*clamp(VERTEX.y,0.0,1.0);
	}
}

void fragment() {
	if (PROJECTION_MATRIX[3][3] == 0.0 && blocks_scout(VERTEX, FRAGCOORD.xy, world.y)) discard;
	if (foliage) {
		float coverage = smoothstep(.54,1.75,length(VERTEX));
		if (coverage < hash(floor(FRAGCOORD.xy))) discard;
	}
	// Small mineral flecks and narrow vertical grain on bark.
	vec2 uv = vec2(world.x + world.y*.165,world.z - world.y*.26);
	float grain = mix(hash(floor(uv*27.0)),.5,smoothstep(4.,14.,length(VERTEX)));
	float tile = patches(uv*3.2);
	float sun = patches(world.xz*.5 + world.y*.12 + vec2(TIME*.043,0.0));
	float tone = .87 + tile*.16 + grain*.058;
	float openings = patches(world.xz*.17 + vec2(.011*TIME,.017*TIME));
	float dapple = smoothstep(.425,.56,sun*.53 + openings*.47);
	tone *= .72 + .38*dapple;
	vec3 delta=world-scout;
	float contact=(1.-smoothstep(.12,.83,length(delta.xz*vec2(1.1,.94))))*(1.-smoothstep(.13,1.1,abs(delta.y)));
	tone *= 1.0-.44*contact;
	if (foliage) tone *= .76+.3*smoothstep(.0,.38,local.y);
	vec3 light = mix(vec3(.65,.89,1.12),vec3(1.14,1.055,.83),dapple);
	if (!foliage && !terrain && COLOR.a>.75 && length(VERTEX)<28.) {
		float bark = smoothstep(.42,.78,1.0-abs((INV_VIEW_MATRIX * vec4(NORMAL,0.0)).y));
		float lines = patches(world.xz*6.7 + world.y*.35 + tile*.48);
		float cracks = smoothstep(.63,.82,lines);
		float ridge = smoothstep(.42,.56,lines) * (1.-cracks);
		tone *= 1.0 + bark*(ridge*.122 - cracks*.36);
	}
	vec3 base=COLOR.rgb;
	if (terrain) {
		float trail=smoothstep(.37,.63,UV.x+(tile-.5)*.34+(grain-.5)*.065);
		vec3 soil=mix(vec3(.44,.189,.102),vec3(.84,.556,.304),.34+.45*UV.x+.21*tile);
		if (!OUTPUT_IS_SRGB) soil=pow(soil,vec3(2.2));
		// Feather a band of yellow-green shoots into the beaten earth.
		float verge=1.-smoothstep(.032,.21,abs(UV.x+(tile-.5)*.31-.39));
		base=mix(base,vec3(.69,.81,.22),.32*verge);
		base=mix(base,soil,trail);
		tone*=1.-.19*trail*(1.-trail)*4.;
		tone+=.085*smoothstep(.89,.97,grain)*trail;
	}
	// Deep blue-green undersides with honey-coloured edges at canopy breaks.
	float slope=(INV_VIEW_MATRIX*vec4(NORMAL,0.)).y;
	vec3 glaze=mix(vec3(.64,.81,.96),vec3(1.06,1.03,.92),smoothstep(-.1,.42,slope));
	float contour=smoothstep(.045,.23,abs(dot(NORMAL,VIEW)));
	// At night keep the trail value contrast, with indigo reflected light.
	vec3 wash=mix(light*glaze,vec3(.67,.86,1.23),moon*.76);
	vec3 pigment=base*tone*wash;
	if(!terrain) pigment*=.55+.45*contour;
	ALBEDO = max(mix(vec3(dot(pigment,vec3(.3,.58,.12))),pigment,1.16),vec3(.016));
	ALBEDO *= 1.0-.16*wet;
	float edge = contour * (1.-smoothstep(.19,.55,abs(dot(NORMAL,VIEW))));
	EMISSION = base * ((terrain ? .035 : .055 + .13*edge) + moon*.07);
	if (COLOR.a < .35) {
		// Sun through the thin crown tips.
		EMISSION += base * (.065+.145*dapple) * (1.-moon);
	} else if (COLOR.a < .65) {
		EMISSION += moon * vec3(.022,.38,.44) * (.73+.24*tile+.29*edge);
	}
	ROUGHNESS = 1.0-.68*wet;
}

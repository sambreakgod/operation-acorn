shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D canopy : filter_linear, repeat_disable;
uniform vec3 sky : source_color = vec3(.33,.81,1.);
uniform float reflected = 0.0;
uniform float night = 0.;
uniform vec3 ring_a = vec3(0.,0.,5.);
uniform vec3 ring_b = vec3(0.,0.,5.);
varying vec2 offset;
varying vec3 position_world;

void vertex() {
	offset = VERTEX.xz;
	position_world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float ripple(vec3 ring) {
	float r = length(offset-ring.xy) - .13 - ring.z*1.48;
	return (1.-smoothstep(.4,1.25,ring.z))*(1.-smoothstep(.012,.055,min(abs(r),abs(r+.23))));
}

void fragment() {
	vec2 p=offset;
	float t=TIME;
	vec3 eye=normalize(CAMERA_POSITION_WORLD-position_world);
	float edge=length(p);
	float facing=clamp(eye.y,0.,1.);
	float a=sin(p.y*6.7+p.x*1.1+t*1.54+sin(p.x*2.7-t));
	float b=cos(p.x*3.8-p.y*9.5-t*1.91);
	float c=sin(p.x*1.8+p.y*13.4+t*2.6+a);
	float wake=ripple(ring_a)+ripple(ring_b);
	vec2 drift=vec2(a+b,.6*c-a)*(.006+.005*wake);
	vec3 reflected_sky=sky;
	if (reflected > .001) reflected_sky=mix(sky,texture(canopy,clamp(SCREEN_UV+drift,vec2(.002),vec2(.998))).rgb,reflected);
	vec3 water=mix(vec3(.01,.48,.67),vec3(.12,.85,.73),smoothstep(2.,10.4,edge+.25*a));
	// A narrow band of moonlit shallows reads even under the canopy.
	vec3 lagoon=mix(vec3(.016,.118,.26),vec3(.038,.58,.59),smoothstep(3.6,10.3,edge+.27*c));
	water=mix(water,lagoon,night);
	vec3 col=mix(water,reflected_sky,.19+.33*pow(1.-facing,2.));
	float fleck=smoothstep(1.98,2.42,a+.75*b+.77*c);
	float shore=1.-smoothstep(.02,.15,abs(edge+.07*a-10.14));
	float streak=smoothstep(1.68,1.94,a+c)*(.18+.14*night);
	col+=mix(vec3(.79,1.,.95),vec3(.21,.94,1.),night)*(fleck+.84*wake+.6*shore+streak)*(1.-.22*night);
	ALBEDO=col;
	ALPHA=(.86-.21*facing)*smoothstep(-.08,.12,CAMERA_POSITION_WORLD.y-position_world.y);
}

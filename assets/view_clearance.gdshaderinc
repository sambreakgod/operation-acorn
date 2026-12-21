// Positive depths in camera space. A negative value disables the cutout in
// the treehouse and other scenes that share the woodland shader.
uniform vec2 clearance = vec2(-1.0, 0.0);

uniform bool rescue = false;

bool blocks_scout(vec3 point, vec2 pixel, float height) {
	float depth = -point.z;
	if (depth >= clearance.x || (!rescue && height < clearance.y)) return false;
	if (rescue) {
		// The post-raid tracking shot can cross a canopy. Fade foreground
		// scenery across the frame instead of cutting a circle around the bird.
		float fade = smoothstep(clearance.x-1.2,clearance.x,depth);
		return fract(52.982*fract(dot(floor(pixel),vec2(.06711,.00584)))) >= fade;
	}
	// Only clear a vertical window around the scout and crosshair. At the
	// lens it fills the frame, so a protruding root can't cover the screen.
	vec2 lateral = point.xy * vec2(1.0, 0.76);
	float edge = dot(lateral, lateral);
	float radius = 0.98 + 0.065 * depth;
	if (edge > radius * radius) return false;
	float fade = smoothstep(0.60, 1.0, edge / (radius * radius));
	float noise = fract(52.982 * fract(dot(floor(pixel), vec2(0.06711, 0.00584))));
	return noise >= fade;
}

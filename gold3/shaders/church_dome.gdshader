shader_type spatial;
render_mode cull_disabled, unshaded;

uniform sampler2D lancets : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D star_rose : source_color, filter_linear_mipmap, repeat_disable;
varying vec3 vault_position;

void vertex() {
	vault_position = VERTEX;
	// The vault springs from a rectangular cornice and rounds out above it.
	vec2 foot = VERTEX.xz;
	float corner = length(foot) / max(max(abs(foot.x), abs(foot.y)), 0.0001);
	VERTEX.xz *= mix(corner, 1.0, smoothstep(0.0, 0.80, VERTEX.y));
}

void fragment() {
	if (vault_position.y <= 0.00001) {
		discard;
	}
	vec3 direction = normalize(vault_position);
	float latitude = asin(clamp(direction.y, 0.0, 1.0));
	float angle = atan(direction.z, direction.x + 0.00001);
	const float rose_edge = 1.07;

	// Unwrap the front-facing lancet in the reference along its converging jambs.
	float bay = fract(angle * 16.0 / TAU + 0.5) - 0.5;
	float rise = clamp(latitude / rose_edge, 0.0, 1.0);
	float half_width = mix(47.0, 18.0, rise);
	vec2 window_pixel = vec2(325.0 + 2.0 * bay * half_width, mix(225.0, 80.0, rise));
	vec3 glass = texture(lancets, window_pixel / vec2(650.0, 276.0)).rgb;

	// A planar projection keeps the stellar rose continuous across the pole.
	vec2 rose_pixel = vec2(325.0, 138.0) + direction.xz * (125.0 / cos(rose_edge));
	vec3 rose = texture(star_rose, rose_pixel / vec2(650.0, 276.0)).rgb;
	float rim_distance = abs(latitude - rose_edge);
	float rib_distance = (0.5 - abs(bay)) * length(direction.xz) * (TAU / 16.0);
	float seam = min(rim_distance, latitude < rose_edge ? rib_distance : 1.0);
	vec3 lead = mix(vec3(0.032, 0.029, 0.057), vec3(0.16, 0.15, 0.22),
		exp(-pow(abs(seam - 0.007) / 0.0028, 2.0)));
	vec3 pane = mix(glass, rose, smoothstep(rose_edge - 0.003, rose_edge + 0.003, latitude));
	// Diffused glass picks up the softer mineral palette of the nave.
	pane = mix(vec3(dot(pane, vec3(0.2126, 0.7152, 0.0722))), pane, 0.80);
	// Glass darkens in the reveal where it meets the projecting stone.
	float reveal = smoothstep(0.014, 0.075, seam);
	float skylight = mix(0.60, 0.92, smoothstep(0.0, rose_edge, latitude));
	ALBEDO = mix(lead, pane * mix(0.50, 1.0, reveal) * skylight, smoothstep(0.009, 0.015, seam));
}

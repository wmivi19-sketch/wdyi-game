shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D artwork : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 tint : source_color = vec4(0.91, 0.83, 0.70, 1.0);
// 0 draws the stone portal, -1 and 1 draw the hinged leaves.
uniform int part = 0;

void fragment() {
	vec4 paint = texture(artwork, UV) * tint;
	// Trace the inner wooden arch in a 320 x 480 reference of the artwork.
	vec2 p = UV * vec2(320.0, 480.0);
	float rise = max(208.0 - p.y, 0.0);
	float half_width = sqrt(max(125.42 * 125.42 - rise * rise, 0.0)) - 54.42;
	bool wood = abs(p.x - 160.0) <= half_width && p.y <= 469.0;
	if (part == 0 && wood) {
		paint.rgb = vec3(0.009, 0.007, 0.006);
	} else if (part != 0 && (!wood || ((p.x < 160.0) != (part < 0)))) {
		discard;
	}
	ALBEDO = paint.rgb;
	ALPHA = paint.a;
	ALPHA_SCISSOR_THRESHOLD = 0.12;
}

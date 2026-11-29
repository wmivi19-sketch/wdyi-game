shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec3 light_color : source_color = vec3(0.56, 0.73, 0.86);
uniform float strength = 0.22;
uniform bool beam = false;
void fragment() {
	vec2 edge = smoothstep(vec2(0.0), vec2(0.16), UV)
		* smoothstep(vec2(0.0), vec2(0.16), 1.0 - UV);
	float mask = edge.x * edge.y;
	if (beam) {
		mask *= (1.0 - UV.y) * (0.7 + 0.3 * sin(UV.x * 9.0 + UV.y * 3.0));
	} else {
		float vertical = smoothstep(0.018, 0.052, abs(UV.x - 0.5));
		float horizontal = smoothstep(0.014, 0.045, abs(UV.y - 0.5));
		mask *= vertical * horizontal;
	}
	ALBEDO = light_color;
	ALPHA = mask * strength;
}

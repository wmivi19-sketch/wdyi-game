shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float strength : hint_range(0.0, 1.0) = 0.32;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float falloff = pow(1.0 - smoothstep(0.22, 1.0, length(p)), 1.3);
	ALBEDO = vec3(0.035, 0.024, 0.018);
	ALPHA = falloff * strength;
}

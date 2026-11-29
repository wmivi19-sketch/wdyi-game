shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;

uniform float strength : hint_range(0.0, 1.0) = 0.5;

void fragment() {
	float radius = length((UV - 0.5) * 2.0);
	ALBEDO = vec3(0.08, 0.055, 0.045);
	ALPHA = strength * (1.0 - smoothstep(0.06, 1.0, radius));
}

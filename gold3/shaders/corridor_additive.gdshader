shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

uniform sampler2D effect_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float strength : hint_range(0.0, 5.0) = 1.0;
uniform float flicker : hint_range(0.0, 1.0) = 0.0;
uniform float phase = 0.0;
uniform float sway : hint_range(0.0, 1.0) = 0.0;
uniform float dust_drift : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	VERTEX.x += sin(TIME * 0.35 + phase) * 0.045 * dust_drift;
	VERTEX.y += sin(TIME * 0.28 + phase) * 0.055 * dust_drift;
}

void fragment() {
	vec2 uv = UV;
	uv.x += sin(TIME * 5.1 + phase + uv.y * 1.5) * (1.0 - uv.y) * 0.018 * sway;
	vec4 sample_color = texture(effect_texture, uv);
	float pulse = 1.0 + flicker * (0.55 * sin(TIME * 7.1 + phase) + 0.25 * sin(TIME * 13.7 + phase * 1.3));
	ALBEDO = sample_color.rgb * tint.rgb * strength * pulse;
	ALPHA = clamp(sample_color.a * tint.a, 0.0, 1.0);
}

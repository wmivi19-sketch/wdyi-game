shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 beam_color : source_color = vec4(1.0, 0.79, 0.44, 0.12);
void fragment() {
	float spread = mix(0.56, 1.0, UV.y);
	float across = (UV.x - 0.5) / spread;
	float edge = 1.0 - smoothstep(0.07, 0.5, abs(across));
	float fade = smoothstep(0.0, 0.08, UV.y) * (1.0 - smoothstep(0.36, 1.0, UV.y));
	float streak = 0.88 + 0.12 * cos(across * 21.0);
	ALBEDO = beam_color.rgb;
	ALPHA = edge * fade * streak * beam_color.a;
}

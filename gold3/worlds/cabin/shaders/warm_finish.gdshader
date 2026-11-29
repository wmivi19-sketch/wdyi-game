shader_type canvas_item;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
void fragment() {
	vec3 color = texture(screen_texture, SCREEN_UV).rgb;
	float luma = dot(color, vec3(0.2126, 0.7152, 0.0722));
	float highlight = smoothstep(0.62, 0.99, luma);
	color = mix(color, vec3(luma), 0.09 * highlight) * (1.0 - 0.07 * highlight);
	float vignette = smoothstep(0.32, 0.75, length((SCREEN_UV - vec2(0.5, 0.46)) * vec2(1.0, 0.83)));
	color *= mix(vec3(1.02, 1.005, 0.99), vec3(0.92, 0.94, 0.97), vignette);
	COLOR = vec4(color, 1.0);
}

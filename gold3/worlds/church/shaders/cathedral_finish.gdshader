shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
void fragment() {
	vec3 original = textureLod(screen_texture, SCREEN_UV, 0.0).rgb;
	vec3 glow = max(textureLod(screen_texture, SCREEN_UV, 3.0).rgb - vec3(0.67), vec3(0.0));
	float luma = dot(original, vec3(0.2126, 0.7152, 0.0722));
	vec3 grade = mix(original * vec3(0.96, 1.01, 1.06), original, smoothstep(0.12, 0.53, luma));
	grade = mix(grade, vec3(luma), 0.10 * smoothstep(0.66, 0.98, luma));
	vec2 center = (SCREEN_UV - vec2(0.5, 0.43)) * vec2(1.0, 0.82);
	float vignette = smoothstep(0.25, 0.68, length(center));
	// A thin grey dawn hangs over the stone; brass and candlelight still read warm.
	float veil = (1.0 - smoothstep(0.28, 0.83, luma)) * 0.14;
	grade = mix(grade, vec3(luma * 0.83, luma * 0.92, luma + 0.07), veil);
	grade *= vec3(0.88, 0.91, 0.95);
	COLOR = vec4((grade + glow * 0.24) * (1.0 - 0.16 * vignette), 1.0);
}

shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D floor_texture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
// Continue the original slab's metre-to-UV ratio across the forehall joint.
uniform vec2 longitudinal_uv = vec2(1.0, 0.0);
void vertex() {
	UV.y = UV.y * longitudinal_uv.x + longitudinal_uv.y;
}
void fragment() {
	// Trim the transparent export margins in UV space, without altering the asset.
	vec2 uv = vec2(mix(0.055, 0.945, UV.x), mix(0.035, 0.965, fract(UV.y * 1.6)));
	vec2 uv_scale = vec2(0.2 / 0.18, 0.93 * 1.6);
	if (UV.x < 0.41) {
		uv.x = mix(0.065, 0.37, fract(UV.x / 0.41 * 3.0));
		uv.y = mix(0.04, 0.96, fract(UV.y * 4.8));
		uv_scale = vec2(0.305 * 3.0 / 0.41, 0.92 * 4.8);
	} else if (UV.x > 0.59) {
		uv.x = mix(0.63, 0.935, fract((UV.x - 0.59) / 0.41 * 3.0));
		uv.y = mix(0.04, 0.96, fract(UV.y * 4.8));
		uv_scale = vec2(0.305 * 3.0 / 0.41, 0.92 * 4.8);
	} else {
		uv.x = mix(0.4, 0.6, (UV.x - 0.41) / 0.18);
	}
	// Use derivatives before fract so tile edges do not select a coarse mip.
	vec3 stone = textureGrad(floor_texture, uv, dFdx(UV) * uv_scale, dFdy(UV) * uv_scale).rgb;
	// Lay a cool limestone field beneath the warm brass aisle inlays.
	float value = dot(stone, vec3(0.299, 0.587, 0.114));
	vec3 limestone = value * vec3(0.52, 0.55, 0.60);
	float aisle = 1.0 - smoothstep(0.085, 0.091, abs(UV.x - 0.5));
	float inlay = smoothstep(0.10, 0.31, stone.r - stone.g) * aisle;
	vec3 brass = vec3(0.84, 0.66, 0.37) * (0.30 + value * 0.7);
	vec3 paving = mix(limestone, brass, inlay);
	float border = 1.0 - smoothstep(0.0005, 0.0017, abs(abs(UV.x - 0.5) - 0.088));
	ALBEDO = mix(paving * mix(0.80, 1.15, aisle), brass, border * 0.8);
}

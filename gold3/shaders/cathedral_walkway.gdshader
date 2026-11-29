shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D stone_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D projection_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform float projection_energy : hint_range(0.0, 4.0) = 0.9;
varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 stone = texture(stone_texture, world_position.xz / 3.5).rgb;
	float along = (world_position.x + 4.0) / 7.0;
	float center = floor((world_position.z + 20.0) / 5.0) * 5.0 - 17.5;
	float across = (world_position.z - center + along * 1.15) / 4.2 + 0.5;
	vec4 glass = texture(projection_texture, vec2(across, along));
	vec2 edge = smoothstep(vec2(0.0), vec2(0.06), vec2(across, along))
		* smoothstep(vec2(0.0), vec2(0.06), 1.0 - vec2(across, along));
	float joints = smoothstep(0.12, 0.55, dot(stone, vec3(0.333)));
	vec3 tinted_glass = mix(pow(glass.rgb, vec3(1.3)), vec3(dot(glass.rgb, vec3(0.333))) * vec3(1.1, 0.69, 0.30), 0.32);
	float threshold = exp(-length((world_position.xz - vec2(0.0, -18.9)) / vec2(2.6, 2.0)) * 2.0);
	// Keep the projection in the stone grain and light the door threshold gently.
	ALBEDO = stone * vec3(0.37, 0.35, 0.33);
	EMISSION = tinted_glass * glass.a * edge.x * edge.y * projection_energy * mix(0.24, 1.0, joints)
		+ stone * vec3(0.24, 0.13, 0.054) * threshold;
	ROUGHNESS = mix(0.89, 0.70, joints);
	SPECULAR = 0.20;
}

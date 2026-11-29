shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D stone_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D projection_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform float bay_spacing = 5.0;
uniform float first_window_x = -17.5;
uniform float projection_energy : hint_range(0.0, 4.0) = 1.75;
varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 stone = texture(stone_texture, world_position.xz / 4.8).rgb;
	float index = floor((world_position.x - first_window_x + 2.5) / bay_spacing);
	float center = first_window_x + index * bay_spacing;
	float along = (world_position.z - 0.28) / 5.1;
	float across = (world_position.x - center - along * 1.25) / 4.4 + 0.5;
	vec4 glass = texture(projection_texture, vec2(across, along));
	float bounds = step(0.0, along) * step(along, 1.0) * step(0.0, across) * step(across, 1.0);
	bounds *= step(-0.5, index) * step(index, 7.5);
	// The existing artwork provides the optical pattern; stone joints remain visible.
	float joints = smoothstep(0.12, 0.55, dot(stone, vec3(0.333)));
	vec3 projected_light = pow(glass.rgb, vec3(1.35)) * glass.a * bounds * projection_energy * mix(0.30, 1.0, joints);
	ALBEDO = stone * vec3(0.36, 0.40, 0.52);
	EMISSION = projected_light;
	ROUGHNESS = 0.68;
	SPECULAR = 0.16;
}

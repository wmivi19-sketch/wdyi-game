shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float highlighted_section = -1.0;
uniform bool marble = true;
uniform sampler2D masonry : source_color, filter_nearest, repeat_enable;
uniform vec2 column_reveal = vec2(9999.0);
uniform vec2 camera_pitch;

varying vec3 local_position;

float hash_cell(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float stone_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 offset = fract(p);
	vec2 weight = offset * offset * (3.0 - 2.0 * offset);
	return mix(
		mix(hash_cell(cell), hash_cell(cell + vec2(1.0, 0.0)), weight.x),
		mix(hash_cell(cell + vec2(0.0, 1.0)), hash_cell(cell + vec2(1.0)), weight.x),
		weight.y
	);
}

void vertex() {
	local_position = VERTEX;
}

void fragment() {
	vec3 p = local_position;
	if (UV.x < -2.0) {
		vec2 projected = vec2(p.x, dot(p.yz, vec2(camera_pitch.x, -camera_pitch.y)));
		float distance_to_player = length((projected - column_reveal) / vec2(1.0, 1.06));
		if (hash_cell(floor(FRAGCOORD.xy)) >= smoothstep(24.0, 44.0, distance_to_player)) {
			discard;
		}
	}
	vec2 grain_position = p.xy + p.z * vec2(0.24, 0.81);
	float grain = hash_cell(floor(grain_position * 0.83));
	float cloud = stone_noise(grain_position * 0.048);
	float surface = 0.87 + grain * 0.11 + cloud * 0.15;

	if (UV.y > 3.5) {
		vec2 tread = p.xz + vec2(p.y * 0.16, 0.0);
		float worn = stone_noise(tread * 0.075);
		if (marble) {
			float vein = abs(sin(p.x * 0.050 - p.z * 0.082 + worn * 3.6));
			surface = 0.89 + grain * 0.10 + worn * 0.11 - (1.0 - smoothstep(0.03, 0.20, vein)) * 0.15;
		} else {
			float chip = smoothstep(0.64, 0.84, stone_noise(tread * 0.27));
			surface = 0.88 + worn * 0.16 + grain * 0.10 - chip * 0.18;
		}
	} else if (UV.y > 2.5) {
		// Echo the existing realm masonry on the load-bearing stonework.
		vec2 block_uv = vec2(p.x * 0.78 + p.z * 0.57, -p.y) / vec2(159.0, 48.0);
		vec3 block = texture(masonry, block_uv).rgb;
		float shade = dot(block, vec3(0.299, 0.587, 0.114));
		surface *= 0.66 + shade * 0.59;
	} else if (UV.y > 1.5) {
		surface = 0.83 + grain * 0.10 + smoothstep(0.47, 0.85, cloud) * 0.20;
	} else if (marble) {
		float swirl = p.x * 0.057 + p.y * 0.21 - p.z * 0.105 + cloud * 2.7;
		float seam = abs(sin(swirl + stone_noise(grain_position * 0.11) * 0.38));
		surface *= 1.0 - (1.0 - smoothstep(0.025, 0.28, seam)) * 0.16;
	} else {
		float pits = stone_noise(grain_position * 0.21);
		surface *= 0.90 + smoothstep(0.18, 0.61, pits) * 0.13;
	}

	float high = smoothstep(-320.0, 345.0, p.y);
	float near_side = smoothstep(-170.0, 105.0, p.z);
	vec3 shaft_light;
	if (marble) {
		shaft_light = mix(vec3(0.60, 0.80, 0.82), vec3(1.12, 1.04, 0.89), high);
		float landing = 1.0 - smoothstep(26.0, 320.0, length((p.xy - vec2(292.0, -318.0)) * vec2(0.78, 1.0)));
		shaft_light += landing * vec3(0.22, 0.10, 0.026);
	} else {
		float torch = 1.0 - smoothstep(15.0, 235.0, length((p.xy - vec2(263.0, 78.0)) * vec2(0.82, 1.0)));
		float clinic = smoothstep(10.0, 260.0, p.y);
		shaft_light = mix(vec3(0.88, 0.71, 0.82), vec3(0.72, 1.05, 1.08), clinic);
		shaft_light += torch * (1.0 - clinic) * vec3(0.27, 0.095, 0.012);
	}

	vec3 stone = COLOR.rgb * surface * shaft_light * mix(0.70, 1.09, near_side);
	if (UV.y > 0.5 && UV.y < 1.5 && abs(UV.x - highlighted_section) < 0.25) {
		vec3 accent = marble ? vec3(0.95, 0.86, 0.65) : vec3(0.85, 0.58, 0.42);
		stone = mix(stone, accent, 0.32);
	}
	ALBEDO = stone;
}

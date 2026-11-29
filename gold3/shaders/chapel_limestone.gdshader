shader_type spatial;
render_mode cull_disabled;

uniform vec4 stone : source_color = vec4(0.91, 0.89, 0.82, 1.0);
uniform sampler2D stone_detail : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D lancet : source_color, filter_linear_mipmap;
uniform vec2 course = vec2(1.6, 0.64);
uniform float joint_strength = 0.12;
uniform bool apse_wash = false;
varying vec3 world_position;
uniform float glass_light = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1,0)), f.x),
		mix(hash(i + vec2(0,1)), hash(i + vec2(1,1)), f.x), f.y);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = UV / course;
	p.x += mod(floor(p.y), 2.0) * 0.5;
	vec2 edges = (0.5 - abs(fract(p) - 0.5)) * course;
	float seam = 1.0 - smoothstep(0.009, 0.009 + max(fwidth(UV.x), fwidth(UV.y)), min(edges.x, edges.y));
	float grain = 0.96 + 0.032 * noise2(UV * 2.5) + 0.021 * hash(floor(p));
	// Pick a patch from the same painted stone used throughout the nave.
	vec2 patch = vec2(0.365, 0.381) + fract(p) * vec2(0.196, 0.089);
	float mineral = dot(textureGrad(stone_detail, patch, dFdx(UV/course)*vec2(.196,.089),
		dFdy(UV/course)*vec2(.196,.089)).rgb, vec3(.30,.59,.11));
	float variation = (mineral - .42) * mix(.34,.74,glass_light);
	ALBEDO = stone.rgb * (grain + variation - joint_strength * seam);
	EMISSION = ALBEDO * 0.14;
	if (apse_wash) {
		// Soft reflected daylight along the three lancets fades into the side bays.
		float x = abs(world_position.x);
		float dx = min(x, abs(x - 6.82));
		float dy = world_position.y - 12.2;
		float window_wash = exp(-0.08 * dx * dx - 0.016 * dy * dy);
		float sanctuary = 1.0 - smoothstep(8.0, 19.0, x);
		float fill = 0.16 + 0.30 * sanctuary + 0.54 * window_wash;
		ALBEDO *= mix(vec3(0.45, 0.48, 0.55), vec3(1.0), fill);
		// Deposits follow the sanctuary floor and collect under the window sills.
		vec2 wall = world_position.xy;
		float mottling = 0.65 * noise2(wall * 0.65) + 0.35 * noise2(wall * 3.7);
		float floor_y = 2.3 * (1.0 - smoothstep(14.0, 14.6, x));
		float foot = 1.0 - smoothstep(0.0, 0.65 + 2.4 * mottling, wall.y - floor_y);
		float streak = smoothstep(0.42, 0.76, noise2(wall * vec2(5.5, 0.62)));
		float below_sill = 8.1 - wall.y;
		float runoff = step(0.0, below_sill) * (1.0 - smoothstep(0.0, 2.3, below_sill))
			* (1.0 - smoothstep(1.5, 2.4, dx)) * streak;
		float joint = 1.0 - smoothstep(0.015, 0.09, min(edges.x, edges.y));
		float deposit = 0.40 * foot * mottling + 0.20 * runoff + 0.15 * joint * mottling;
		ALBEDO *= vec3(1.0) - deposit * vec3(0.73, 0.86, 1.0);
		ALBEDO *= 1.0 + 0.13 * (mottling - 0.5);
		EMISSION = ALBEDO * (0.16 + 0.14 * window_wash);
	}
	if (glass_light > 0.0) {
		// Stretch each lancet across the stone from its own window bay.
		float across = (UV.y - .64) / 4.10;
		float along = fract(UV.x / 4.2306 + (1.0-across)*.16) - .5;
		vec2 glass_uv = vec2(.50 + along*1.23, mix(.035,.945,across));
		vec4 pane = texture(lancet, clamp(glass_uv, vec2(0), vec2(1)), 1.8);
		float rim = 1.0 - smoothstep(.13,.21,abs(along));
		float mask = smoothstep(0.0,.10,across)*(1.0-smoothstep(.91,1.0,across))*rim*pane.a;
		EMISSION += glass_light * mask * pane.rgb * pane.rgb * vec3(.64,.55,.53);
	}
	ROUGHNESS = 0.86;
}

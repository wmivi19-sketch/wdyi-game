shader_type canvas_item;
render_mode unshaded;

uniform vec3 shadow_tint : source_color = vec3(0.14, 0.18, 0.23);
uniform vec3 light_tint : source_color = vec3(0.97, 0.85, 0.65);
uniform float strength = 0.0;
uniform float patina = 0.0;
uniform int connection = 0;
uniform bool painted_floor = false;
uniform float floor_y = 288.0;
uniform float floor_front_depth = 38.0;
uniform float alpha_cutoff = 0.0;

varying vec2 world;
varying vec4 tint;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	tint = COLOR;
}

float grain(vec2 point) {
	return fract(sin(dot(point, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec3 paint = COLOR.rgb;
	if (painted_floor) {
		float depth = world.y - floor_y;
		float worn = smoothstep(-35.0, -9.0, depth) *
			(1.0 - smoothstep(floor_front_depth - 12.0, floor_front_depth, depth));
		if (worn > 0.0) {
			// Soften sharp repeating joins and vary the light in broad, uneven patches.
			vec3 nearby = texture(TEXTURE, UV + vec2(2.0, 1.0) * TEXTURE_PIXEL_SIZE).rgb;
			nearby += texture(TEXTURE, UV - vec2(2.0, 1.0) * TEXTURE_PIXEL_SIZE).rgb;
			float wear = sin(world.x * 0.028 + sin(world.y * 0.11)) *
				sin(world.x * 0.013 - world.y * 0.083);
			paint = mix(paint, nearby * tint.rgb * 0.5, worn * 0.22);
			paint *= 1.0 + wear * worn * 0.095;
		}
	}
	float luminance = dot(paint, vec3(0.299, 0.587, 0.114));
	float light = smoothstep(0.23, 0.90, luminance);
	vec3 grade = mix(mix(shadow_tint, light_tint, light), paint, 0.43);
	paint = mix(paint, grade, strength);

	if (patina > 0.0) {
		vec2 pixel = floor(UV / TEXTURE_PIXEL_SIZE);
		float age = sin(pixel.x * 0.061 + sin(pixel.y * 0.127)) *
			sin(pixel.y * 0.034 + sin(pixel.x * 0.043));
		float deposits = smoothstep(0.47, 0.94, age * (0.7 + 0.3 * grain(pixel)));
		paint = mix(paint, paint * vec3(0.77, 0.76, 0.70), deposits * patina * (1.0 - light));
	}

	if (connection == 1) {
		// At the lower landing, warm light from the long street reaches into the well.
		float street = 1.0 - smoothstep(12.0, 288.0,
			length((world - vec2(612.0, 674.0)) * vec2(0.81, 1.0)));
		paint = mix(paint, paint * vec3(1.10, 0.92, 0.76) + vec3(0.26, 0.12, 0.032), street * 0.62);
	} else if (connection == 2) {
		// Clinic light lingers at the top. Below it the native iron and brick warm up.
		float depth = smoothstep(102.0, 515.0, world.y);
		vec3 teal = luminance * vec3(0.76, 1.32, 1.41) + vec3(0.019, 0.049, 0.048);
		paint = mix(teal, paint, mix(0.20, 1.0, depth));
		float lamp = 1.0 - smoothstep(20.0, 179.0, length(world - vec2(72.0, 94.0)));
		paint += vec3(0.14, 0.09, 0.044) * lamp * 0.47;
	} else if (connection == 3) {
		// The low end of the return stair carries the color of the demons' halls.
		float near_abyss = smoothstep(29.0, 332.0, world.x);
		paint = mix(paint * vec3(0.86, 0.67, 0.81), paint, near_abyss);
	} else if (connection == 4) {
		// Reflected well light reaches the sheltered half of the platform.
		float reflected = smoothstep(390.0, 603.0, world.y);
		paint = mix(paint, paint * vec3(0.73, 0.92, 0.87) + vec3(0.020, 0.038, 0.025), reflected);
	}
	COLOR.rgb = paint;
	COLOR.a *= step(alpha_cutoff, COLOR.a);
}

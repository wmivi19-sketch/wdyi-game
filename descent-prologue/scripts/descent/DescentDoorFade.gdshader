shader_type canvas_item;
render_mode unshaded;

uniform vec2 threshold = vec2(0.5);
uniform float aspect = 1.777778;
uniform vec4 shade : source_color = vec4(0.055, 0.067, 0.086, 1.0);
uniform float progress = 0.0;

void fragment() {
	// Close around the doorway and open around the arrival point.
	vec2 scale = vec2(aspect * 0.76, 1.0);
	float far_corner = length(max(threshold, 1.0 - threshold) * scale);
	float radius = mix(far_corner + 0.18, -0.18, progress);
	float distance_to_door = length((UV - threshold) * scale);
	COLOR = vec4(shade.rgb, smoothstep(radius - 0.17, radius + 0.17, distance_to_door));
}

shader_type canvas_item;

uniform vec2 floor_edges;
uniform float floor_y;
uniform float fade_amount;

varying vec2 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 from_lips = abs(world_position.x - floor_edges);
	float nearest = min(from_lips.x, from_lips.y);
	float side = 1.0 - smoothstep(21.0, 56.0, nearest);
	float height = 1.0 - smoothstep(12.0, 52.0, abs(world_position.y - floor_y));
	COLOR.a *= 1.0 - side * height * fade_amount;
}

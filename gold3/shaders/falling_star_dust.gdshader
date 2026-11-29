shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform float fall_height = 9.0;
varying float presence;

void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	float phase = fract(INSTANCE_CUSTOM.r - TIME * INSTANCE_CUSTOM.g / fall_height);
	center.y += phase * fall_height;
	center.x += sin(phase * 4.0 + INSTANCE_CUSTOM.b * 6.28) * 0.10;
	presence = smoothstep(0.0, 0.08, phase) * (1.0 - smoothstep(.93, 1.0, phase));
	vec3 view_pos = (VIEW_MATRIX * vec4(center, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(view_pos + vec3(VERTEX.xy * INSTANCE_CUSTOM.a, 0.0), 1.0);
}

void fragment() {
	float r = length(UV - .5) * 2.0;
	float core = exp(-r*r*34.0);
	ALBEDO = mix(vec3(.55,.71,.9), vec3(1.0,.96,.85), core);
	ALPHA = presence * (.16*exp(-r*r*5.2) + .83*core) * (1.0-smoothstep(.75,1.0,r));
}

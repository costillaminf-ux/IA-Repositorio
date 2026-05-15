shader_type spatial;
render_mode blend_add, depth_draw_never, cull_back;

uniform vec4 glow_tint : source_color = vec4(1.0, 0.5, 0.0, 1.0);
uniform float glow_power : hint_range(0.0, 10.0) = 2.0;
uniform float pulse_speed : hint_range(0.0, 5.0) = 1.0;
uniform float time : hint_range(0.0, 100.0) = 0.0;

void vertex() {
	float pulse = sin(time * pulse_speed + VERTEX.x * 5.0) * 0.1 + 0.9;
	VERTEX *= pulse;
}

void fragment() {
	float pulse = sin(time * pulse_speed + UV.x * 10.0) * 0.3 + 0.7;
	vec3 color = glow_tint.rgb * pulse;
	float alpha = glow_tint.a * pulse * glow_power;
	ALBEDO = color;
	ALPHA = alpha;
	EMISSION = color * alpha * 2.0;
}

void light() {
	vec3 light = ATTENUATION * DIFFUSE_LIGHT * 2.0;
	LIGHT += light;
}

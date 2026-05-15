shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded;

uniform vec3 fog_color : source_color = vec3(0.6, 0.65, 0.7);
uniform float density : hint_range(0.0, 0.1) = 0.008;
uniform float height_falloff : hint_range(0.0, 10.0) = 2.0;
uniform float noise_scale : hint_range(0.0, 10.0) = 1.0;
uniform float noise_speed : hint_range(0.0, 2.0) = 0.1;
uniform float time : hint_range(0.0, 1000.0) = 0.0;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x),
			mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x),
			mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z
	);
}

float fbm(vec3 p) {
	float value = 0.0;
	float amplitude = 0.5;
	for (int i = 0; i < 4; i++) {
		value += amplitude * noise(p);
		p *= 2.0;
		amplitude *= 0.5;
	}
	return value;
}

void fragment() {
	vec3 world_pos = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float height_factor = exp(-abs(world_pos.y) * height_falloff);
	vec3 noise_pos = world_pos * noise_scale + vec3(time * noise_speed);
	float fog_noise = fbm(noise_pos);
	float fog_density = density * height_factor * (0.5 + 0.5 * fog_noise);
	float depth = length(VERTEX);
	float fog_amount = 1.0 - exp(-fog_density * depth);
	vec3 color = fog_color * fog_amount;
	ALBEDO = color;
	ALPHA = fog_amount * 0.999;
}

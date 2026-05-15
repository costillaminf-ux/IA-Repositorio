shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 glow_color : source_color = vec4(1.0, 0.8, 0.4, 1.0);
uniform float glow_intensity : hint_range(0.0, 5.0) = 1.0;
uniform float bloom_threshold : hint_range(0.0, 2.0) = 0.8;
uniform float bloom_intensity : hint_range(0.0, 3.0) = 1.2;
uniform float pixel_size : hint_range(0.0, 0.05) = 0.005;
uniform vec3 fog_color : source_color = vec3(0.6, 0.65, 0.7);
uniform float fog_density : hint_range(0.0, 0.1) = 0.005;
uniform float depth_of_field : hint_range(0.0, 1.0) = 0.3;
uniform float vignette_intensity : hint_range(0.0, 1.0) = 0.3;

void vertex() {
	VERTEX = MODEL_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	vec3 color = ALBEDO;
	float alpha = 1.0;
	
	vec2 screen_uv = UV;
	vec2 pixel_uv = floor(screen_uv / pixel_size) * pixel_size + pixel_size * 0.5;
	
	vec3 final_color = color;
	
	float luminance = dot(final_color, vec3(0.2126, 0.7152, 0.0722));
	float bloom_mask = max(0.0, luminance - bloom_threshold);
	vec3 bloom = final_color * bloom_mask * bloom_intensity;
	final_color += bloom;
	
	float glow_mask = max(0.0, luminance - 0.5);
	vec3 glow = glow_color.rgb * glow_mask * glow_intensity;
	final_color += glow;
	
	float dist = length(screen_uv - 0.5);
	float vignette = 1.0 - dist * vignette_intensity;
	final_color *= vignette;
	
	ALBEDO = final_color;
	ALPHA = alpha;
}

void light() {
	vec3 light = ATTENUATION * DIFFUSE_LIGHT;
	LIGHT += light;
}

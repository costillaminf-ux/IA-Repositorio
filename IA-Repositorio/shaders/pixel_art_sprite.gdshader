shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, unshaded;

uniform sampler2D sprite_texture : source_color;
uniform vec2 sprite_size = vec2(16.0, 16.0);
uniform float pixel_snap : hint_range(0.0, 1.0) = 1.0;
uniform vec4 tint_color : source_color = vec4(1.0);
uniform bool use_normal_map = false;
uniform sampler2D normal_texture : source_normal;

void vertex() {
	UV = UV;
}

void fragment() {
	vec2 snapped_uv = UV;
	if (pixel_snap > 0.5) {
		snapped_uv = floor(UV * sprite_size) / sprite_size + vec2(0.5 / sprite_size.x, 0.5 / sprite_size.y);
	}
	vec4 color = texture(sprite_texture, snapped_uv);
	color *= tint_color;
	if (color.a < 0.01) discard;
	ALBEDO = color.rgb;
	ALPHA = color.a;
	if (use_normal_map) {
		NORMAL_MAP = texture(normal_texture, snapped_uv).rgb;
	}
	ALPHA_SCISSOR = 0.1;
}

void light() {
	vec3 light = ATTENUATION * DIFFUSE_LIGHT;
	LIGHT += light;
}

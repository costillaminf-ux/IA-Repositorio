shader_type canvas_item;
render_mode unshaded, blend_add, depth_draw_alpha_prepass;

void fragment() {
	COLOR = TEXTURE * ALBEDO * ALPHA;
}
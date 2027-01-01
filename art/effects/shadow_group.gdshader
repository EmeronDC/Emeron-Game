shader_type canvas_item;
render_mode unshaded;
// Joins all shadows into one, so they don't get darker where they overlap, and softens the edge.
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform vec4 tint : source_color = vec4(0.06, 0.05, 0.16, 1.0);
uniform float strength = 0.6;
void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * (1.0 / SCREEN_PIXEL_SIZE.y) / 270.0;
	float a = 0.0;
	for (int x = -2; x <= 2; x++) {
		for (int y = -2; y <= 2; y++) {
			a += textureLod(screen_texture, SCREEN_UV + vec2(float(x), float(y)) * px * 0.6, 0.0).a;
		}
	}
	COLOR = vec4(tint.rgb, a / 25.0 * strength);
}

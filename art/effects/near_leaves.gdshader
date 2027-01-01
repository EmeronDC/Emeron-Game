shader_type canvas_item;
// Leaves right in front of the lens: soft because the lens is focused on the hunter.
uniform sampler2D leaves : filter_linear, repeat_disable;
void fragment() {
	vec4 sum = vec4(0.0);
	for (int i = 0; i < 24; i++) {
		float k = sqrt((float(i) + 0.5) / 24.0);
		vec2 uv = UV + vec2(cos(float(i) * 2.4), sin(float(i) * 2.4)) * k * 2.6 * TEXTURE_PIXEL_SIZE;
		if (uv.x > 0.0 && uv.y > 0.0 && uv.x < 1.0 && uv.y < 1.0) {
			vec4 t = texture(leaves, uv);
			sum += vec4(t.rgb * t.a, t.a);
		}
	}
	COLOR = vec4(sum.rgb / max(sum.a, 0.01), sum.a / 24.0 * COLOR.a);
}

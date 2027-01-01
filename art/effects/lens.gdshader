shader_type canvas_item;
render_mode unshaded;
// The "camera lens": blur far from the hunter, glow around bright spots, colour and dark corners.
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float blur = 2.0;      // in game pixels
uniform float focus = 0.5;     // height on the screen that is sharp
uniform float glow = 0.6;
uniform float sun_rays = 0.2;
uniform float dark_corners = 0.5;
uniform float contrast = 1.0;
uniform vec4 dark_tint : source_color = vec4(0.5);
uniform vec4 bright_tint : source_color = vec4(0.5);
void fragment() {
	vec2 px = vec2(SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y, 1.0) / 270.0;
	float d = abs(SCREEN_UV.y - focus);
	float r = smoothstep(0.24, 0.62, d) * blur;
	vec3 c = textureLod(screen_texture, SCREEN_UV, 0.0).rgb;
	vec3 g = vec3(0.0);
	vec3 b = c;
	for (int i = 1; i <= 28; i++) {
		float k = sqrt(float(i) / 28.0);
		vec2 o = vec2(cos(float(i) * 2.39996), sin(float(i) * 2.39996)) * k * px;
		b += textureLod(screen_texture, SCREEN_UV + o * r, 0.0).rgb;
		vec3 s = textureLod(screen_texture, SCREEN_UV + o * 20.0, 3.0).rgb;
		g += s * smoothstep(0.5, 0.95, max(s.r, max(s.g, s.b))) * (1.0 - k * 0.7);
	}
	c = mix(c, b / 29.0, smoothstep(0.0, 0.25, r));
	c += g / 28.0 * glow * 2.2;
	float slant = SCREEN_UV.x * 1.5 - SCREEN_UV.y * 0.9;
	float beam = smoothstep(0.45, 1.0, sin(slant * 11.0 + TIME * 0.07) * 0.5 + 0.5 + 0.22 * sin(slant * 31.0 - TIME * 0.13));
	c += vec3(1.0, 0.72, 0.42) * beam * sun_rays * smoothstep(1.25, 0.0, length(SCREEN_UV * vec2(0.9, 1.1)));
	float l = dot(c, vec3(0.3, 0.55, 0.15));
	c += (dark_tint.rgb - 0.5) * (1.0 - smoothstep(0.0, 0.5, l)) + (bright_tint.rgb - 0.5) * smoothstep(0.3, 0.9, l);
	c = (c - 0.4) * contrast + 0.4;
	vec2 v = (SCREEN_UV - 0.5) * vec2(1.05, 1.0);
	c *= 1.0 - dark_corners * smoothstep(0.32, 0.78, length(v));
	COLOR = vec4(c, 1.0);
}

shader_type canvas_item;
// Two layers of drifting noise. It is lit, so it glows near the fires.
uniform sampler2D noise : repeat_enable, filter_linear;
uniform float strength = 0.4;
uniform vec2 tiles = vec2(2.2, 2.6);
uniform vec2 drift = vec2(0.012, 0.003);
void fragment() {
	vec2 p = UV * tiles;
	float n = texture(noise, p + TIME * drift).r * 0.6 + texture(noise, p * 1.9 - TIME * drift * 1.6).r * 0.4;
	COLOR.a = smoothstep(0.36, 0.72, n) * strength;
}

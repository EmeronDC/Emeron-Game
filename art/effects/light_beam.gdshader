shader_type canvas_item;
render_mode unshaded, blend_add;
// A beam of light: bright at the window, fading towards the ground.
uniform float strength = 0.5;
void fragment() {
	float side = smoothstep(0.0, 0.3, UV.x) * smoothstep(1.0, 0.7, UV.x);
	float stripes = 0.75 + 0.25 * sin(UV.x * 17.0 + TIME * 0.5) * sin(UV.x * 7.0 - TIME * 0.3);
	COLOR = vec4(COLOR.rgb, side * stripes * pow(1.0 - UV.y, 1.3) * strength);
}

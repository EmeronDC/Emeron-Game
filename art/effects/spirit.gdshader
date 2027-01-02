shader_type canvas_item;
render_mode unshaded;
// A person made of light: pale green, a little see-through, and fading away towards the feet.

uniform vec3 dark : source_color = vec3(0.05, 0.35, 0.28);
uniform vec3 bright : source_color = vec3(0.82, 1.0, 0.9);
// Where the picture begins and ends on its sheet, from 0 to 1.
varying float foot;

void vertex() {
	// The corners of the picture: 0 and 1 are above, 2 and 3 below.
	foot = VERTEX.y;
}

void fragment() {
	vec4 here = texture(TEXTURE, UV);
	float light = dot(here.rgb, vec3(0.3, 0.55, 0.15));
	float wave = 0.9 + 0.1 * sin(foot * 1.3 - TIME * 2.4);
	float fade = clamp(-foot / 9.0 + 0.25, 0.12, 1.0);
	COLOR = vec4(mix(dark, bright, smoothstep(0.03, 0.62, light)) * 1.25 * wave, here.a * fade * 0.86 * COLOR.a);
}

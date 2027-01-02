shader_type canvas_item;
// Light that drifts down the river. The picture is white where there is water.

uniform float speed = 14.0;
// On for the sea: the light drifts sideways.
uniform bool is_sea = false;
uniform vec4 glint : source_color = vec4(0.77, 0.88, 0.83, 0.45);

float chance(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 pixel = floor(UV / TEXTURE_PIXEL_SIZE);
	pixel = is_sea ? pixel.yx : pixel;
	pixel.x += floor(sin(pixel.y * 0.05) * 3.0);
	float lane = floor(pixel.x / 3.0);
	float along = pixel.y - floor(TIME * speed * (0.7 + 0.6 * chance(vec2(lane, 3.0))));
	vec2 cell = vec2(lane, floor(along / 22.0));
	float inside = step(mod(along, 22.0), 3.0 + 6.0 * chance(cell + 9.0)) * step(mod(pixel.x, 3.0), 0.5);
	COLOR = vec4(glint.rgb, glint.a * inside * step(0.72, chance(cell)) * texture(TEXTURE, UV).a);
}

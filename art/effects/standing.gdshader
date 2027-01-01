shader_type canvas_item;
// For everything that stands on the ground: moves in the wind, and turns see-through
// where it would hide the hunter.
uniform float wind = 0.0;
global uniform vec2 hunter_position;
varying vec2 spot;
varying float foot;

void vertex() {
	vec2 here = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	foot = here.y + (1.0 - UV.y) / TEXTURE_PIXEL_SIZE.y;
	float phase = foot * 0.13 + floor(here.x / 48.0);
	VERTEX.x += (1.0 - UV.y) * (sin(TIME * 1.3 + phase) + 0.4 * sin(TIME * 3.1 + phase * 2.0)) * wind;
	spot = here;
}

void fragment() {
	float hidden = smoothstep(30.0, 16.0, length((spot - hunter_position + vec2(0.0, 11.0)) * vec2(1.0, 0.9)));
	COLOR.a *= 1.0 - 0.65 * hidden * step(hunter_position.y + 3.0, foot);
}

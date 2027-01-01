shader_type canvas_item;
// Turns a sprite white for a moment when it is hit.

uniform float amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	COLOR.rgb = mix(COLOR.rgb, vec3(3.0), amount) /* brighter than white, so that it also shows at night */;
}

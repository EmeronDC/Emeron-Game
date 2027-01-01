shader_type canvas_item;
render_mode unshaded;
void fragment() { COLOR = vec4(0.0, 0.0, 0.0, step(0.5, texture(TEXTURE, UV).a) * COLOR.a); }

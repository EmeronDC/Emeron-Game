class_name GameButton
extends Button
## The one look for every button on the game's own screens.

const BACK := Color("1b1d26")
const EDGE := Color("7a5836")
const GOLD := Color("f2d06b")


static func make(label: String, picture: Texture2D = null) -> GameButton:
	var button := GameButton.new()
	button.text = label
	button.icon = picture
	return button


func _init() -> void:
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	custom_minimum_size.y = 22.0
	clip_text = true
	add_theme_font_size_override("font_size", 10)
	add_theme_stylebox_override("normal", _box(BACK, BACK))
	add_theme_stylebox_override("hover", _box(Color("2a2d3a"), EDGE))
	add_theme_stylebox_override("pressed", _box(Color("3a3226"), GOLD))
	add_theme_stylebox_override("hover_pressed", _box(Color("3a3226"), GOLD))
	add_theme_stylebox_override("disabled", _box(Color("14161c"), Color("14161c")))
	add_theme_stylebox_override("focus", _box(Color(0, 0, 0, 0), GOLD))


static func _box(fill: Color, edge: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(1)
	box.content_margin_left = 5.0
	box.content_margin_right = 5.0
	return box

extends Node
## F11 switches between a window and the full screen.


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("fullscreen"):
		var is_full := get_window().mode == Window.MODE_FULLSCREEN
		get_window().mode = Window.MODE_WINDOWED if is_full else Window.MODE_FULLSCREEN

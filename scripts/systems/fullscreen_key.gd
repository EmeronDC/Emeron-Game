extends Node
## F11 switches between a window and the full screen.


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("fullscreen"):
		GameSettings.set_fullscreen(not GameSettings.is_fullscreen())
		GameSettings.store()

class_name PauseMenu
extends MenuScreen
## Esc opens it. The game holds still while it is open.

## The player leaves. The main scene saves before it happens.
signal left(to_start_menu: bool)

const HELP := "The game saves by itself at every step of the story.\nIn a fight, the enemies you already beat stay beaten."


func open() -> void:
	get_tree().paused = true
	_show_first_page()
	show()


func close() -> void:
	hide()
	get_tree().paused = false


func _show_first_page() -> void:
	_new_page(HELP, close)
	_add("Go on playing", close)
	_add("Settings", _show_settings.bind(_show_first_page))
	_add("Save and go to the start menu", func() -> void: left.emit(true))
	_add("Save and quit", func() -> void: left.emit(false))
	_focus_row()

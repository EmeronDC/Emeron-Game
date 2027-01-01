class_name GameSettings
## The player's choices for volume and full screen. They are kept apart from the saved game.

const FILE := "settings.cfg"
const SECTION := "game"

## From 0 to 1.
static var volume: float = 1.0


## Call once when the game starts.
static func restore() -> void:
	var file := ConfigFile.new()
	file.load(SaveGame.folder + FILE) # Without a file, the values below are used.
	set_volume(file.get_value(SECTION, "volume", 1.0))
	if file.get_value(SECTION, "fullscreen", false) != is_fullscreen():
		set_fullscreen(not is_fullscreen())


static func store() -> void:
	DirAccess.make_dir_recursive_absolute(SaveGame.folder)
	var file := ConfigFile.new()
	file.set_value(SECTION, "volume", volume)
	file.set_value(SECTION, "fullscreen", is_fullscreen())
	file.save(SaveGame.folder + FILE)


static func set_volume(value: float) -> void:
	volume = clampf(value, 0.0, 1.0)
	AudioServer.set_bus_mute(0, volume <= 0.0)
	AudioServer.set_bus_volume_linear(0, volume)


static func is_fullscreen() -> bool:
	return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN


static func set_fullscreen(full: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_WINDOWED)

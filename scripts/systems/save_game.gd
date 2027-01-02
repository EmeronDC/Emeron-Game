class_name SaveGame
## The one saved game, as a small text file in the player's own folder. On Windows that is
## %APPDATA%/Godot/app_userdata/Vendetta. It remembers names and numbers, never whole scenes.

## Raise this when old files can't be understood any more. They are then ignored.
const VERSION := 1
const FILE := "save.json"
const RESOURCES := "res://resources/"

## The automatic checks use their own folder, so that they never touch a real saved game.
static var folder: String = "user://"


static func write(state: Dictionary) -> void:
	state["version"] = VERSION
	DirAccess.make_dir_recursive_absolute(folder)
	# First next to the old file. If the computer stops halfway, the old one is still whole.
	var fresh := folder + FILE + ".new"
	var file := FileAccess.open(fresh, FileAccess.WRITE)
	if file == null:
		push_warning("The game could not be saved: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(state, "\t"))
	var written := file.get_error() == OK
	file.close()
	if written:
		DirAccess.rename_absolute(fresh, folder + FILE)


## The saved game, or an empty dictionary when there is none that can be read.
static func read() -> Dictionary:
	if not FileAccess.file_exists(folder + FILE):
		return {}
	var reader := JSON.new()
	if reader.parse(FileAccess.get_file_as_string(folder + FILE)) != OK or not reader.data is Dictionary:
		return {}
	var state: Dictionary = reader.data
	return state if state.get("version") == VERSION and state.get("part") is String else {}


static func hunter_state(player: Player) -> Dictionary:
	var items: Array[String] = []
	var worn: Array[int] = []
	for item in player.belongings.items:
		if player.belongings.is_worn(item):
			worn.append(items.size())
		items.append(item.resource_path)
	return {
		"armed": player.armed,
		"melee": player.melee_weapon.resource_path,
		"ranged": player.ranged_weapon.resource_path,
		"uses_ranged": player.weapon == player.ranged_weapon,
		"avenger": player.weapon.resource_path if player.has_avenger else "",
		"coins": player.belongings.coins,
		"items": items,
		"worn": worn,
		"has_power": player.spectral.is_unlocked,
		"power": player.spectral.value,
		"progress": player.progress.state(),
	}


static func restore_hunter(player: Player, state: Dictionary) -> void:
	player.armed = state.get("armed", true)
	var melee := _find(state.get("melee")) as WeaponData
	var ranged := _find(state.get("ranged")) as WeaponData
	if player.armed and melee and ranged:
		player.take_weapons(melee, ranged, state.get("uses_ranged", false))
	var shape := _find(state.get("avenger")) as WeaponData
	if shape in player.avenger_shapes:
		player.take_avenger(shape)
	player.belongings.add_coins(int(state.get("coins", 0)))
	var worn: Array = state.get("worn", [])
	var paths: Array = state.get("items", [])
	for i in paths.size():
		var item := _find(paths[i]) as ItemData
		if item:
			player.belongings.add_item(item)
			if worn.has(float(i)):
				player.belongings.wear(item)
	player.progress.restore(state.get("progress", {}))
	if state.get("has_power", false):
		player.spectral.unlock()
		player.spectral.gain(float(state.get("power", 0.0)))


static func glossary_state(glossary: Glossary) -> Dictionary:
	var seen: Dictionary[String, int] = {}
	for kind in glossary.seen:
		seen[kind.resource_path] = glossary.beaten.get(kind, 0)
	return seen


static func restore_glossary(glossary: Glossary, state: Dictionary) -> void:
	for path: String in state:
		var kind := _find(path) as EnemyData
		if kind:
			glossary.add_seen(kind)
			glossary.beaten[kind] = int(state[path])


## Only the game's own resources can be named in the file.
static func _find(path: Variant) -> Resource:
	if path is String and (path as String).begins_with(RESOURCES) and ResourceLoader.exists(path):
		return load(path)
	return null

class_name TravelMenu
extends MenuScreen
## Asks where the hunter wants to go.

signal _chosen(level: String)

## The names of the places, by the file of their map.
@export var places: Dictionary[String, String] = {}


## Use it with await. It returns the file of the map, or nothing when he stays.
func choose(from: String) -> String:
	get_tree().paused = true
	var stay := func() -> void: _chosen.emit("")
	_new_page("The way takes a few hours", stay)
	for path in places:
		if path != from:
			_add(places[path], func() -> void: _chosen.emit(path))
	_add("Stay here", stay)
	_focus_row()
	show()
	var level: String = await _chosen
	hide()
	get_tree().paused = false
	return level

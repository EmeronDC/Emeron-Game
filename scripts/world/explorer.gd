class_name Explorer
extends Node
## Notices when the hunter finds a new place, and remembers all of them.

signal discovered(title: String, found: int, of: int)

var player: Player
## The places he knows, from all maps.
var found: Array[StringName] = []
## Off while the start menu shows a map behind it.
var is_active: bool = false


func _physics_process(_delta: float) -> void:
	if not is_active:
		return
	for place: Discovery in get_tree().get_nodes_in_group(Discovery.GROUP):
		if place.id not in found and place.global_position.distance_to(player.global_position) <= place.radius:
			found.append(place.id)
			discovered.emit(place.title, _found_here(), get_tree().get_nodes_in_group(Discovery.GROUP).size())


func _found_here() -> int:
	return get_tree().get_nodes_in_group(Discovery.GROUP).filter(
			func(place: Discovery) -> bool: return place.id in found).size()

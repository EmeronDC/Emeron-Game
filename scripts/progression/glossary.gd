class_name Glossary
extends Node
## Remembers which animals and enemies the hunter has seen and beaten.

signal changed

const MONSTERS := &"monster"

## Every kind that can be in the glossary, in the order it is shown.
@export var kinds: Array[EnemyData] = []
## A monster this close, in pixels, counts as seen.
@export var sight: float = 190.0

var seen: Array[EnemyData] = []
var beaten: Dictionary[EnemyData, int] = {}
var player: Player


func _physics_process(_delta: float) -> void:
	if player == null:
		return
	for monster: Enemy in get_tree().get_nodes_in_group(MONSTERS):
		var kind := _page(monster.data)
		if kind not in seen and monster.global_position.distance_to(player.global_position) < sight:
			seen.append(kind)
			changed.emit()


## The hunter learned about somebody without meeting him.
func add_seen(kind: EnemyData) -> void:
	kind = _page(kind)
	if kind not in seen:
		seen.append(kind)
		changed.emit()


func add_beaten(kind: EnemyData) -> void:
	kind = _page(kind)
	if kind not in seen:
		seen.append(kind)
	beaten[kind] = beaten.get(kind, 0) + 1
	changed.emit()


func _page(kind: EnemyData) -> EnemyData:
	return kind.same_as if kind.same_as else kind

class_name MonsterSpawn
extends Marker2D
## The place where a quest's monster waits. It appears when the quest asks for it.

const GROUP := &"monster_spawn"

## The name that quest steps use for the monster.
@export var id: StringName = &""
@export var monster: PackedScene


func _ready() -> void:
	add_to_group(GROUP)

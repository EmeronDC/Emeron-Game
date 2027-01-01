class_name MonsterSpawn
extends Marker2D
## The place where a quest's monster waits. It appears when the quest asks for it.

const GROUP := &"monster_spawn"

## The name that quest steps use for the monster.
@export var id: StringName = &""
@export var monster: PackedScene
## It already stands there before the quest asks for it. Until then nothing can hurt it.
@export var waits_in_sight: bool = false

## It comes for the hunter at once, from any distance.
@export var hunts: bool = false

## It is there from the start and attacks whoever comes close, without any quest.
@export var lives_here: bool = false


func _ready() -> void:
	add_to_group(GROUP)
